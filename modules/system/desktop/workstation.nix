# workstation.nix：所有图形主机共享的桌面栈（KDE + Niri 并存）。
{ ... }:
{
  imports = [
    ./kde.nix
    ./niri.nix
    # 上游 noctalia flake 有 dirtyShortRev bug，暂时禁用
    # ./noctalia.nix
  ];

  # Steam 原生包，udev 规则/32 位 GL/字体由模块自动配置
  programs.steam.enable = true;
}
