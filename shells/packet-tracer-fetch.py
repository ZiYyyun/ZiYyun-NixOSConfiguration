#!/usr/bin/env python3
"""packet-tracer-fetch.py —— 一键把 Cisco Packet Tracer 9.0.1 塞进 Nix store。

为什么需要它
------------
`packages/system/apps.nix` 里的 `cisco-packet-tracer_9` 走 nixpkgs 的
`requireFile`：闭源 .deb 不进 nixpkgs，只要求它在 /nix/store 里，名字必须是

    CiscoPacketTracer_901_Ubuntu_64bit.deb
    内容 sha256 必须是 sha256-NoPdh+d5iFNyrpo1wabllNEvST5knnxpdAhynBRZR5s=

netacad 官方下载要登录 Cisco SSO，没法在换机/重装时复现。所以这里用 archive.org
的公开直链取同一个文件：**hash 是写死的**，镜像被篡改也过不了校验，安全性等价
于从官方下载。

做四件事
--------
1. 下载（可断点续传、可走代理；也可以 --file 指定已下载好的文件）
2. 校验 sha256（与 nixpkgs 里固定的 SRI 完全一致才继续）
3. `sudo nix-store --add-fixed sha256` 入库
4. 自动去掉 `packages/system/apps.nix` 里 `# cisco-packet-tracer_9` 的注释

用法
----
    python3 shells/packet-tracer-fetch.py                 # 全自动
    python3 shells/packet-tracer-fetch.py --proxy http://127.0.0.1:7897
    python3 shells/packet-tracer-fetch.py --file ~/Downloads/CiscoPacketTracer_901_Ubuntu_64bit.deb
    python3 shells/packet-tracer-fetch.py --url https://example.com/CiscoPacketTracer_901_Ubuntu_64bit.deb
    python3 shells/packet-tracer-fetch.py --verify-only <文件>   # 只校验
    python3 shells/packet-tracer-fetch.py --no-enable            # 只入库，不改 apps.nix

跑完执行： sudo nixos-rebuild switch --flake .#<host>
"""

from __future__ import annotations

import argparse
import base64
import hashlib
import os
import re
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request

FILE_NAME = "CiscoPacketTracer_901_Ubuntu_64bit.deb"
# nixpkgs/pkgs/by-name/ci/cisco-packet-tracer_9/package.nix 里固定的 hash（SRI）
EXPECTED_SRI = "sha256-NoPdh+d5iFNyrpo1wabllNEvST5knnxpdAhynBRZR5s="
# 首选公开镜像；--url 可覆盖/追加
CANDIDATES = [
    f"https://archive.org/download/packettracer901/{FILE_NAME}",
]
CHUNK = 1 << 20  # 1 MiB
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APPS_NIX = os.path.join(REPO, "packages", "system", "apps.nix")


def log(msg: str) -> None:
    print(msg, flush=True)


def die(msg: str, code: int = 1) -> "NoReturn":  # noqa: F821
    print(f"错误: {msg}", file=sys.stderr, flush=True)
    sys.exit(code)


