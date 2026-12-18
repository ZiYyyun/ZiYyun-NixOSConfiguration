# nec-m720q.nix：NEC PC-MKL31CZG3（ThinkCentre M720q Tiny 同平台，主板 312E / Subsys 17aa:312e）增量硬件适配。
#
# 已由官方 nixos-hardware（common/cpu/intel/coffee-lake + common-pc + common-pc-ssd）及 workstation.nix 覆盖：
# - Intel CPU 微码更新、i915 initrd、i915.enable_guc=2（HuC 固件）、intel-media-driver + legacy OpenCL、
#   vpl-gpu-rt、32/64 位图形加速与 fstrim.enable。
#
# 本文件仅补充官方 nixos-hardware 未包含的硬件/主机增量项：
# Intel Wireless-AC 8265 (8086:24fd) / Intel USB 蓝牙 (8087:0a2b) / thermald / 16 GiB zram / UEFI fwupd。
{ lib, ... }:
{
  # 固件（iwlwifi-8265-*.ucode、Intel 8087:0a2b 蓝牙固件、Coffee Lake HuC 固件与 Intel CPU 微码）
  hardware.enableRedistributableFirmware = lib.mkDefault true;

  # Intel Wireless-AC 8265 配套 USB 蓝牙（8087:0a2b）需要显式开启 BlueZ
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # 台式迷你主机常驻交流供电，Plasma 6 默认使用 power-profiles-daemon，此处仅配 thermald 控温（不开 TLP）
  services.thermald.enable = true;

  # 16 GiB 内存跑 KDE + WinBoat + WayDroid 时提供约 8 GiB zstd 压缩内存交换，避免依赖易在缺分区时卡住启动的磁盘 swap
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };

  # 硬件枚举存在 UEFI\RES_* 系统与设备固件更新胶囊，启用 fwupd 便于检查固件更新
  services.fwupd.enable = lib.mkDefault true;

  # 可选排障参考（均未默认强开，按实测按需启用）：
  # 1. 板载 Realtek ALC235（10ec:0235，Subsys 17aa:312e）若前面板耳机插孔或静音行为异常，
  #    可通过 boot.extraModprobeConfig 添加 `options snd-hda-intel model=...` 针对 17aa:312e 调 quirk。
  # 2. Maxio 联芸 NVMe（1e4b:1001，固件 SN02661）若出现休眠唤醒或空闲掉盘问题，
  #    可按实测验证加入 `boot.kernelParams = [ "nvme_core.default_ps_max_latency_us=0" ];`。
  # 3. 本机将同时启用 WinBoat（Docker + KVM），如发现 KVM 不可用请进 BIOS 确认 VT-x 与 VT-d 已开启。
}
