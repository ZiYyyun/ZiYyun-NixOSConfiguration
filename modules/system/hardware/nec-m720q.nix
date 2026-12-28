# NEC PC-MKL31CZG3 / M720q（312E，17aa:312e）增量适配。
# CPU/GPU/TRIM 由 coffee-lake/common-pc/common-pc-ssd 提供；此处补固件/蓝牙/温控/zram/fwupd。
{ lib, ... }:
{
  # 8265 Wi-Fi、8087:0a2b 蓝牙、HuC 与微码固件。
  hardware.enableRedistributableFirmware = lib.mkDefault true;

  # 8265 配套 USB 蓝牙需显式启用 BlueZ。
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # 与 Plasma 的 PPD 配合控温，不叠 TLP。
  services.thermald.enable = true;

  # 16 GiB 内存用约 8 GiB 逻辑 zram，避免依赖磁盘 swap 分区。
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };

  # UEFI\RES_* 支持固件更新胶囊。
  services.fwupd.enable = lib.mkDefault true;

  # 仅故障复现后实验：ALC235（10ec:0235/17aa:312e）耳机 quirk；
  # Maxio NVMe（1e4b:1001/SN02661）掉盘可测 default_ps_max_latency_us=0，代价是功耗。
  # KVM 不可用先核对 BIOS VT-x/VT-d，不默认增加这些兼容参数。
}
