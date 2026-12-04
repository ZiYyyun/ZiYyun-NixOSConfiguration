/**
 * File: workstation.nix
 * Description: Shared desktop stack for every graphical host.
 *
 * Keep KDE Plasma, Niri, and Noctalia together so every machine exposes the
 * same sessions and consumes the same repository-managed user configuration.
 */
{ ... }:
{
  imports = [
    ./kde.nix
    ./niri.nix
    # Temporarily disabled while upstream noctalia flake has dirtyShortRev bug.
    # ./noctalia.nix
  ];

  # Steam 原生包（nixpkgs steam 模块：udev 规则、32 位 GL（enable32Bit）、
  # 字体等由模块自动配置，见 nixos/modules/programs/steam.nix）。
  programs.steam.enable = true;
}
