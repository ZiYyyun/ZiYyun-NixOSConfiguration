#!/usr/bin/env python3
"""Update custom recipes before evaluation; never stage, commit or push files."""
import argparse
import contextlib
import fcntl
import json
import os
from pathlib import Path
import re
import socket
import subprocess
import sys
import tarfile
import tempfile
import time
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


def checked_proxy_env(env):
    """Reject a stopped local proxy with a useful error before curl retries."""
    value = env.get('https_proxy') or env.get('HTTPS_PROXY') or env.get('all_proxy') or env.get('ALL_PROXY')
    if value:
        parsed = urlsplit(value)
        if parsed.hostname in ('localhost', '127.0.0.1', '::1'):
            port = parsed.port or (443 if parsed.scheme == 'https' else 80)
            try:
                with socket.create_connection((parsed.hostname, port), timeout=2):
                    pass
            except OSError:
                raise RuntimeError(f'本机代理 {parsed.hostname}:{port} 未监听；请先开启 FlClash 代理，再重试。离线部署可用 --skip-custom-updates。') from None
    return env


def proxy_env():
    """宿主侧下载用的环境：优先沿用已有代理变量，否则读 GNOME 系统代理。

    nix 守护进程/构建沙箱内没有代理变量，直接下载 GitHub 大文件会挂住（0 字节、
    无超时）；所以所有外网请求都在用户会话里由 curl 发出。
    """
    env = os.environ.copy()
    if env.get('https_proxy') or env.get('HTTPS_PROXY'):
        return checked_proxy_env(env)
    try:
        def gsetting(schema, key):
            return run(['gsettings', 'get', schema, key]).strip().strip("'")

        if gsetting('org.gnome.system.proxy', 'mode') == 'manual':
            host = gsetting('org.gnome.system.proxy.https', 'host') or '127.0.0.1'
            port = gsetting('org.gnome.system.proxy.https', 'port')
            value = f'http://{host}:{port}'
            env.setdefault('http_proxy', value)
            env.setdefault('https_proxy', value)
    except Exception:
        # 经 sudo 调用时可能读不到 dconf；按本机约定回退到常见代理端口。
        try:
            with socket.create_connection(('127.0.0.1', 7890), timeout=2):
                env.setdefault('http_proxy', 'http://127.0.0.1:7890')
                env.setdefault('https_proxy', 'http://127.0.0.1:7890')
        except OSError:
            pass
    return checked_proxy_env(env)


# 让 nix 自带下载快速失败而不是无限等待；连接超时单位是秒。
NIX_ENV = {**os.environ, 'NIX_CONFIG': 'connect-timeout = 15'}


def fetch(url):
    return run(['curl', '--fail', '--silent', '--show-error', '--location',
                '--connect-timeout', '15', '--max-time', '60', '--retry', '1', url],
               env=proxy_env())


def version_key(value):
    if not re.fullmatch(r'\d+(?:\.\d+)+', value):
        raise ValueError(f'不支持或无效的版本号：{value!r}')
    return tuple(map(int, value.split('.')))


def current(text):
    return re.search(r'^  version = "([^"]+)";', text, re.M).group(1)


def template_url(text):
    return re.search(r'^\s*url = "([^"]+)";', text, re.M).group(1)


def remote_size(url, env):
    """HEAD 拿总大小，拿不到就返回 0（进度里只显示已下载量）。"""
    try:
        headers = run(['curl', '--silent', '--head', '--location', '--max-time', '10', url], env=env)
    except (subprocess.CalledProcessError, subprocess.TimeoutExpired):
        return 0
    size = 0
    for line in headers.splitlines():
        key, _, value = line.partition(':')
        if key.strip().lower() == 'content-length' and value.strip().isdigit():
            size = int(value)
    return size


