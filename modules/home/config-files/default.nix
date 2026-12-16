# config-files/default.nix：仓库托管用户配置文件的入口。
{ ... }:
{
  imports = [
    ./fcitx5.nix
    ./fonts.nix
    ./kde.nix
    ./libreoffice.nix
    ./niri.nix
    # 上游 noctalia flake 有 dirtyShortRev bug，暂时禁用
    # ./noctalia.nix
    ./qtcreator.nix
    ./user-dirs.nix
    ./wezterm.nix
  ];
}
