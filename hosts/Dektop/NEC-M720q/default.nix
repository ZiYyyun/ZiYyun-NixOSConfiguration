# NEC PC-MKL31CZG3（Mate 迷你主机 / ThinkCentre M720q Tiny 同平台），UEFI 启动。
# 硬件策略：优先使用官方 nixos-hardware（Coffee Lake CPU/iGPU + common-pc + common-pc-ssd），
# 官方未覆盖的增量硬件细节（蓝牙、thermald、zram、fwupd 等）放在 modules/system/hardware/nec-m720q.nix。
# 完整桌面栈：KDE Plasma 6 + Niri（workstation.nix）+ Flatpak + WinBoat + WayDroid。
{ inputs, ... }:
{
  imports = [
    inputs.nix-flatpak.nixosModules.nix-flatpak
    # 官方 nixos-hardware 无 ThinkCentre M720q/NEC 独立 profile，但提供 Coffee Lake 专用的 CPU+UHD630 模块
    # （未在 nixosModules 顶层导出，flake 中按路径直接引用，覆盖微码/i915 initrd/enable_guc=2/intel-media-driver/legacy OpenCL）
    "${inputs.nixos-hardware}/common/cpu/intel/coffee-lake"
    inputs.nixos-hardware.nixosModules.common-pc
    inputs.nixos-hardware.nixosModules.common-pc-ssd

    ../../common/hardware-configuration.nix
    ../../common/boot/uefi.nix
    ./hardware-configuration.nix
    ../../../modules/system/desktop/workstation.nix
    ../../../modules/system/hardware/nec-m720q.nix
    ../../../modules/system/services/flatpak.nix
    ../../../modules/system/services/winboat.nix
    ../../../modules/system/services/waydroid.nix
  ];

  # waydroid 全声明式，镜像放 Nix store（需显式开启才会启用模块配置）。
  services.waydroid.enable = true;

  # 外接 2560×1440 HDMI 显示器（P24H2GP）：sddm-astronaut 默认画布为 1920x1080/11pt，按 2K 分辨率适度缩放。
  services.displayManager.sddm.astronautThemeConfig = {
    ScreenWidth = "2560";
    ScreenHeight = "1440";
    FontSize = "15";
  };
  services.displayManager.sddm.cursorSize = 32;
}
