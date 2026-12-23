import importlib.util
import os
import json
import pwd
import sys
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]


def load(name, relative):
    spec = importlib.util.spec_from_file_location(name, ROOT / relative)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


up = load('updater', 'packages/custom/update.py')
wrapper = load('wrapper', 'shells/rebuild-with-updates.py')


class DispatchTests(unittest.TestCase):
    def test_real_dispatch_order_and_abort(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            subprocess.run(['git', 'init', '-q', directory], check=True)
            marker = root / 'steps'
            updater = root / 'update.sh'
            native = root / 'native.sh'
            updater.write_text('#!/bin/sh\nprintf update >> "' + str(marker) + '"\nexit "${UPDATE_RC:-0}"\n')
            native.write_text('#!/bin/sh\nprintf rebuild >> "' + str(marker) + '"\n')
            updater.chmod(0o755)
            native.chmod(0o755)
            cfg = root / 'config.json'
            cfg.write_text(json.dumps(dict(repository=directory, user=pwd.getpwuid(os.getuid()).pw_name,
                                           command=[str(updater)], rebuild=str(native))))
            argv = [sys.executable, str(ROOT / 'shells/rebuild-with-updates.py'), str(cfg), 'switch', '--flake', directory]
            subprocess.run(argv, check=True, stdout=subprocess.PIPE)
            self.assertEqual(marker.read_text(), 'updaterebuild')
            marker.unlink()
            result = subprocess.run(argv, env=os.environ | {'UPDATE_RC': '1'}, capture_output=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(marker.read_text(), 'update')

    def test_local_sources(self):
        repo = str(ROOT)
        for args in (['switch', '--flake', repo + '#xiaomi-book-air13'],
                     ['--flake=path:' + repo + '#xiaomi-book-air13', 'switch'],
                     ['switch', '--option', 'foo', 'bar', '--flake', repo]):
            self.assertTrue(wrapper.should_update(args, repo))

    def test_native_passthrough(self):
        repo = str(ROOT)
        for args in (['build', '--flake', repo], ['switch', '--rollback'],
                     ['switch', '--flake', 'github:owner/repo#host'],
                     ['switch', '--flake', '/tmp/other#host'],
                     ['switch', '--flake', repo, '--help'],
                     ['switch', '--flake', repo, '--store-path=/nix/store/example'],
                     ['build', '--profile-name', 'switch', '--flake', repo],
                     ['switch']):
            self.assertFalse(wrapper.should_update(args, repo), args)

    def test_bypass_preserves_arguments(self):
        cfg = {'rebuild': '/native/rebuild', 'repository': str(ROOT)}
        args = ['switch', '--flake', str(ROOT), '--skip-custom-updates', '--cores', '2']
        with patch.object(wrapper.os, 'execv') as execute, patch.object(wrapper.subprocess, 'run') as run:
            wrapper.main(cfg, args)
            run.assert_not_called()
            execute.assert_called_once_with('/native/rebuild', ['/native/rebuild', 'switch', '--flake', str(ROOT), '--cores', '2'])


class UpdateTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        subprocess.run(['git', 'init', '-q', str(self.root)], check=True)
        self.path = self.root / 'packages/custom/dist/trae-code/default.nix'
        self.path.parent.mkdir(parents=True)
        self.before = b'''{ versionIgnored = "preserve";\n  version = "1.0.0";\n  src = {\n    url = "https://example.invalid/${version}/app.deb";\n    hash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";\n  };\n  postFixup = "preserve GPU fix";\n}\n'''
        self.path.write_bytes(self.before)
        subprocess.run(['git', '-C', str(self.root), 'add', '.'], check=True)
        subprocess.run(['git', '-C', str(self.root), '-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', 'commit', '-qm', 'initial'], check=True)
        self.root_patch = patch.object(up, 'ROOT', self.root)
        self.root_patch.start()
        self.addCleanup(self.root_patch.stop)

    def candidate(self):
        return patch.object(up, 'discover', return_value=('1.1.0', 'https://example.invalid', 'sha256-BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB='))

    def test_build_failure_restores_exact_bytes(self):
        with self.candidate(), patch.object(up.subprocess, 'run', wraps=subprocess.run) as run:
            # Use captured original implementation, not the patched module attribute.
            run.side_effect = lambda args, **kw: (_ for _ in ()).throw(subprocess.CalledProcessError(1, args)) if args[0] == 'nix' else run._mock_wraps(args, **kw)
            with self.assertRaises(subprocess.CalledProcessError):
                up.update_one('trae-code', True)
        self.assertEqual(self.path.read_bytes(), self.before)

    def test_dirty_recipe_is_not_touched(self):
        edited = self.before + b'# user work\n'
        self.path.write_bytes(edited)
        with self.candidate() as discover, self.assertRaises(ValueError):
            up.update_one('trae-code', True)
        discover.assert_not_called()
        self.assertEqual(self.path.read_bytes(), edited)

    def test_success_keeps_gpu_fix_without_staging(self):
        original = subprocess.run
        def fake(args, **kwargs):
            if args[0] == 'nix':
                return subprocess.CompletedProcess(args, 0)
            return original(args, **kwargs)
        with self.candidate(), patch.object(up.subprocess, 'run', side_effect=fake):
            up.update_one('trae-code', True)
        self.assertIn('preserve GPU fix', self.path.read_text())
        self.assertIn('1.1.0', self.path.read_text())
        self.assertEqual(subprocess.check_output(['git', '-C', str(self.root), 'diff', '--cached']), b'')

    def test_batch_continues_and_returns_failure(self):
        visited = []
        def one(name, *args):
            visited.append(name)
            if name == 'qwen':
                raise RuntimeError('upstream unavailable')
        with patch.object(up, 'update_one', side_effect=one):
            self.assertEqual(up.main(['--bump', '--all']), 1)
        self.assertEqual(visited, list(up.PACKAGES))

    def test_lock_excludes_parallel_update(self):
        with up.update_lock(), self.assertRaises(RuntimeError):
            with up.update_lock():
                pass

    def test_trae_official_manifest_separates_marketing_and_build_version(self):
        url = 'https://lf-cdn.trae.com.cn/obj/trae-com-cn/pkg/app/releases/stable/2.3.118797/linux/TRAE_CN-linux-x64.deb'
        payload = {'success': True, 'data': {'manifest': {'linux': {
            'download': [{'region': 'cn', 'x64.deb': url}],
            'versions': [{'region': 'cn', 'arch': 'x64.deb', 'url': url, 'version': '3.4.37'}]}}}}
        with patch.object(up, 'fetch', return_value=json.dumps(payload)):
            self.assertEqual(up.discover('trae-code', self.before.decode()), ('2.3.118797', url, None))
        payload['data']['manifest']['linux']['versions'][0]['url'] = url.replace('118797', '113839')
        with patch.object(up, 'fetch', return_value=json.dumps(payload)), self.assertRaises(ValueError):
            up.trae_latest()

    def test_trae_discovery_failure_is_failure_and_rejects_rollback(self):
        with patch.object(up, 'fetch', return_value='{"success":false}'), self.assertRaises(ValueError):
            up.discover('trae-code', self.before.decode())
        with patch.object(up, 'trae_latest', return_value=('0.9.0', 'https://example.invalid')), self.assertRaises(ValueError):
            up.discover('trae-code', self.before.decode())

    def test_trae_explicit_version_after_exact_url_update(self):
        recipe = self.before.decode().replace('https://example.invalid/${version}/app.deb',
            'https://lf-cdn.trae.com.cn/obj/trae-com-cn/pkg/app/releases/stable/1.0.0/linux/TRAE_CN-linux-x64.deb')
        ver, url, _ = up.discover('trae-code', recipe, '1.1.0')
        self.assertIn('/1.1.0/linux/', url)

    def test_trae_deb_metadata_mismatch_preserves_recipe(self):
        with patch.object(up, 'discover', return_value=('1.1.0', 'https://example.invalid', None)), \
             patch.object(up, 'prefetch', return_value={'hash': 'sha256-BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB='}), \
             patch.object(up, 'trae_deb_version', return_value='1.0.0'), self.assertRaises(ValueError):
            up.update_one('trae-code', True)
        self.assertEqual(self.path.read_bytes(), self.before)

    def test_codebuddy_ignores_same_build_and_rejects_older_build(self):
        recipe = self.before.decode().replace('https://example.invalid/${version}/app.deb',
            'https://download.codebuddy.cn/aiide/linux-x64/CodeBuddy-linux-x64-1.0.0.200-abcd-cn.deb')
        with patch.object(up, 'fetch', return_value='CB_VERSION := 1.0.0\nCB_BUILD := 200\nCB_HASH := abcd\n'):
            self.assertIsNone(up.discover('codebuddy', recipe))
        with patch.object(up, 'fetch', return_value='CB_VERSION := 1.0.0\nCB_BUILD := 199\nCB_HASH := abcd\n'):
            with self.assertRaises(ValueError):
                up.discover('codebuddy', recipe)

    def test_github_packages_prefetch_on_host_then_write_atomically(self):
        path = self.root / 'packages/custom/dist/qwen/default.nix'
        path.parent.mkdir(parents=True)
        path.write_bytes(self.before)
        subprocess.run(['git', '-C', str(self.root), 'add', '.'], check=True)
        subprocess.run(['git', '-C', str(self.root), '-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', 'commit', '-qm', 'qwen'], check=True)
        digest = 'sha256-BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB='
        original = subprocess.run
        def fake(args, **kwargs):
            if args[0] == 'nix':
                return subprocess.CompletedProcess(args, 0)
            return original(args, **kwargs)
        with patch.object(up, 'fetch', return_value='{"tag_name":"v1.1.0"}'), \
             patch.object(up, 'prefetch', return_value={'hash': digest}) as prefetch, \
             patch.object(up.subprocess, 'run', side_effect=fake):
            up.update_one('qwen', True)
        # 下载在用户会话完成（可走系统代理），不再交给 nix-update/构建沙箱。
        prefetch.assert_called_once_with('https://example.invalid/1.1.0/app.deb')
        text = path.read_text()
        self.assertIn('1.1.0', text)
        self.assertIn(digest, text)
        self.assertEqual(subprocess.check_output(['git', '-C', str(self.root), 'diff', '--cached']), b'')


if __name__ == '__main__':
    unittest.main()
