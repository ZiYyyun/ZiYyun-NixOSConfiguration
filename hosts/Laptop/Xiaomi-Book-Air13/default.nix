# 小米 Book Air 13（2022，Alder Lake 翻转本）：官方无本机 profile，用通用 Intel 笔记本栈；
# 机型细节（键盘/背光/网卡/传感器）见 modules/system/hardware/xiaomi-book-air13.nix，桌面走 GNOME。
{ inputs, pkgs, config, ... }:
{
  imports = [
    inputs.nix-flatpak.nixosModules.nix-flatpak
    inputs.nixos-hardware.nixosModules.common-cpu-intel
    inputs.nixos-hardware.nixosModules.common-pc-laptop
    inputs.nixos-hardware.nixosModules.common-pc-ssd

    ../../common/hardware-configuration.nix
    ../../common/boot/uefi.nix
    ./hardware-configuration.nix
    # 不引 workstation.nix（会带入 Plasma6）；登录器仍由 gnome.nix 的 SDDM 提供。
    ../../../modules/system/desktop/gnome.nix
    ../../../modules/system/desktop/niri.nix
    ../../../modules/system/hardware/xiaomi-book-air13.nix
    ../../../modules/system/hardware/xiaomi-book-air13-perf.nix
    ../../../modules/system/services/flatpak.nix
    ../../../modules/system/services/winboat.nix
    ../../../modules/system/services/waydroid.nix
  ];

  # waydroid 全声明式，镜像放 Nix store。
  services.waydroid.enable = true;

  # 宿主模块同时安装 Workstation、vmmon/vmnet 和网络/USB 服务。
  # 不使用厂商 bundle 安装器向 /usr 或当前内核目录写文件。
  virtualisation.vmware.host.enable = true;

  # 本机 switch 求值前更新自打包应用，不通过午夜定时任务提交/推送。
  programs.custom-update-rebuild = {
    enable = true;
    repository = "/home/ziyun/Documents/GitHub/ZiYyun-NixOSConfiguration";
    user = "ziyun";
    command = [ "bash" "packages/custom/update.sh" "--bump" "--all" "--verify" ];
    runtimeInputs = with pkgs; [ bash python3 nix-update dpkg curl git config.nix.package ];
  };

  # 不走 workstation.nix，显式补回 Steam。
  programs.steam.enable = true;

  # 面板 2880x1800（254 PPI），主题按 1920x1080/11pt 画布绘制，这里放大约 2 倍。
  services.displayManager.sddm.astronautThemeConfig = {
    ScreenWidth = "2880";
    ScreenHeight = "1800";
    FontSize = "22";
  };

  # 指针同步放大到 48px（24 × 2），否则这块屏上几乎看不见。
  services.displayManager.sddm.cursorSize = 48;

  # 只本机装 CLion；unfree 无缓存，首次构建从 JetBrains 拉 ~1.4GB。
  environment.systemPackages = [ pkgs.jetbrains.clion ];
}
