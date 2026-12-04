/**
 * File: gnome.nix
 * Description: GNOME desktop stack for hosts that do not use the shared
 *   KDE/Niri stack, but keep the repository's SDDM login theme.
 *
 * 与 kde.nix / niri.nix 互斥的部分只是 Plasma6 本身：一个 host 只能有一个
 * 桌面会话管理器，所以本模块不放进 workstation.nix，由需要的 host 单独 import。
 *
 * 显示管理器仍用 SDDM（不是 GDM），这样登录界面保持 sddm-astronaut 主题，
 * 与其它机器一致；SDDM 能正常列出 GNOME / Niri 的 wayland 会话。
 */
{ pkgs, ... }:
{
  services.xserver.enable = true;

  # 沿用仓库统一的 SDDM（主题由 modules/system/services/sddm.nix 提供）。
  # 不用 GDM：GNOME 只是会话之一，登录界面不该跟着换。
  services.displayManager.sddm.enable = true;
  services.desktopManager.gnome.enable = true;

  # GNOME Wayland 会话需要图形加速（等价于 niri.nix 里的设置）。
  hardware.graphics.enable = true;

  # GNOME 默认不显示传统托盘图标，fcitx5 的输入法状态图标需要这个扩展。
  # 仅在 GNOME 会话启用它，不影响 KDE。
  services.desktopManager.gnome.extraGSettingsOverrides = ''
    [org.gnome.shell]
    enabled-extensions=['appindicatorsupport@rgcjonas.gmail.com']
  '';

  # 小米翻转本的自动旋转：GNOME 直接消费 iio-sensor-proxy
  # （hardware.sensor.iio.enable，见 modules/system/hardware/xiaomi-book-air13.nix）。

  environment.systemPackages = with pkgs; [
    gnome-tweaks
    gnomeExtensions.appindicator
  ];
}
