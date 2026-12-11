# edge.nix：Edge 书签基线复现（dotfiles/edge/Bookmarks 为权威，脚本双向同步）。
# 不用 home.file 链接：Edge 保存书签时原子替换会把链接换成普通文件。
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

  # 启用 mimeapps.list 管理，下面的声明才生效
  xdg.mimeApps.enable = true;

  # FDM（Flatpak）会抢 http/https 导致 app 内登录回调被拦；顺带保住 clash/ccswitch 关联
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
