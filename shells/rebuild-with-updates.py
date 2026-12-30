#!/usr/bin/env python3
"""Dispatch local flake switch through a pre-evaluation update command."""
import fcntl
import json
import os
from pathlib import Path
import pwd
import shutil
import subprocess
import sys
import time


def should_update(args, repository):
    # No updates for informational commands, rollback or prebuilt store activation.
    if any(a in args for a in ('--help', '-h', '--version', '--rollback', '--no-flake', '--store-path', '--dry-run')):
        return False
    if any(a.startswith('--store-path=') for a in args):
        return False
    # Inspect only the actual positional action, not option values called "switch".
    actions = {'switch', 'boot', 'test', 'build', 'dry-build', 'dry-activate',
               'build-vm', 'build-vm-with-bootloader', 'list-generations', 'repl', 'edit'}
    values = {'--flake', '--target-host', '--build-host', '--profile-name', '-p',
              '--specialisation', '--file', '-f', '--attr', '-A', '--log-format',
              '--max-jobs', '-j', '--cores', '--out-link', '-o', '--elevate',
              '--builders', '--include', '-I'}
    action = None
    flake = None
    i = 0
    while i < len(args):
        a = args[i]
        if a in ('--option', '--arg', '--argstr', '--override-input', '--override-flake'):
            i += 3
            continue
        if a in values:
            if i + 1 >= len(args):
                return False  # native CLI reports malformed invocation
            if a == '--flake':
                flake = args[i + 1]
            i += 2
            continue
        if a.startswith('--flake='):
            flake = a.split('=', 1)[1]
        elif a in actions and action is None:
            action = a
        i += 1
    if action != 'switch' or flake is None:
        return False
    source = flake.split('#', 1)[0] or '.'
    if source.startswith('path:'):
        source = source[5:]
    # Remote, git+file, revision-pinned and query inputs retain native semantics.
    if ':' in source or '?' in source:
        return False
    return Path(source).resolve() == Path(repository).resolve()


def interactive():
    return sys.stdin.isatty() and sys.stdout.isatty()


def paint(text, code, stream=None):
    stream = sys.stdout if stream is None else stream
    if stream.isatty() and os.environ.get('TERM') != 'dumb' and 'NO_COLOR' not in os.environ:
        return f'\033[{code}m{text}\033[0m'
    return text


def status(mark, text, code='36', stream=None):
    stream = sys.stdout if stream is None else stream
    print(f"  {paint(mark, code, stream)} {text}", file=stream, flush=True)


def choose_packages(names):
    """Explicit opt-in selection; cancellation aborts the whole switch."""
    if not interactive():
        raise SystemExit('--select-custom-updates 需要交互终端；自动运行请省略此参数。')
    print()
    status('›', '选择更新包  ' + paint('默认全部', '2'))
    width = max((len(name) for name in names), default=0) + 8
    columns = 2 if len(names) > 3 and shutil.get_terminal_size().columns >= width * 2 + 4 else 1
    rows = (len(names) + columns - 1) // columns
    for row in range(rows):
        cells = [f'{index + 1:>2}  {names[index]}'.ljust(width)
                 for index in range(row, len(names), rows)]
        print('    ' + '  '.join(cells).rstrip())
    print('\n    ' + paint('回车 全部 · 编号 空格/逗号分隔 · n 跳过更新 · q 取消', '2'))
    while True:
        try:
            answer = input('    ' + paint('选择 › ', '36')).strip()
        except (EOFError, KeyboardInterrupt):
            print()
            status('–', '已取消 switch', '33')
            raise SystemExit(130)
        if answer.lower() == 'q':
            status('–', '已取消 switch', '33')
            raise SystemExit(130)
        if answer.lower() == 'n':
            return []
        if not answer:
            return names
        try:
            indices = {int(part) for part in answer.replace(',', ' ').split()}
            if not indices or not indices <= set(range(1, len(names) + 1)):
                raise ValueError
            return [name for index, name in enumerate(names, 1) if index in indices]
        except ValueError:
            status('!', '请输入列表中的编号，或使用 n / q。', '33')


