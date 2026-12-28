# 主机部署

主机名、入口和桌面见 [README](../README.md#主机)。先核对磁盘，再 build/test/switch；命令见 [构建与切换](../README.md#构建与切换)。新文件需针对性暂存或用 `path:` 求值。

硬件 profile：X270 用 lenovo-thinkpad-x270，X230i 用 lenovo-thinkpad-x230（无独立 X230i profile），P14s 用 lenovo-thinkpad-p14s-intel-gen5。小米组合 Intel/laptop/SSD 通用 profile 与 xiaomi-book-air13.nix；M720q 组合 coffee-lake/common-pc/common-pc-ssd 与 nec-m720q.nix。小米 GNOME + Niri，其他图形主机 workstation.nix 提供 KDE + Niri，Noctalia 集成见 [会话说明](Niri-Noctalia-Session.md)。

## M720q 全新 UEFI 安装

默认单独安装 NixOS，以 mkDefault 挂载标签 `boot`（小写 FAT32，建议 ≥512 MiB）与 `nixos`（ext4），无磁盘 swap，使用 zram。以下命令仅适用于已确认可擦除的整盘 `/dev/nvme0n1`，会删除数据；保留原分区时只改硬件配置中的实际 UUID。

```bash
parted /dev/nvme0n1 -- mklabel gpt
parted /dev/nvme0n1 -- mkpart ESP fat32 1MiB 512MiB
parted /dev/nvme0n1 -- set 1 esp on
parted /dev/nvme0n1 -- mkpart primary ext4 512MiB 100%
mkfs.fat -F 32 -n boot /dev/nvme0n1p1
mkfs.ext4 -L nixos /dev/nvme0n1p2
mount /dev/disk/by-label/nixos /mnt
mkdir -p /mnt/boot
mount -o umask=077 /dev/disk/by-label/boot /mnt/boot
nixos-install --flake .#nec-m720q
```

BIOS 选择 UEFI；未签名模块需关闭 Secure Boot，虚拟化需 VT-x/VT-d。图形安装器/自定义分区后用 lsblk -f 核对 `hosts/Dektop/NEC-M720q/hardware-configuration.nix`。

X230i 的 NTFS `系统` 盘不属于 NixOS；root/swap 按 UUID，Legacy GRUB 装 `/dev/sdb`，不要套用 M720q 布局。
