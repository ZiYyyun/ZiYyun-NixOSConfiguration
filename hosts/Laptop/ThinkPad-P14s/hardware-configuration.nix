# ThinkPad P14s：根与 /boot 走 UUID，swap 单独分区。
{ lib, ... }:
{
  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "thunderbolt"
    "nvme"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];

  fileSystems."/" = {
    # 全部 mkDefault，安装期可用实际分区覆盖。
    device = lib.mkDefault "/dev/disk/by-uuid/103df489-46c9-4d5f-b7d7-580965585556";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = lib.mkDefault "/dev/disk/by-uuid/01F7-705E";
    fsType = "vfat";
    options = [ "fmask=0077" "dmask=0077" ];
  };

  swapDevices = lib.mkDefault [
    { device = "/dev/disk/by-uuid/d9afbe49-e8a3-440a-8854-cc5fd0608c15"; }
  ];
}
