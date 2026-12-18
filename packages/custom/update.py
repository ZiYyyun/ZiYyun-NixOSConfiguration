#!/usr/bin/env python3
"""Update custom recipes before evaluation; never stage, commit or push files."""
import argparse
import contextlib
import fcntl
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tarfile
import tempfile
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[2]
PACKAGES = {
    'flex-movie': 'dist/flex-movie/default.nix',
    'qwen': 'dist/qwen/default.nix',
    'cc-switch': 'dist/cc-switch/default.nix',
    'trae-code': 'dist/trae-code/default.nix',
    'codebuddy': 'dist/codebuddy/default.nix',
    'qoder-cn': 'dist/qoder/default.nix',
}
QODER_URL = 'https://ide.qoder.com.cn/qoder/release/lastest/qoder-cn_amd64.deb'
TRAE_LATEST_URL = 'https://api.trae.com.cn/icube/api/v1/native/version/trae/cn/latest'


def run(args, **kwargs):
    return subprocess.run(args, cwd=ROOT, check=True, text=True,
                          stdout=subprocess.PIPE, **kwargs).stdout.strip()


def fetch(url):
    return run(['curl', '--fail', '--silent', '--show-error', '--location',
                '--connect-timeout', '15', '--max-time', '60', '--retry', '1', url])


def version_key(value):
    if not re.fullmatch(r'\d+(?:\.\d+)+', value):
        raise ValueError(f'不支持或无效的版本号：{value!r}')
    return tuple(map(int, value.split('.')))


def current(text):
    return re.search(r'^  version = "([^"]+)";', text, re.M).group(1)


def template_url(text):
    return re.search(r'^\s*url = "([^"]+)";', text, re.M).group(1)


def prefetch(url):
    try:
        data = json.loads(run(['nix', 'store', 'prefetch-file', url, '--json'], timeout=600))
    except subprocess.CalledProcessError:
        # Some vendor CDNs reset long HTTP/2 transfers. Retry with HTTP/1.1 and
        # resume the partial file; Nix still computes and verifies the real hash.
        print('  Nix 下载失败，使用 HTTP/1.1 断点续传重试')
        with tempfile.TemporaryDirectory(prefix='custom-prefetch-') as directory:
            name = Path(urlsplit(url).path).name
            path = Path(directory) / name
            run(['curl', '--http1.1', '--fail', '--silent', '--show-error', '--location',
                 '--retry', '5', '--retry-all-errors', '--connect-timeout', '15',
                 '--max-time', '180', '--continue-at', '-', '--output', str(path), url], timeout=1200)
            data = json.loads(run(['nix', 'store', 'prefetch-file', '--name', name, path.as_uri(), '--json'], timeout=120))
    if not re.fullmatch(r'sha256-[A-Za-z0-9+/]{43}=', data['hash']):
        raise ValueError('prefetch 返回无效 hash')
    return data


def replace_recipe(text, version, digest, url=None):
    version_key(version)
    text, count = re.subn(r'(^  version = ")[^"]+(";)',
                          lambda m: m[1] + version + m[2], text, count=1, flags=re.M)
    if count != 1:
        raise ValueError('找不到唯一 version 字段')
    text, count = re.subn(r'(\bhash = ")sha256-[A-Za-z0-9+/=]+(";)',
                          lambda m: m[1] + digest + m[2], text, count=1)
    if count != 1:
        raise ValueError('找不到 src hash 字段')
    if url:
        text = re.sub(r'(^\s*url = ")[^"]+(";)', lambda m: m[1] + url + m[2],
                      text, count=1, flags=re.M)
    return text


def atomic_write(path, data):
    mode = path.stat().st_mode & 0o777
    fd, name = tempfile.mkstemp(prefix='.' + path.name, dir=path.parent)
    try:
        with os.fdopen(fd, 'wb') as f:
            f.write(data)
        os.chmod(name, mode)
        os.replace(name, path)
    finally:
        if os.path.exists(name):
            os.unlink(name)


