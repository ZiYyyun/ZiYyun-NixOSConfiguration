#!/usr/bin/env python3
"""Dispatch local flake switch through a pre-evaluation update command."""
import json
import fcntl
import os
from pathlib import Path
import pwd
import subprocess
import sys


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


def main(config, args):
    bypass = '--skip-custom-updates' in args
    args = [a for a in args if a != '--skip-custom-updates']
    if not bypass and should_update(args, config['repository']):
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
        # Keep the lock through native rebuild and its exec, not only during update.
        os.set_inheritable(lock_fd, True)
        env = os.environ.copy()
        env['HOME'] = user.pw_dir
        env['USER'] = user.pw_name
        env['LOGNAME'] = user.pw_name
        env.pop('XDG_CACHE_HOME', None)
        print('[custom-update] 先更新自打包配方；成功后才执行原生 rebuild。', flush=True)
        result = subprocess.run(config['command'], cwd=config['repository'], env=env, **kwargs)
        if result.returncode:
            sys.exit('[custom-update] 更新失败，未执行 switch。修复后重试；离线使用 --skip-custom-updates。')
    os.execv(config['rebuild'], [config['rebuild'], *args])


if __name__ == '__main__':
    with open(sys.argv[1]) as f:
        config = json.load(f)
    main(config, sys.argv[2:])
