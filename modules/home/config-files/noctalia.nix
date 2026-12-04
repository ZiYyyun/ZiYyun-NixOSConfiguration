/**
 * File: noctalia.nix
 * Author: ziyun
 * Date: 2026-08-17
 * Description: Home Manager integration for Noctalia settings.
 *
 * Noctalia keeps user settings in ~/.local/state/noctalia/settings.toml
 * (not XDG config). The repo file dotfiles/noctalia/settings.toml is the
 * declarative source.
 *
 * 为什么用 activation 拷贝而不是 home.file 链接：
 *  - home.file 会把 settings.toml 链接到 nix store 只读副本 → Noctalia 写
 *    配置（切换壁纸/调色板/主题）时 permission denied，设置保存失败 → 壁纸
 *    面板表现为"内置/社区壁纸列表空、切换不生效"。
 *  - activation 每次 switch 用 cp 强制覆盖成可写真实文件：Noctalia 可正常
 *    写入，rebuild 后恢复声明配置（同 KDE dotfiles v2 模式）。
 *
 * 壁纸目录：Noctalia 默认扫描 ~/Pictures/Wallpapers 作为壁纸库，缺目录则
 * 壁纸选择器列表为空。这里把仓库里的壁纸一并部署进去。
 */
{ config, lib, pkgs, ... }:

let
  settingsSrc = ../../../dotfiles/noctalia/settings.toml;
  wallpaperSrc = ../../../dotfiles/noctalia/wallpapers/noctalia-wallpaper.png;
in
{
  home.activation.noctaliaConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mkdir -p "$HOME/.local/state/noctalia"
    ${pkgs.coreutils}/bin/cp -f "${settingsSrc}" "$HOME/.local/state/noctalia/settings.toml"

    # 壁纸库目录：Noctalia 默认扫描 ~/Pictures/Wallpapers。
    mkdir -p "$HOME/Pictures/Wallpapers"
    ${pkgs.coreutils}/bin/cp -f "${wallpaperSrc}" "$HOME/Pictures/Wallpapers/noctalia-wallpaper.png"
  '';
}