def build_update_command(base, selected, all_names):
    """按选择裁剪更新命令；空选择返回 None（不更新）。"""
    if not selected:
        return None
    command = []
    skip_next = False
    for arg in base:
        if skip_next:
            skip_next = False
            continue
        if arg in ('--all', '--verify'):
            continue
        if arg == '--only':
            skip_next = True
            continue
        if arg.startswith('--only='):
            continue
        command.append(arg)
    if len(selected) == len(all_names):
        command.append('--all')
    else:
        command += ['--only', ','.join(selected)]
    return [*command, '--verify']


def run_rebuild(config, args):
    # Native output, terminal and exit status; no output parsing or prompt capture.
    os.execv(config['rebuild'], [config['rebuild'], *args])


def main(config, args):
    bypass = '--skip-custom-updates' in args
    select = '--select-custom-updates' in args
    args = [a for a in args if a not in ('--skip-custom-updates', '--select-custom-updates')]
    is_switch = should_update(args, config['repository'])

    update = is_switch and not bypass
    if select and (not is_switch or bypass):
        sys.exit('--select-custom-updates 仅用于本仓库 switch，不能与 --skip-custom-updates 同用。')

    if is_switch:
        print('\n  ' + paint('NixOS  /  switch', '1;36'))
        print('  ' + paint(Path(config['repository']).name, '2'), flush=True)

    if update:
        user = pwd.getpwnam(config['user'])
        if os.geteuid() not in (0, user.pw_uid):
            sys.exit('请以配置的仓库用户运行，或使用 sudo nixos-rebuild。')
        kwargs = {}
        if os.geteuid() == 0:
            kwargs = dict(user=user.pw_uid, group=user.pw_gid, extra_groups=os.getgrouplist(user.pw_name, user.pw_gid))
        lock_path = subprocess.check_output(
            ['git', '-C', config['repository'], 'rev-parse', '--git-path', 'custom-switch.lock'], text=True, **kwargs).strip()
        lock_path = Path(config['repository']) / lock_path
        lock_fd = os.open(lock_path, os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW, 0o600)
        if os.geteuid() == 0:
            os.fchown(lock_fd, user.pw_uid, user.pw_gid)
        try:
            fcntl.flock(lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            sys.exit('另一个更新/switch 正在运行。')
        # Keep the lock through native rebuild, not only during update.
        os.set_inheritable(lock_fd, True)
        env = os.environ.copy()
        env['HOME'] = user.pw_dir
        env['USER'] = user.pw_name
        env['LOGNAME'] = user.pw_name
        env.pop('XDG_CACHE_HOME', None)

        command = config['command']
        if select:
            names = subprocess.run([*command, '--list'], cwd=config['repository'], env=env,
                                   text=True, capture_output=True, **kwargs)
            if names.returncode:
                sys.exit('无法获取更新包列表，未执行 switch。\n' + names.stderr)
            names = [name.strip() for name in names.stdout.splitlines() if name.strip()]
            if not names:
                sys.exit('更新包列表为空，未执行 switch。')
            chosen = choose_packages(names)
            command = build_update_command(command, chosen, names)
            update = command is not None
            if chosen:
                status('›', '已选 ' + str(len(chosen)) + ' 项 · ' + ', '.join(chosen))
            else:
                status('–', '1/2  跳过更新 · 本次选择', '33')
        if update:
            print()
            status('›', '1/2  更新自打包配方')
            started = time.monotonic()
            result = subprocess.run(command, cwd=config['repository'], env=env, **kwargs)
            if result.returncode:
                status('✗', '更新失败 · 未执行 switch', '31', sys.stderr)
                print('    修复后重试；离线部署加 --skip-custom-updates。', file=sys.stderr)
                raise SystemExit(1)
            status('✓', f'更新检查完成 · {time.monotonic() - started:.1f}s', '32')
    elif bypass and is_switch:
        status('–', '1/2  跳过更新 · --skip-custom-updates', '33')

    if is_switch:
        print()
        status('›', '2/2  构建并切换系统')
        print(flush=True)
    run_rebuild(config, args)


if __name__ == '__main__':
    with open(sys.argv[1]) as f:
        config = json.load(f)
    try:
        main(config, sys.argv[2:])
    except KeyboardInterrupt:
        status('–', '操作已中断 · 当前状态请查看上方原生输出', '33', sys.stderr)
        sys.exit(130)
