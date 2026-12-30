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
        with patch.object(wrapper, 'interactive', return_value=False), \
                patch.object(wrapper.os, 'execv') as execute, patch.object(wrapper.subprocess, 'run') as run:
            wrapper.main(cfg, args)
            run.assert_not_called()
            execute.assert_called_once_with('/native/rebuild', ['/native/rebuild', 'switch', '--flake', str(ROOT), '--cores', '2'])

    def test_update_command_selection(self):
        base = ['bash', 'update.sh', '--bump', '--all', '--verify']
        self.assertEqual(wrapper.build_update_command(base, ['a', 'b'], ['a', 'b']),
                         ['bash', 'update.sh', '--bump', '--all', '--verify'])
        self.assertEqual(wrapper.build_update_command(base, ['a'], ['a', 'b']),
                         ['bash', 'update.sh', '--bump', '--only', 'a', '--verify'])
        self.assertIsNone(wrapper.build_update_command(base, [], ['a', 'b']))

    def test_selection_requires_terminal(self):
        with patch.object(wrapper, 'interactive', return_value=False):
            with self.assertRaises(SystemExit):
                wrapper.choose_packages(['x', 'y'])

    def test_selection_and_cancel(self):
        with patch.object(wrapper, 'interactive', return_value=True):
            with patch('builtins.input', side_effect=['99', '2,1 2']):
                self.assertEqual(wrapper.choose_packages(['x', 'y']), ['x', 'y'])
            with patch('builtins.input', return_value='q'):
                with self.assertRaises(SystemExit) as stopped:
                    wrapper.choose_packages(['x'])
                self.assertEqual(stopped.exception.code, 130)
            with patch('builtins.input', return_value='n'):
                self.assertEqual(wrapper.choose_packages(['x']), [])

    def test_tty_default_has_no_prompts(self):
        with tempfile.TemporaryDirectory() as directory:
            subprocess.run(['git', 'init', '-q', directory], check=True)
            cfg = dict(repository=directory, user=pwd.getpwuid(os.getuid()).pw_name,
                       command=['update', '--all'], rebuild='/native/rebuild')
            with patch.object(wrapper, 'interactive', return_value=True), \
                    patch('builtins.input', side_effect=AssertionError('unexpected prompt')), \
                    patch.object(wrapper.subprocess, 'run') as run, \
                    patch.object(wrapper.subprocess, 'check_output', return_value='.git/custom-switch.lock'), \
                    patch.object(wrapper.os, 'execv') as execute:
                run.return_value.returncode = 0
                wrapper.main(cfg, ['switch', '--flake', directory])
                self.assertEqual(run.call_args.args[0], cfg['command'])
                execute.assert_called_once()

    def test_selection_list_failure_aborts(self):
        with tempfile.TemporaryDirectory() as directory:
            subprocess.run(['git', 'init', '-q', directory], check=True)
            cfg = dict(repository=directory, user=pwd.getpwuid(os.getuid()).pw_name,
                       command=['updater', '--bump', '--all'], rebuild='/native/rebuild')
            with patch.object(wrapper.subprocess, 'check_output', return_value='.git/custom-switch.lock'), \
                    patch.object(wrapper.subprocess, 'run') as run, \
                    patch.object(wrapper.os, 'execv') as execute:
                run.return_value.returncode = 1
                run.return_value.stderr = 'list unavailable'
                with self.assertRaises(SystemExit):
                    wrapper.main(cfg, ['switch', '--flake', directory, '--select-custom-updates'])
                self.assertEqual(run.call_args.args[0], [*cfg['command'], '--list'])
                execute.assert_not_called()

    def test_list_and_unknown_only(self):
        self.assertEqual(up.main(['--list']), 0)
        with self.assertRaises(SystemExit):
            up.main(['--bump', '--only', 'nope'])