def trae_latest():
    # Public endpoint used by the official download page; no local logs, login,
    # machine ID or client-specific rollout parameters required.
    payload = json.loads(fetch(TRAE_LATEST_URL))
    if payload.get('success') is not True:
        raise ValueError('TRAE 官方下载清单请求失败')
    linux = payload['data']['manifest']['linux']
    cn = [item for item in linux['download'] if item.get('region') == 'cn']
    if len(cn) != 1:
        raise ValueError('TRAE 清单缺少唯一中国区 Linux 下载项')
    url = cn[0]['x64.deb']
    parsed = urlsplit(url)
    match = re.fullmatch(r'/obj/trae-com-cn/pkg/app/releases/stable/(\d+(?:\.\d+)+)/linux/TRAE_CN-linux-x64\.deb', parsed.path)
    if parsed.scheme != 'https' or parsed.netloc != 'lf-cdn.trae.com.cn' or parsed.query or parsed.fragment or not match:
        raise ValueError('TRAE 清单返回了非预期 stable/x64/deb 地址')
    ver = match[1]
    # "versions.version" is the marketing appVersion (3.x), NOT the deb build
    # version (2.3.x). Validate its association with this exact artifact instead.
    metadata = [item for item in linux['versions'] if item.get('region') == 'cn' and item.get('arch') == 'x64.deb']
    if len(metadata) != 1 or metadata[0].get('url') != url:
        raise ValueError('TRAE 下载地址与版本元数据不一致')
    print(f'  官方 Linux stable：应用 {metadata[0]["version"]} / deb {ver}')
    return ver, url


def trae_deb_version(data):
    path = data.get('storePath', data.get('path'))
    arch = run(['dpkg-deb', '-f', path, 'Architecture'])
    if arch != 'amd64':
        raise ValueError(f'下载的 deb 架构错误：{arch}')
    # deb control.Version is VS Code's version + timestamp, not TRAE's build.
    # Read the embedded product.json without extracting or executing the package.
    with subprocess.Popen(['dpkg-deb', '--fsys-tarfile', path], stdout=subprocess.PIPE,
                          stderr=tempfile.TemporaryFile()) as process:
        products = []
        with tarfile.open(fileobj=process.stdout, mode='r|') as archive:
            for member in archive:
                if member.name.removeprefix('./') == 'usr/share/trae-cn/resources/app/product.json':
                    if not member.isfile() or member.size > 1024 * 1024:
                        raise ValueError('TRAE product.json 不是有效普通文件')
                    products.append(json.load(archive.extractfile(member)))
        if process.wait(timeout=120) != 0 or len(products) != 1:
            raise ValueError('无法读取唯一 TRAE 产品元数据')
    product = products[0]
    if product.get('buildPlatform') != 'linux' or product.get('buildArch') != 'x64':
        raise ValueError('TRAE 产品平台不匹配')
    ver = product['tronBuildVersion']
    version_key(ver)
    print(f'  包内验证：应用 {product["appVersion"]} / 构建 {ver}')
    return ver


def discover(name, text, explicit=None):
    old = current(text)
    if name == 'qoder-cn':
        if explicit:
            raise ValueError('Qoder 固定 URL 不支持指定历史版本')
        # Do not trust HEAD fingerprints as proof of content identity. Nix fetches/hash-checks
        # the actual moving URL; it also reuses the resulting store content for the build.
        data = prefetch(QODER_URL)
        raw = run(['dpkg-deb', '-f', data.get('storePath', data.get('path')), 'Version'])
        ver = re.match(r'\d+(?:\.\d+)+', raw).group(0)
        if version_key(ver) < version_key(old):
            raise ValueError(f'拒绝降级 {old} → {ver}')
        return ver, QODER_URL, data['hash']
    if explicit:
        ver = explicit
        if name == 'trae-code':
            # The recipe may already contain an exact URL from an earlier run.
            version_key(ver)
            if version_key(ver) <= version_key(old):
                return None
            return ver, f'https://lf-cdn.trae.com.cn/obj/trae-com-cn/pkg/app/releases/stable/{ver}/linux/TRAE_CN-linux-x64.deb', None
    elif name == 'trae-code':
        ver, url = trae_latest()
        if version_key(ver) < version_key(old):
            raise ValueError(f'TRAE 官方清单版本回退 {old} → {ver}，拒绝声称已最新')
        if version_key(ver) == version_key(old):
            return None
        return ver, url, None
    elif name == 'flex-movie':
        ver = json.loads(fetch('https://flex-download.pages.dev/updates/latest.json'))['version']
    elif name == 'codebuddy':
        mk = fetch('https://raw.githubusercontent.com/JipZeonGit/codebuddy-ide-cn-linux/main/Makefile')
        def field(key, pattern):
            match = re.search(r'^' + key + r'\s*:=\s*(' + pattern + r')\s*$', mk, re.M)
            if not match:
                raise ValueError(f'CodeBuddy 上游缺少 {key}')
            return match[1]
        ver = field('CB_VERSION', r'[\d.]+')
        build = field('CB_BUILD', r'\d+')
        digest = field('CB_HASH', r'[0-9a-f]+')
        url = f'https://download.codebuddy.cn/aiide/linux-x64/CodeBuddy-linux-x64-{ver}.{build}-{digest}-cn.deb'
        if version_key(ver) < version_key(old):
            raise ValueError('CodeBuddy 上游版本回退')
        old_build = re.search(r'CodeBuddy-linux-x64-[\d.]+\.(\d+)-[0-9a-f]+-cn\.deb', template_url(text))
        if ver == old and old_build and int(build) < int(old_build[1]):
            raise ValueError('CodeBuddy 上游 build 回退')
        return None if url == template_url(text) else (ver, url, None)
    else:
        raise ValueError(f'{name} 使用 nix-update')
    if name == 'codebuddy':
        raise ValueError('CodeBuddy 请使用自动探测（需要完整 build/hash）')
    if version_key(ver) <= version_key(old):
        return None
    return ver, template_url(text).replace('${version}', ver), None


