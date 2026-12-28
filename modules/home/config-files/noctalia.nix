# Noctalia 设置（~/.local/state/noctalia）用 activation 拷贝，不用 home.file 链接：
# 链接到只读 store 会让保存失败，表现为壁纸列表空、切换不生效。
{ config, lib, pkgs, ... }:

let
  settingsSrc = ../../../dotfiles/noctalia/settings.toml;
  wallpaperSrc = ../../../wallpaper/wallpaper3_dark.jpg;
in
{
  home.activation.noctaliaConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mkdir -p "$HOME/.local/state/noctalia"
    # 仅首次初始化；后续 rebuild 保留用户通过设置界面保存的配置。
    if [ ! -e "$HOME/.local/state/noctalia/settings.toml" ]; then
      ${pkgs.coreutils}/bin/cp "${settingsSrc}" "$HOME/.local/state/noctalia/settings.toml"
      chmod u+w "$HOME/.local/state/noctalia/settings.toml"
    fi

    # 壁纸库目录，缺了选择器列表为空
    mkdir -p "$HOME/Pictures/Wallpapers"
    ${pkgs.coreutils}/bin/cp -f "${wallpaperSrc}" "$HOME/Pictures/Wallpapers/wallpaper3_dark.jpg"
  '';
}
