#!/usr/bin/env bash
# File: update.sh — packages/custom 自定义包的上游更新检查/升级助手
# Author: ziyun
#
# 用法:
#   ./update.sh                     # 检查所有可自动查询上游的包，报告可更新项
#   ./update.sh --bump <包名>        # 升级到自动探测到的最新版（改 version + hash）
#   ./update.sh --bump <包名> <ver>  # 手动指定版本升级（用于 trae-code 等无清单源的包）
#   ./update.sh --bump --all        # 升级所有探测到更新的自动包
#   ./update.sh --bump --all --verify  # 同上，但每个包 bump 后跑 nix build 验证，失败则回退
#
# 各包版本来源:
#   flex-movie   https://flex-download.pages.dev/updates/latest.json (Tauri 清单)
#   qwen         GitHub releases (youssefvdel/qwen-studio)
#   codebuddy    JipZeonGit/codebuddy-ide-cn-linux 的 Makefile (CB_*)
#   qoder        URL 固定(永远最新)。用远端 Last-Modified/Content-Length 指纹判断
#                是否变化，变了才下载 deb，版本号从 deb control 里读 → 全自动
#   trae-code    官方 CDN 无版本清单/索引（latest.json、目录列举都是 404），
#                但 Trae 自己的更新检查会把新版本下载地址写进日志
#                (~/.config/Trae CN/logs/**)，从中取最大版本号 → 全自动；
#                也可手动 --bump trae-code <版本> 指定。
#   webapps/winapps/其余 vendored 静态包  无上游版本，跳过
#
# bump 只改文件里的 version/hash 并用 `nix store prefetch-file` 预取真实 hash。
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO"

# jq 未安装时经 nix shell 提供后重入本脚本
if ! command -v jq >/dev/null 2>&1; then
    exec nix shell nixpkgs#jq -c bash "$0" "$@"
fi

GH_PROXY="https://ghfast.top"   # 国内直连 GitHub raw 的加速代理

MODE="check"
ALL=0
VERIFY=0
PKG=""
EXPLICIT_VER=""
while [ $# -gt 0 ]; do
    case "$1" in
        --check)  MODE="check" ;;
        --bump)   MODE="bump" ;;
        --all)    ALL=1 ;;
        --verify) VERIFY=1 ;;
        -h|--help) sed -n '2,22p' "$0"; exit 0 ;;
        *) if [ -z "$PKG" ]; then PKG="$1"
           elif [ -z "$EXPLICIT_VER" ]; then EXPLICIT_VER="$1"
           else echo "多余参数: $1" >&2; exit 1; fi ;;
    esac
    shift
done

# 当前 flake 里登记的版本
cur() { nix eval --raw ".#packages.x86_64-linux.$1.version" 2>/dev/null || echo "?"; }

# 预取 URL 的 SRI hash
prefetch() { nix store prefetch-file "$1" --json | jq -r '.hash'; }

# —— qoder：URL 永远指向最新版，没有版本号可用 ——
QODER_URL="https://ide.qoder.com.cn/qoder/release/lastest/qoder-cn_amd64.deb"
# 远端指纹缓存（Last-Modified|Content-Length）。体积 187MB，不能用「每次下载再比 hash」
# 的方式检查更新，先用 HEAD 指纹判断，变了才真正下载。
QODER_FP_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/ziyun-nixos/qoder-upstream.fp"