def update_one(name, apply, explicit=None):
    path = ROOT / 'packages/custom' / PACKAGES[name]
    relative = str(path.relative_to(ROOT))
    # A dirty unrelated system module is fine; never overwrite an edited package recipe.
    if apply and run(['git', 'status', '--porcelain', '--', relative]):
        raise ValueError(f'{relative} 有未提交修改，先处理该文件或跳过更新')
    before = path.read_bytes()
    text = before.decode()
    try:
        if name in ('qwen', 'cc-switch'):
            repo = 'youssefvdel/qwen-studio' if name == 'qwen' else 'farion1231/cc-switch'
            ver = explicit or json.loads(fetch(f'https://api.github.com/repos/{repo}/releases/latest'))['tag_name'].removeprefix('v')
            print(f'  锁定 {current(text)}，上游 {ver}')
            if not apply or version_key(ver) <= version_key(current(text)):
                return
            # Probe only /latest using bounded/retried curl, then let nix-update handle
            # the expression and hashes; no second full release-history download.
            run(['nix-update', '--flake', '--version=' + ver, name], timeout=900)
            if version_key(current(path.read_text())) < version_key(current(text)):
                raise ValueError('拒绝降级')
        else:
            candidate = discover(name, text, explicit)
            if candidate is None:
                print('  保留当前配方')
                return
            ver, url, digest = candidate
            print(f'  锁定 {current(text)}，候选 {ver}')
            if not apply:
                return
            if not digest:
                data = prefetch(url)
                if name == 'trae-code' and trae_deb_version(data) != ver:
                    raise ValueError('TRAE 产品构建号与官方清单地址不一致')
                digest = data['hash']
            updated = replace_recipe(text, ver, digest, url if name in ('codebuddy', 'trae-code') else None)
            atomic_write(path, updated.encode())
        if path.read_bytes() == before:
            print('  配方未变化')
            return
        subprocess.run(['nix', 'build', f'.#{name}', '--no-link', '--max-jobs', '2', '--cores', '2'],
                       cwd=ROOT, check=True, timeout=1800)
        print('  更新并构建通过（未暂存、未提交）')
    except BaseException:
        # Restore the exact pre-run bytes, not the index or HEAD.
        if path.read_bytes() != before:
            atomic_write(path, before)
        raise


@contextlib.contextmanager
def update_lock():
    location = Path(run(['git', 'rev-parse', '--git-path', 'custom-update.lock']))
    if not location.is_absolute():
        location = ROOT / location
    with location.open('a') as f:
        try:
            fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise RuntimeError('另一个批量更新正在运行') from None
        yield


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    parser.add_argument('--bump', action='store_true')
    parser.add_argument('--all', action='store_true')
    parser.add_argument('--verify', action='store_true', help='兼容旧用法；所有更新始终构建验证')
    parser.add_argument('package', nargs='?')
    parser.add_argument('version', nargs='?')
    args = parser.parse_args(argv)
    if args.bump and args.check:
        parser.error('--check 与 --bump 不能同时使用')
    name = 'qoder-cn' if args.package == 'qoder' else args.package
    if name and name not in PACKAGES:
        parser.error('不支持的包：' + name)
    if args.all and name or args.version and not name:
        parser.error('--all 不接受包名；版本必须对应一个包')
    if args.bump and not (args.all or name):
        parser.error('--bump 需要包名或 --all')
    failures = []
    with update_lock():
        for name in ([name] if name else PACKAGES):
            print(f'→ {name}', flush=True)
            try:
                update_one(name, args.bump, args.version)
            except Exception as error:
                print(f'  失败：{error}', file=sys.stderr, flush=True)
                failures.append(name)
    print('覆盖：' + ', '.join(PACKAGES))
    print('尚未自动化：dsh、qoder-cli-cn、qoder-wake、其他源码/静态/Wine 包；保留配方版本')
    if failures:
        print('失败包：' + ', '.join(failures) + '；本次不应继续 switch。成功更新保留供检查。', file=sys.stderr)
    return 1 if failures else 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (RuntimeError, KeyboardInterrupt) as error:
        sys.exit(str(error) or '已取消')
