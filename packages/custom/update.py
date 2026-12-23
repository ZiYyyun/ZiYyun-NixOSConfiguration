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


def proxy_env():
    """宿主侧下载用的环境：优先沿用已有代理变量，否则读 GNOME 系统代理。

    nix 守护进程/构建沙箱内没有代理变量，直接下载 GitHub 大文件会挂住（0 字节、
    无超时）；所以所有外网请求都在用户会话里由 curl 发出。
    """
    env = os.environ.copy()
    if env.get('https_proxy') or env.get('HTTPS_PROXY'):
        return env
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
    return env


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


def prefetch(url):
    """在用户会话里下载后交给 nix 算 hash，避免沙箱内无线代理而挂死。"""
    name = Path(urlsplit(url).path).name
    with tempfile.TemporaryDirectory(prefix='custom-prefetch-') as directory:
        path = Path(directory) / name
        try:
            run(['curl', '--http1.1', '--fail', '--silent', '--show-error', '--location',
                 '--retry', '3', '--retry-all-errors', '--connect-timeout', '15',
                 '--max-time', '900', '--continue-at', '-', '--output', str(path), url],
                timeout=960, env=proxy_env())
            data = json.loads(run(['nix', 'store', 'prefetch-file', '--name', name,
                                   path.as_uri(), '--json'], timeout=300, env=NIX_ENV))
        except (subprocess.CalledProcessError, subprocess.TimeoutExpired):
            # 用户侧也下载不了（例如未配置代理）时，退回 nix 自带下载，但受
            # NIX_CONFIG 的连接超时限制，不会再无限卡住。
            print('  用户侧下载失败，回退 nix prefetch')
            data = json.loads(run(['nix', 'store', 'prefetch-file', url, '--json'],
                                  timeout=900, env=NIX_ENV))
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
        url = f'https://download.codebuddy.cn/aiide/linux-x64/CodeBuddy-linux-x64-{ver}.{build}-{digest}-cn.deb'
        if version_key(ver) < version_key(old):
            raise ValueError('CodeBuddy 上游版本回退')
        old_build = re.search(r'CodeBuddy-linux-x64-[\d.]+\.(\d+)-[0-9a-f]+-cn\.deb', template_url(text))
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


def update_one(name, apply, explicit=None):
    path = ROOT / 'packages/custom' / PACKAGES[name]
    relative = str(path.relative_to(ROOT))
    # A dirty unrelated system module is fine; never overwrite an edited package recipe.
    if apply and run(['git', 'status', '--porcelain', '--', relative]):
        raise ValueError(f'{relative} 有未提交修改，先处理该文件或跳过更新')
    before = path.read_bytes()
    text = before.decode()
    try:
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
        # 只有拿到真实 hash 才一次性写入 version+hash，避免中途中断留下半写配方。
        updated = replace_recipe(text, ver, digest, url if name in ('codebuddy', 'trae-code') else None)
        atomic_write(path, updated.encode())
        if path.read_bytes() == before:
            print('  配方未变化')
            return
        subprocess.run(['nix', 'build', f'.#{name}', '--no-link', '--max-jobs', '2', '--cores', '2'],
                       cwd=ROOT, check=True, timeout=1800, env=NIX_ENV)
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