qoder_remote_fp() {
    local h; h=$(curl -sIL --max-time 30 "$QODER_URL" 2>/dev/null || true)
    h=${h//$'\r'/}
    printf '%s|%s' \
        "$(sed -n 's/^[Ll]ast-[Mm]odified: *//p' <<<"$h" | tail -1)" \
        "$(sed -n 's/^[Cc]ontent-[Ll]ength: *//p' <<<"$h" | tail -1)"
}

# deb 的 control Version 字段（如 1.25.1 或 1.26.0-1745400000，统一取前面的数字段）
deb_version() {
    local out
    if command -v dpkg-deb >/dev/null 2>&1; then
        out=$(dpkg-deb -f "$1" Version)
    else
        out=$(nix shell nixpkgs#dpkg -c dpkg-deb -f "$1" Version)
    fi
    sed -n 's/^[^0-9]*\([0-9][0-9.]*\).*/\1/p' <<<"$out" | head -1
}

# —— 上游最新版本探测 ——
up_flex_movie()  { curl -sL "https://flex-download.pages.dev/updates/latest.json" | jq -r .version; }
up_qwen()        { curl -sL "https://api.github.com/repos/youssefvdel/qwen-studio/releases/latest" | jq -r .tag_name | sed 's/^v//'; }
up_git_head()    { git ls-remote "$GH_PROXY/https://github.com/$1.git" refs/heads/main | awk '{print $1}'; }
# codebuddy: Makefile 的 CB_VERSION/CB_BUILD/CB_HASH → "4.11.3.37298507-2345dde1"
up_codebuddy()   { local mk v b h
                   mk=$(curl -sL "$GH_PROXY/https://raw.githubusercontent.com/JipZeonGit/codebuddy-ide-cn-linux/main/Makefile")
                   v=$(sed -n 's/^.*CB_VERSION[[:space:]]*:=[[:space:]]*\([0-9.]*\).*/\1/p' <<<"$mk")
                   b=$(sed -n 's/^.*CB_BUILD[[:space:]]*:=[[:space:]]*\([0-9]*\).*/\1/p' <<<"$mk")
                   h=$(sed -n 's/^.*CB_HASH[[:space:]]*:=[[:space:]]*\([0-9a-f]*\).*/\1/p' <<<"$mk")
                   [ -n "$v$b$h" ] && echo "$v.$b-$h"; }
# trae-code: 解析 Trae 自己日志里的更新下载地址。
# 上界是最近一次运行 Trae 时它检测到的版本——没检测到就保持当前版本，
# 不会误降级（配合下面的 is_newer 使用）。
up_trae()        { local d="${TRAE_LOG_DIR:-$HOME/.config/Trae CN/logs}" v
                   [ -d "$d" ] || return 0
                   v=$(grep -rhoE "releases/stable/[0-9]+(\.[0-9]+)+/linux/TRAE_CN-linux-x64\.deb" "$d" 2>/dev/null \
                       | sed -E 's|.*/stable/([0-9.]+)/.*|\1|' | sort -V | tail -1)
                   [ -n "$v" ] && echo "$v"; }

# 上游确实更新了才返回 0（$1=当前 $2=上游），避免上游探测失败/回退导致降级
is_newer() { [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -1)" = "$2" ]; }

# 取文件里第一处 fetchurl url（模板，含 ${version} 占位）
file_url() { sed -n 's/^.*url = "\([^"]*\)".*/\1/p' "$1" | head -1; }

# —— 通用 bump 原语 ——
set_version() { sed -i "s|^  version = \".*\";|  version = \"$2\";|" "$1"; }
set_hash()    { sed -i "s|hash = \"sha256-[A-Za-z0-9+/=]*\"|hash = \"$2\"|" "$1"; }

# 单文件 + URL 模板含 ${version} 的包（flex-movie/qwen/trae-code/qoder）
bump_simple() { # $1=attr $2=dir $3=newver $4=url模板
    local f="packages/custom/dist/$2/default.nix"
    local new_hash
    new_hash=$(prefetch "${4//\$\{version\}/$3}")
    set_version "$f" "$3"
    set_hash "$f" "$new_hash"
    echo "  已更新 $f → version=$3 hash=${new_hash:0:20}..."
}

bump_codebuddy() { # $1=fullVer "4.11.3.37298507-2345dde1"
    local f="packages/custom/dist/codebuddy/default.nix"
    local short="${1%.*-*}"  # 去掉 .build-hash → 4.11.3
    local url="https://download.codebuddy.cn/aiide/linux-x64/CodeBuddy-linux-x64-$1-cn.deb"
    local new_hash; new_hash=$(prefetch "$url")
    set_version "$f" "$short"
    sed -i "s|CodeBuddy-linux-x64-[0-9.]*-[0-9a-f]*-cn\.deb|CodeBuddy-linux-x64-$1-cn.deb|" "$f"
    set_hash "$f" "$new_hash"
    echo "  已更新 $f → version=$short url=...$1... hash=${new_hash:0:20}..."
}

# qoder 是否有新版本（0=有）。顺带把新指纹记到 QODER_NEW_FP 供 bump 后落盘。
qoder_changed() {
    local fp; fp=$(qoder_remote_fp)
    [ -n "${fp%%|*}" ] || return 1                  # 拿不到响应头就当作无更新
    [ "$fp" != "$(cat "$QODER_FP_CACHE" 2>/dev/null || true)" ] || return 1
    QODER_NEW_FP="$fp"
    return 0
}

# 全自动：下载最新 deb → hash 由 prefetch 得出 → version 从 deb control 读
bump_qoder() {
    local f="packages/custom/dist/qoder/default.nix" json path hash ver
    json=$(nix store prefetch-file "$QODER_URL" --json)
    # 新版本 nix 输出 storePath，老版本是 path
    path=$(jq -r '.storePath // .path' <<<"$json")
    hash=$(jq -r '.hash' <<<"$json")
    ver=$(deb_version "$path")
    if [ -z "$ver" ]; then echo "  读不出 deb 版本号，放弃本次 bump" >&2; return 1; fi
    set_version "$f" "$ver"
    set_hash "$f" "$hash"
    mkdir -p "$(dirname "$QODER_FP_CACHE")"
    printf '%s' "${QODER_NEW_FP:-$(qoder_remote_fp)}" > "$QODER_FP_CACHE"
    echo "  已更新 $f → version=$ver hash=${hash:0:20}..."
}

# —— 定义自动化包表: attr|类型|上游探测函数名 ——
AUTO_PKGS="flex-movie|simple|flex_movie
qwen|simple|qwen
trae-code|simple|trae
codebuddy|codebuddy|codebuddy
qoder|qoder|qoder"

# --verify 模式：bump 后跑 nix build 验证，失败则回退该包改动
verify_pkg() {
    local attr="$1"; shift
    local files="$*"
    echo "  [verify] nix build .#$attr ..."
    if nix build ".#packages.x86_64-linux.$attr" --no-link 2>&1 | tail -3; then
        echo "  [verify] $attr 构建通过"
        return 0
    else
        echo "  [verify] $attr 构建失败，回退改动: $files"
        for f in $files; do git -C "$REPO" checkout -- "$f" 2>/dev/null || true; done
        return 1
    fi
}

# bump 后可选验证：VERIFY=1 时跑 nix build，失败回退；VERIFY=0 直接计数
maybe_verify() { # $1=attr  $2..=files to revert on failure
    local attr="$1"; shift
    if [ "$VERIFY" = 0 ]; then OK=$((OK+1)); return 0; fi
    verify_pkg "$attr" "$@" && OK=$((OK+1)) || FAIL=$((FAIL+1))
}

check_one() { # $1=attr $2=upstreamLatest
    local c u; c=$(cur "$1"); u="$2"
    if [ "$c" = "$u" ]; then printf "  %-12s %-16s (=)   已是最新\n" "$1" "$c"
    else printf "  %-12s %-16s (→)   可更新到 %s\n" "$1" "$c" "$u"; fi
}

echo "== 上游版本检查 $(date '+%F %H:%M') =="

case "$MODE" in
check)
    for line in $AUTO_PKGS; do
        IFS='|' read -r attr _ name <<<"$line"
        if [ "$name" = qoder ]; then
            if qoder_changed; then
                printf "  %-12s %-16s (→)   上游已更新，可 --bump qoder\n" qoder "$(cur qoder-cn)"
            else
                printf "  %-12s %-16s (=)   已是最新（HEAD 指纹未变）\n" qoder "$(cur qoder-cn)"
            fi
            continue
        fi
        latest=$(up_"$name")
        [ "$name" = codebuddy ] && latest="${latest%.*-*}"  # attr 只存短版本，比对前去掉 .build-hash
        check_one "$attr" "$latest"
    done
    echo "  webapps/winapps/vendored   (i)   静态包，无上游版本"
    ;;
bump)
    OK=0; FAIL=0
    if [ "$ALL" = 1 ]; then
        for line in $AUTO_PKGS; do
            IFS='|' read -r attr kind name <<<"$line"
            nf="packages/custom/dist/$attr/default.nix"
            if [ "$kind" = qoder ]; then
                qoder_changed || continue
                echo "→ qoder $(cur qoder-cn) → 上游已更新"
                bump_qoder && maybe_verify qoder-cn "$nf"
                continue
            fi
            local_ver=$(cur "$attr"); latest=$(up_"$name")
            if is_newer "$local_ver" "$latest"; then
                echo "→ $attr $local_ver → $latest"
                case "$kind" in
                    simple)    bump_simple "$attr" "$attr" "$latest" "$(file_url "$nf")"
                               maybe_verify "$attr" "$nf" ;;
                    codebuddy) bump_codebuddy "$latest"
                               maybe_verify "$attr" "$nf" ;;
                esac
            fi
        done
    elif [ -n "$PKG" ]; then
        nf=""
        case "$PKG" in
            flex-movie|qwen)
                v="${EXPLICIT_VER:-$(up_"$PKG")}"
                nf="packages/custom/dist/$PKG/default.nix"
                bump_simple "$PKG" "$PKG" "$v" "$(file_url "$nf")"
                maybe_verify "$PKG" "$nf" ;;
            trae-code)
                # 不给版本号时从 Trae 日志里取（顶上角更新提示落盘的位置）
                v="${EXPLICIT_VER:-$(up_trae)}"
                [ -n "$v" ] || { echo "trae-code: 日志里没有新版本信息，请手动给版本号: ./update.sh --bump trae-code <版本>"; exit 1; }
                nf="packages/custom/dist/trae-code/default.nix"
                bump_simple trae-code trae-code "$v" "$(file_url "$nf")"
                maybe_verify trae-code "$nf" ;;
            qoder)
                nf="packages/custom/dist/qoder/default.nix"
                if [ -n "$EXPLICIT_VER" ]; then
                    # 手动指定版本时仍按老的 URL 模板走（hash 自动算）
                    bump_simple qoder qoder "$EXPLICIT_VER" "$(file_url "$nf")"
                else
                    bump_qoder || exit 1   # 不带版本号：自动读上游 deb 的 control
                fi
                maybe_verify qoder-cn "$nf" ;;
            codebuddy)
                v="${EXPLICIT_VER:-$(up_codebuddy)}"
                nf="packages/custom/dist/codebuddy/default.nix"
                bump_codebuddy "$v"
                maybe_verify codebuddy "$nf" ;;
            *) echo "未知包: $PKG（支持: $AUTO_PKGS 的首列 + qoder/trae-code）" >&2; exit 1 ;;
        esac
    else
        echo "用法: $0 --bump <包名> [版本]  或  $0 --bump --all" >&2
        exit 1
    fi
    if [ "$OK" -gt 0 ]; then
        git -C "$REPO" add packages/custom
        echo "已 git add（成功 $OK 个$( [ "$FAIL" -gt 0 ] && echo "，失败 $FAIL 个已回退")）"
    else
        echo "无成功升级$( [ "$FAIL" -gt 0 ] && echo "（$FAIL 个失败已回退")）"
    fi
    ;;
esac