class TransportTests(unittest.TestCase):
    def test_github_asset_is_bound_to_original_release_url(self):
        url = 'https://github.com/owner/repo/releases/download/v1.0/app.AppImage'
        api = 'https://api.github.com/repos/owner/repo/releases/assets/123'
        payload = {'assets': [{'browser_download_url': url, 'url': api}]}
        with patch.object(up, 'fetch', return_value=json.dumps(payload)):
            self.assertEqual(up.github_asset_transport(url), (api, ['--header', 'Accept: application/octet-stream']))
        payload['assets'][0]['url'] = 'https://example.invalid/arbitrary'
        with patch.object(up, 'fetch', return_value=json.dumps(payload)), self.assertRaises(ValueError):
            up.github_asset_transport(url)

    def test_failed_download_does_not_start_hidden_nix_network_fallback(self):
        with patch.object(up, 'proxy_env', return_value={}), \
                patch.object(up, 'download', side_effect=subprocess.CalledProcessError(1, 'curl')), \
                patch.object(up, 'run') as run, self.assertRaises(RuntimeError):
            up.prefetch('https://example.invalid/file.deb')
        run.assert_not_called()

    def test_interrupt_cleans_up_download_child(self):
        with tempfile.TemporaryDirectory() as directory, \
                patch.object(up, 'remote_size', return_value=0), \
                patch.object(up.subprocess, 'Popen') as popen, \
                patch.object(up.time, 'sleep', side_effect=KeyboardInterrupt):
            popen.return_value.poll.return_value = None
            with self.assertRaises(KeyboardInterrupt):
                up.download('https://example.invalid', Path(directory) / 'file', [], {}, 'test')
            popen.return_value.kill.assert_called_once()
            popen.return_value.wait.assert_called_once()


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
        discover.assert_called_once()
        self.assertEqual(self.path.read_bytes(), edited)

    def test_dirty_current_recipe_is_safe_noop(self):
        edited = self.before + b'# user patch must survive\n'
        self.path.write_bytes(edited)
        with patch.object(up, 'discover', return_value=None), \
                patch.object(up, 'prefetch') as prefetch:
            up.update_one('trae-code', True)
        prefetch.assert_not_called()
        self.assertEqual(self.path.read_bytes(), edited)
        self.assertEqual(subprocess.check_output(['git', '-C', str(self.root), 'diff', '--cached']), b'')

    def test_discovery_failure_does_not_restore_over_concurrent_edit(self):
        edited = self.before + b'# concurrent edit\n'
        def discover(*args):
            self.path.write_bytes(edited)
            raise RuntimeError('upstream failed')
        with patch.object(up, 'discover', side_effect=discover), self.assertRaises(RuntimeError):
            up.update_one('trae-code', True)
        self.assertEqual(self.path.read_bytes(), edited)

    def test_local_proxy_failure_is_actionable_and_redacted(self):
        env = {'https_proxy': 'http://user:private@127.0.0.1:7890'}
        with patch.object(up.socket, 'create_connection', side_effect=ConnectionRefusedError):
            with self.assertRaises(RuntimeError) as stopped:
                up.checked_proxy_env(env)
        self.assertIn('127.0.0.1:7890', str(stopped.exception))
        self.assertNotIn('private', str(stopped.exception))
        with patch.object(up.socket, 'create_connection') as connect:
            self.assertEqual(up.checked_proxy_env(env), env)
            connect.assert_called_once()

    def test_only_generated_fields_can_update_again_without_commit(self):
        self.path.write_bytes(self.before.replace(b'1.0.0', b'1.0.1'))
        original = subprocess.run
        def fake(args, **kwargs):
            if args[0] == 'nix':
                return subprocess.CompletedProcess(args, 0)
            return original(args, **kwargs)
        with self.candidate(), patch.object(up.subprocess, 'run', side_effect=fake):
            up.update_one('trae-code', True)
        self.assertIn('1.1.0', self.path.read_text())
        self.assertIn('preserve GPU fix', self.path.read_text())
        self.assertEqual(subprocess.check_output(['git', '-C', str(self.root), 'diff', '--cached']), b'')

    def test_codebuddy_uses_renamed_official_download_prefix(self):
        fields = ('CB_VERSION := 5.1.0\nCB_BUILD := 1234\nCB_HASH := abcd\n'
                  'CB_BASE_URL := https://download.codebuddy.cn/aiide/linux-x64/WorkBuddyCode-linux-x64-\nCB_SUFFIX := -cn.deb\n')
        with patch.object(up, 'fetch', return_value=fields):
            candidate = up.discover('codebuddy', self.before.decode())
        self.assertEqual(candidate[1], 'https://download.codebuddy.cn/aiide/linux-x64/WorkBuddyCode-linux-x64-5.1.0.1234-abcd-cn.deb')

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
        with patch.object(up, 'fetch', return_value='CB_VERSION := 1.0.0\nCB_BUILD := 200\nCB_HASH := abcd\nCB_BASE_URL := https://download.codebuddy.cn/aiide/linux-x64/CodeBuddy-linux-x64-\nCB_SUFFIX := -cn.deb\n'):
            self.assertIsNone(up.discover('codebuddy', recipe))
        with patch.object(up, 'fetch', return_value='CB_VERSION := 1.0.0\nCB_BUILD := 199\nCB_HASH := abcd\nCB_BASE_URL := https://download.codebuddy.cn/aiide/linux-x64/CodeBuddy-linux-x64-\nCB_SUFFIX := -cn.deb\n'):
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
