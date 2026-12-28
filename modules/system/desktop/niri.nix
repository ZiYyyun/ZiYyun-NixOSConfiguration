# Niri Wayland 合成器与配套 portal/helper。
{ pkgs, ... }:
{
  imports = [ ./noctalia.nix ];

  hardware.graphics = {
    enable = true;
  };

  programs.niri.enable = true;
  programs.niri.package = pkgs.niri;

  xdg.portal = {
    enable = true;
    xdgOpenUsePortal = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-gnome
    ];
  };

  environment.systemPackages = with pkgs; [
    brightnessctl
    fuzzel
    grim
    mako
    networkmanagerapplet
    pavucontrol
    playerctl
    swaylock
    slurp
    swaybg
    swappy
    wl-clipboard
    xwayland-satellite
  ];
}
