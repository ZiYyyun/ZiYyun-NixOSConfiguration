# GNOME 使用 ddterm；KDE 的 Yakuake 配置保持独立。
{ osConfig, lib, ... }:
{
  config = lib.mkIf osConfig.services.desktopManager.gnome.enable {
    dconf.settings."org/gnome/shell/extensions/ddterm" = {
      theme-variant = "dark";
      use-system-font = false;
      custom-font = "JetBrainsMono Nerd Font 12";
      use-theme-colors = false;
      foreground-color = "#cdd6f4";
      background-color = "#1e1e2e";
      transparent-background = false;
      window-size = 0.45;
      show-scrollbar = false;
      audible-bell = false;
      tab-policy = "automatic";
      show-animation = lib.mkForce "ease-out-cubic";
      hide-animation = lib.mkForce "ease-in-cubic";
    };
  };
}
