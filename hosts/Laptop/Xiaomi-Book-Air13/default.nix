/**
 * File: default.nix
 * Author: ziyun
 * Date: 2026-09-06
 * Description: Host profile for Xiaomi Book Air 13 (2022, Intel Alder Lake 翻转本).
 *
 * nixos-hardware 说明：官方无本机机型（xiaomi 下仅 redmibook 15/16，均非 Alder Lake），
 * 所以改用其通用栈：common-cpu-intel（Intel 微码 + i915/VAAPI）+ common-pc-laptop
 * + common-pc-ssd。机型专属细节放 modules/system/hardware/xiaomi-book-air13.nix。
 * 桌面走 GNOME（GDM + GNOME Shell），与其他机器的 KDE/Niri 栈分离：
 * GNOME 模块见 modules/system/desktop/gnome.nix，不进 workstation.nix。
 */
{ inputs, pkgs, ... }:
{
  imports = [
    inputs.nix-flatpak.nixosModules.nix-flatpak
    inputs.nixos-hardware.nixosModules.common-cpu-intel
    inputs.nixos-hardware.nixosModules.common-pc-laptop
    inputs.nixos-hardware.nixosModules.common-pc-ssd

    ../../common/hardware-configuration.nix
    ../../common/boot/uefi.nix
    ./hardware-configuration.nix
    # 本机桌面：GNOME 为主，Niri 作为备选会话。
    # 不引 workstation.nix（那会同时带入 Plasma6），只按需取用各模块；
    # 显示管理器仍由 gnome.nix 里的 SDDM 提供，登录界面与其它机器一致。
    ../../../modules/system/desktop/gnome.nix
    ../../../modules/system/desktop/niri.nix
    ../../../modules/system/hardware/xiaomi-book-air13.nix
    # 性能/资源调优，独立文件（xiaomi-book-air13.nix 是 nixos-hardware PR 文件）
    ../../../modules/system/hardware/xiaomi-book-air13-perf.nix
    ../../../modules/system/services/flatpak.nix
    ../../../modules/system/services/winboat.nix
    ../../../modules/system/services/waydroid.nix
  ];

  # 全声明式 waydroid（镜像走 Nix store，见 waydroid.nix）。
  services.waydroid.enable = true;

  # workstation.nix 里带着 programs.steam.enable，本机不走那套共享栈，
  # 这里显式补回，保持与其他机器一致的游戏能力。
  programs.steam.enable = true;

  # SDDM 登录界面缩放：屏幕 2880x1800，而 astronaut 主题默认按 1920x1080
  # 画布 + FontSize 11 绘制，实际只占屏幕 ~60%，看起来过小。
  # 这里把画布设成原生分辨率（元素随根高度等比放大到 167%），字号同步放大到
  # 22pt（约为 11pt 的 200%）。想要 175% 视觉大小可把 FontSize 改成 "19"。
  services.displayManager.sddm.astronautThemeConfig = {
    ScreenWidth = "2880";
    ScreenHeight = "1800";
    FontSize = "22";
  };

  # CLion：只装本机（packages/system/development.nix 是全机共享的，不往里加）。
  # 注意它是 unfree 包，cache.nixos.org 没有预构建产物，首次 rebuild 会从
  # download.jetbrains.com 拉 ~1.4GB 再解包，耗时较久属正常。
  environment.systemPackages = [ pkgs.jetbrains.clion ];
}