def download(url, path, limits, env, label, timeout=960):
    """curl 下载并打印实时进度，避免长时间无输出让人以为卡死。"""
    total = remote_size(url, env)
    interactive = sys.stdout.isatty()
    started = time.monotonic()
    next_report = 15.0
    last_width = 0
    process = subprocess.Popen(
        ['curl', '--http1.1', '--fail', '--silent', '--show-error', '--location',
         '--retry', '1', '--retry-all-errors', '--continue-at', '-', '--no-progress-meter',
         '--output', str(path), *limits, url],
        cwd=ROOT, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
    try:
        while process.poll() is None:
            time.sleep(1)
            elapsed = time.monotonic() - started
            size = path.stat().st_size if path.exists() else 0
            speed = size / elapsed / 1048576 if elapsed else 0
            if interactive:
                tail = f'{size / 1048576:.1f} MB'
                if total:
                    filled = min(30, int(30 * size / total))
                    gauge = '█' * filled + '░' * (30 - filled)
                    row = f'  {label} [{gauge}] {int(size * 100 / total):3d}% {tail}/{total / 1048576:.1f} MB {speed:.2f} MB/s'
                else:
                    spin = '⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
                    row = f'  {label} [{spin[int(elapsed) % len(spin)]}] {tail} {speed:.2f} MB/s'
                sys.stdout.write('\r' + row + ' ' * max(0, last_width - len(row)))
                sys.stdout.flush()
                last_width = len(row)
            elif elapsed >= next_report:
                next_report = elapsed + 15
                print(f'  {label}下载中 {size / 1048576:.1f} MB（{speed:.2f} MB/s）', flush=True)
            if elapsed > timeout:
                process.kill()
                process.wait()
                if interactive:
                    print('\r\x1b[K', end='', flush=True)
                raise subprocess.TimeoutExpired('curl', timeout)
    except BaseException:
        if process.poll() is None:
            process.kill()
            process.wait()
        raise
    error = process.stderr.read()
    if interactive:
        print('\r\x1b[K', end='', flush=True)
    if process.returncode:
        if error.strip():
            print('  curl: ' + error.strip().splitlines()[-1], flush=True)
        raise subprocess.CalledProcessError(process.returncode, 'curl')
    print(f'  {label}下载完成（{path.stat().st_size / 1048576:.1f} MB）', flush=True)


def github_asset_transport(url):
    match = re.fullmatch(r'https://github.com/([^/]+)/([^/]+)/releases/download/([^/]+)/([^/?]+)', url)
    if not match:
        return url, []
    owner, repo, tag, _ = match.groups()
    release = json.loads(fetch(f'https://api.github.com/repos/{owner}/{repo}/releases/tags/{tag}'))
    assets = [asset for asset in release.get('assets', []) if asset.get('browser_download_url') == url]
    prefix = f'https://api.github.com/repos/{owner}/{repo}/releases/assets/'
    if len(assets) != 1 or not re.fullmatch(re.escape(prefix) + r'[0-9]+', assets[0].get('url', '')):
        raise ValueError('GitHub 官方发布附件无法唯一匹配原 URL')
    return assets[0]['url'], ['--header', 'Accept: application/octet-stream']


def prefetch(url):
    """在用户会话里下载后交给 nix 算 hash，避免沙箱内无线代理而挂死。

    境内 CDN 先直连，GitHub 发布附件走官方 API 并优先代理；低速超时后明确失败。
    """
    name = Path(urlsplit(url).path).name
    transport, headers = github_asset_transport(url)
    env = proxy_env()
    proxy = (env.get('https_proxy') or env.get('HTTPS_PROXY') or env.get('http_proxy')
             or env.get('HTTP_PROXY') or env.get('all_proxy') or env.get('ALL_PROXY'))
    direct_env = {k: v for k, v in os.environ.items()
                  if k.lower() not in ('http_proxy', 'https_proxy', 'all_proxy')}

    strategies = [('直连', direct_env, ['--connect-timeout', '8', '--max-time', '300',
                                       '--speed-limit', '65536', '--speed-time', '15'])]
    if proxy:
        strategies.append(('代理', {**direct_env, 'http_proxy': proxy, 'https_proxy': proxy},
                           ['--connect-timeout', '15', '--max-time', '900',
                            '--speed-limit', '1024', '--speed-time', '30']))
    if headers and proxy:
        strategies.reverse()  # GitHub API uses the configured proxy first.

    with tempfile.TemporaryDirectory(prefix='custom-prefetch-') as directory:
        path = Path(directory) / name
        downloaded = None
        for label, curl_env, limits in strategies:
            try:
                download(transport, path, [*headers, *limits], curl_env, label)
                downloaded = label
                break
            except (subprocess.CalledProcessError, subprocess.TimeoutExpired):
                print(f'  {label}下载失败', flush=True)
        try:
            if downloaded:
                data = json.loads(run(['nix', 'store', 'prefetch-file', '--name', name,
                                       path.as_uri(), '--json'], timeout=300, env=NIX_ENV))
            else:
                raise RuntimeError(f'直连与代理下载均失败，保留当前配方：{url}')
        except (subprocess.CalledProcessError, subprocess.TimeoutExpired):
            raise RuntimeError(f'下载失败：{url}')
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
    if name in ('qwen', 'cc-switch'):
        repo = 'youssefvdel/qwen-studio' if name == 'qwen' else 'farion1231/cc-switch'
        ver = explicit or json.loads(fetch(f'https://api.github.com/repos/{repo}/releases/latest'))['tag_name'].removeprefix('v')
        version_key(ver)
        print(f'  锁定 {old}，上游 {ver}')
        if version_key(ver) <= version_key(old):
            return None
        # 模板已用 ${version} 插值，只替换版本号即可得到下载地址。
        return ver, template_url(text).replace('${version}', ver), None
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
        base = field('CB_BASE_URL', r'https://download\.codebuddy\.cn/aiide/linux-x64/(?:CodeBuddy|WorkBuddyCode)-linux-x64-')
        suffix = field('CB_SUFFIX', r'-cn\.deb')
        url = f'{base}{ver}.{build}-{digest}{suffix}'
        if version_key(ver) < version_key(old):
            raise ValueError('CodeBuddy 上游版本回退')
        old_build = re.search(r'(?:CodeBuddy|WorkBuddyCode)-linux-x64-[\d.]+\.(\d+)-[0-9a-f]+-cn\.deb', template_url(text))
        if ver == old and old_build and int(build) < int(old_build[1]):
            raise ValueError('CodeBuddy 上游 build 回退')
        return None if url == template_url(text) else (ver, url, None)
    else:
        raise ValueError(f'{name} 不支持自动探测')
    if name == 'codebuddy':
        raise ValueError('CodeBuddy 请使用自动探测（需要完整 build/hash）')
    if version_key(ver) <= version_key(old):
        return None
    return ver, template_url(text).replace('${version}', ver), None


def update_fields_only(text):
    return replace_recipe(text, '0.0.0', 'sha256-' + 'A' * 43 + '=', 'https://example.invalid/source')


def recipe_write_allowed(relative, text):
    if not run(['git', 'status', '--porcelain', '--', relative]):
        return True
    base = subprocess.run(['git', 'show', f'HEAD:{relative}'], cwd=ROOT, text=True, capture_output=True)
    # Repeated updates may replace only the fields owned by the updater.
    return base.returncode == 0 and update_fields_only(base.stdout) == update_fields_only(text)


def update_one(name, apply, explicit=None):
    path = ROOT / 'packages/custom' / PACKAGES[name]
    relative = str(path.relative_to(ROOT))
    before = path.read_bytes()
    text = before.decode()
    wrote = False
    try:
        candidate = discover(name, text, explicit)
        if candidate is None:
            print('  保留当前配方')
            return
        ver, url, digest = candidate
        print(f'  锁定 {current(text)}，候选 {ver}')
        if not apply:
            return
        # No-op checks are safe on dirty recipes; only protect actual writes.
        if not recipe_write_allowed(relative, text):
            raise ValueError(f'{relative} 有未提交的非版本字段改动，请先处理该文件；未覆盖现有配方')
        if not digest:
            data = prefetch(url)
            if name == 'trae-code' and trae_deb_version(data) != ver:
                raise ValueError('TRAE 产品构建号与官方清单地址不一致')
            digest = data['hash']
        # 只有拿到真实 hash 才一次性写入 version+hash，避免中途中断留下半写配方。
        updated = replace_recipe(text, ver, digest, url if name in ('codebuddy', 'trae-code') else None)
        if path.read_bytes() != before:
            raise ValueError(f'{relative} 在探测期间被修改，取消写入')
        atomic_write(path, updated.encode())
        wrote = True
        if path.read_bytes() == before:
            print('  配方未变化')
            return
        subprocess.run(['nix', 'build', f'.#{name}', '--no-link', '--max-jobs', '2', '--cores', '2'],
                       cwd=ROOT, check=True, timeout=1800, env=NIX_ENV)
        print('  更新并构建通过（未暂存、未提交）')
    except BaseException:
        # Restore the exact pre-run bytes, not the index or HEAD.
        if wrote and path.read_bytes() != before:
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
    parser.add_argument('--list', action='store_true', help='列出可自动更新的包（每行一个）')
    parser.add_argument('--only', action='append', default=[], metavar='PKG[,PKG]',
                        help='只更新指定包，可重复或逗号分隔')
    parser.add_argument('package', nargs='?')
    parser.add_argument('version', nargs='?')
    args = parser.parse_args(argv)
    if args.list:
        print('\n'.join(PACKAGES))
        return 0
    if args.bump and args.check:
        parser.error('--check 与 --bump 不能同时使用')
    name = 'qoder-cn' if args.package == 'qoder' else args.package
    if name and name not in PACKAGES:
        parser.error('不支持的包：' + name)
    chosen = [item.strip() for group in args.only for item in group.split(',') if item.strip()]
    unknown = [item for item in chosen if item not in PACKAGES]
    if unknown:
        parser.error('不支持的包：' + ', '.join(unknown))
    if chosen and (name or args.all):
        parser.error('--only 不能与包名或 --all 同时使用')
    if args.all and name or args.version and not name:
        parser.error('--all 不接受包名；版本必须对应一个包')
    if args.bump and not (args.all or name or chosen):
        parser.error('--bump 需要包名、--all 或 --only')
    failures = []
    with update_lock():
        for target in (chosen or ([name] if name else list(PACKAGES))):
            print(f'→ {target}', flush=True)
            try:
                update_one(target, args.bump, args.version)
            except Exception as error:
                print(f'  失败：{error}', file=sys.stderr, flush=True)
                failures.append(target)
    print('覆盖：' + ', '.join(PACKAGES))
    print('尚未自动化：dsh、qoder-cli-cn、qoder-wake、其他源码/静态/Wine 包；保留配方版本')
    if failures:
        print('失败包：' + ', '.join(failures) + '；本次不应继续 switch。成功更新保留供检查。', file=sys.stderr)
    return 1 if failures else 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        print('\n已取消更新；未执行 switch。', file=sys.stderr)
        sys.exit(130)
    except RuntimeError as error:
        sys.exit(str(error))
