# 仓库托管用户配置文件的入口。
{ ... }:
{
  imports = [
    ./fcitx5.nix
    ./fonts.nix
    ./kde.nix
    ./libreoffice.nix
    ./niri.nix
    ./noctalia.nix
    ./qtcreator.nix
    ./user-dirs.nix
    ./wezterm.nix
  ];
}
