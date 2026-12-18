# NEC PC-MKL31CZG3（M720q）存储与引导内核模块配置（UEFI + GPT）。
# 本机当前 256GB NVMe 原盘仅余 ~10.35 GiB 且 ESP 仅 100 MiB，以下按“整盘/新盘单独安装 NixOS”的标准标签挂载设计：
#
# 全新分区与格式化示例（建议 ESP >= 512 MiB，注意 FAT32 卷标区分大小写，/dev/disk/by-label/boot 需小写 boot）：
#   parted /dev/nvme0n1 -- mklabel gpt
#   parted /dev/nvme0n1 -- mkpart ESP fat32 1MiB 512MiB
#   parted /dev/nvme0n1 -- set 1 esp on
#   parted /dev/nvme0n1 -- mkpart primary ext4 512MiB 100%
#   mkfs.fat -F 32 -n boot /dev/nvme0n1p1
#   mkfs.ext4 -L nixos /dev/nvme0n1p2
#
# 若使用图形安装器（Calamares）或自定义分区方案导致卷标/UUID 不同：
#   运行 `lsblk -f` 或查看安装生成的 `/etc/nixos/hardware-configuration.nix`，
#   直接将下方 `device` 替换为实际 `/dev/disk/by-uuid/<UUID>`（all mkDefault，亦可按需覆盖）。
{ lib, ... }:
{
  # 补齐 common/hardware-configuration.nix 未列出的 NVMe 与 HID 键鼠驱动，确保 initrd 能挂载根分区并输入密码
  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "ahci"
    "nvme"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];

  # WinBoat / KVM 硬件虚拟化内核模块
  boot.kernelModules = [ "kvm-intel" ];

  fileSystems."/" = {
    device = lib.mkDefault "/dev/disk/by-label/nixos";
    fsType = lib.mkDefault "ext4";
  };

  fileSystems."/boot" = {
    device = lib.mkDefault "/dev/disk/by-label/boot";
    fsType = lib.mkDefault "vfat";
    options = lib.mkDefault [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  # 故意不声明磁盘 swap 分区（沿用 hosts/common/hardware-configuration.nix 的 swapDevices = [ ]），
  # 避免实际无 swap 分区时开机等待 90s 超时；压缩内存交换已由 modules/system/hardware/nec-m720q.nix 的 zramSwap 提供。
}
