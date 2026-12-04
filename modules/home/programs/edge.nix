/**
 * File: edge.nix
 * Author: ziyun
 * Date: 2026-10-01
 * Description: Microsoft Edge 浏览器数据复现（书签同步 + http/https 默认应用）。
 *
 * 复现边界：
 *  - 已复现：扩展（modules/system/services/edge.nix 企业策略强制安装）。
 *  - 可复现：书签 —— dotfiles/edge/Bookmarks 是权威基线，通过
 *    edge-export-bookmarks / edge-import-bookmarks 脚本与 Edge profile 双向同步。
 *  - 不可复现且不进仓库：cookies / 登录态（Cookies 是 SQLite，含凭据，动态变化）。
 *    登录态由「PWA 与 Edge 共享 profile」解决：主浏览器登录一次，PWA 通用。
 *
 * 为什么不用 home.file 链接：Edge 保存书签时原子替换（temp+rename）会把链接换成
 * 普通文件，导致下次 rebuild 冲突。脚本方式更安全：手动决定何时同步。
 *
 * 默认浏览器固化：FDM（Flatpak）的 desktop 文件声明了 x-scheme-handler/http;https，
 * 曾把系统默认 http/https handler 抢成自己，导致 app 里的网页跳转（如 IDE 登录
 * 回调）被 FDM 拦截。这里显式声明默认走 Edge，rebuild 后不被 FDM 抢占。
 */
{ pkgs, ... }:

let
  repo = "/home/ziyun/Documents/GitHub/ZiYyun-NixOSConfiguration";
  repoBookmarks = "${repo}/dotfiles/edge/Bookmarks";

  edgeExport = pkgs.writeShellScriptBin "edge-export-bookmarks" ''
    set -e
    if pgrep -f "microsoft-edge" >/dev/null 2>&1; then
      echo "错误：Edge/PWA 正在运行，书签可能被占用。请先退出再导出。" >&2
      exit 1
    fi
    if [ ! -f "$HOME/.config/microsoft-edge/Default/Bookmarks" ]; then
      echo "错误：未找到 ~/.config/microsoft-edge/Default/Bookmarks" >&2
      exit 1
    fi
    mkdir -p "${repo}/dotfiles/edge"
    cp -f "$HOME/.config/microsoft-edge/Default/Bookmarks" "${repoBookmarks}"
    echo "书签已导出 → ${repoBookmarks}"
  '';

  edgeImport = pkgs.writeShellScriptBin "edge-import-bookmarks" ''
    set -e
    if pgrep -f "microsoft-edge" >/dev/null 2>&1; then
      echo "错误：Edge/PWA 正在运行，导入会丢失其运行中改动。请先退出再导入。" >&2
      exit 1
    fi
    if [ ! -f "${repoBookmarks}" ]; then
      echo "错误：未找到 ${repoBookmarks}（先跑 edge-export-bookmarks 生成基线）" >&2
      exit 1
    fi
    mkdir -p "$HOME/.config/microsoft-edge/Default"
    cp -f "${repoBookmarks}" "$HOME/.config/microsoft-edge/Default/Bookmarks"
    echo "书签已从仓库导入 → ~/.config/microsoft-edge/Default/Bookmarks"
  '';
in
{
  home.packages = [ edgeExport edgeImport ];

  # 启用 mimeapps.list 管理，使下面的默认应用声明生效。
  xdg.mimeApps.enable = true;

  # 显式声明 http/https 默认走 Edge（含已有的 clash/ccswitch 关联，防止
  # home-manager 覆盖 mimeapps.list 时丢失）。
  xdg.mimeApps.defaultApplications = {
    "x-scheme-handler/ccswitch" = "cc-switch-handler.desktop";
    "x-scheme-handler/clash" = "clash-verge.desktop";
    "x-scheme-handler/clash-verge" = "clash-verge.desktop";
    "x-scheme-handler/http" = "microsoft-edge.desktop";
    "x-scheme-handler/https" = "microsoft-edge.desktop";
    "x-scheme-handler/about" = "microsoft-edge.desktop";
    "x-scheme-handler/unknown" = "microsoft-edge.desktop";
    "text/html" = "microsoft-edge.desktop";
  };
}