def sha256_sri(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for block in iter(lambda: fh.read(CHUNK), b""):
            h.update(block)
    return "sha256-" + base64.b64encode(h.digest()).decode()


def human(n: float) -> str:
    for unit in ("B", "KiB", "MiB", "GiB"):
        if n < 1024 or unit == "GiB":
            return f"{n:.1f}{unit}" if unit != "B" else f"{int(n)}B"
        n /= 1024
    return f"{n:.1f}GiB"


def download(url: str, dest: str, proxy: str | None) -> None:
    """带断点续传的下载，写入 dest.part，完成后改名。"""
    part = dest + ".part"
    have = os.path.getsize(part) if os.path.exists(part) else 0

    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    if have:
        req.add_header("Range", f"bytes={have}-")
        log(f"  断点续传：已有 {human(have)}")

    handlers = []
    if proxy:
        handlers.append(urllib.request.ProxyHandler({"http": proxy, "https": proxy}))
    opener = urllib.request.build_opener(*handlers)

    try:
        resp = opener.open(req, timeout=60)
    except urllib.error.HTTPError as e:
        if e.code == 416:  # 已下载完整
            os.replace(part, dest)
            return
        raise
    except urllib.error.URLError as e:
        die(f"下载失败（{url}）：{e.reason}\n可加 --proxy http://127.0.0.1:7897，或手动下载后用 --file 指定")

    total = int(resp.headers.get("Content-Length") or 0) + (have if resp.status == 206 else 0)
    mode = "ab" if resp.status == 206 else "wb"
    if mode == "wb":
        have = 0

    t0, last = time.time(), 0.0
    with open(part, mode) as out:
        while True:
            block = resp.read(CHUNK)
            if not block:
                break
            out.write(block)
            have += len(block)
            now = time.time()
            if now - last > 0.5:
                speed = have / max(now - t0, 1e-6)
                pct = f"{have * 100 / total:.1f}%" if total else "?"
                print(f"\r  {human(have)} / {human(total) if total else '?'} ({pct}) {human(speed)}/s   ",
                      end="", flush=True)
                last = now
    print()
    os.replace(part, dest)


def ensure_store(path: str) -> str:
    """nix-store --add-fixed sha256，返回 /nix/store/... 路径。"""
    if shutil.which("nix-store") is None:
        die("找不到 nix-store，请在 NixOS 上运行")
    cmd = ["nix-store", "--add-fixed", "sha256", os.path.abspath(path)]
    if os.geteuid() != 0:
        if shutil.which("sudo") is None:
            die("需要 root 权限写入 /nix/store，但找不到 sudo")
        cmd = ["sudo"] + cmd
    log(f"$ {' '.join(cmd)}")
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0:
        die(f"入库失败：{res.stderr.strip()}")
    store_path = res.stdout.strip().splitlines()[-1] if res.stdout.strip() else ""
    if not store_path.startswith("/nix/store/"):
        die(f"没拿到 store 路径：{res.stdout!r}")
    return store_path


def enable_in_apps_nix() -> None:
    """把 apps.nix 里被注释掉的 cisco-packet-tracer_9 打开（幂等）。"""
    if not os.path.exists(APPS_NIX):
        log(f"跳过：找不到 {APPS_NIX}")
        return
    with open(APPS_NIX, encoding="utf-8") as fh:
        text = fh.read()
    if re.search(r"^\s*cisco-packet-tracer_9\s*$", text, re.M):
        log("apps.nix 里已经是启用状态，跳过")
        return
    new, n = re.subn(
        r"^(?P<indent>\s*)#\s*cisco-packet-tracer_9\s*$",
        r"\g<indent>cisco-packet-tracer_9",
        text,
        flags=re.M,
    )
    if not n:
        log("apps.nix 里没找到 `# cisco-packet-tracer_9` 这一行，请手动启用")
        return
    with open(APPS_NIX, "w", encoding="utf-8") as fh:
        fh.write(new)
    log(f"已启用：{os.path.relpath(APPS_NIX, REPO)}")


def main() -> None:
    ap = argparse.ArgumentParser(
        description="下载/校验 Cisco Packet Tracer 9.0.1 的 .deb 并加入 Nix store",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=__doc__,
    )
    ap.add_argument("--file", help="已下载好的 .deb 路径（跳过下载）")
    ap.add_argument("--url", action="append", default=[], help="自定义下载直链，可重复")
    ap.add_argument("--proxy", help="HTTP(S) 代理，例如 http://127.0.0.1:7897")
    ap.add_argument("--out-dir", default=os.path.expanduser("~/.cache/packet-tracer"),
                    help="下载缓存目录（默认 ~/.cache/packet-tracer）")
    ap.add_argument("--verify-only", metavar="PATH", help="只校验文件 hash，不入库")
    ap.add_argument("--no-enable", action="store_true", help="只入库，不改 apps.nix")
    ap.add_argument("--force", action="store_true", help="忽略已有缓存，重新下载")
    args = ap.parse_args()

    # ---------- 只校验 ----------
    if args.verify_only:
        got = sha256_sri(args.verify_only)
        log(f"期望: {EXPECTED_SRI}\n实际: {got}")
        sys.exit(0 if got == EXPECTED_SRI else 1)

    # ---------- 取文件 ----------
    if args.file:
        path = os.path.abspath(os.path.expanduser(args.file))
        if not os.path.isfile(path):
            die(f"文件不存在：{path}")
        log(f"使用本地文件：{path}")
    else:
        os.makedirs(args.out_dir, exist_ok=True)
        path = os.path.join(args.out_dir, FILE_NAME)
        if os.path.exists(path) and not args.force:
            log(f"已有缓存：{path}（--force 可强制重下）")
        else:
            if args.force and os.path.exists(path):
                os.remove(path)
            last_err = None
            for url in args.url + CANDIDATES:
                log(f"下载：{url}")
                try:
                    download(url, path, args.proxy)
                    break
                except Exception as e:  # noqa: BLE001 - 换下一个镜像
                    last_err = e
                    log(f"  失败：{e}")
            else:
                die(f"所有镜像都失败（最后一个错误：{last_err}）")

    # ---------- 校验 ----------
    size = os.path.getsize(path)
    log(f"校验 sha256：{human(size)}")
    got = sha256_sri(path)
    if got != EXPECTED_SRI:
        die("hash 不匹配，文件可能被篡改或版本不对\n"
            f"  期望 {EXPECTED_SRI}\n  实际 {got}\n"
            "  （确认文件名是 CiscoPacketTracer_901_Ubuntu_64bit.deb，版本 9.0.1）")
    log("hash 一致 ✓")

    # ---------- 入库 ----------
    store_path = ensure_store(path)
    log(f"已入库：{store_path}")
    if os.path.basename(store_path).split("-", 1)[-1] != FILE_NAME:
        log(f"注意：store 文件名不是 {FILE_NAME}，requireFile 可能找不到")

    # ---------- 启用 ----------
    if not args.no_enable:
        enable_in_apps_nix()

    log("\n完成。下一步：\n  sudo nixos-rebuild switch --flake .#<host>\n"
        "登录后命令为 packettracer9（桌面也会有 Cisco Packet Tracer 图标）。")


if __name__ == "__main__":
    main()
