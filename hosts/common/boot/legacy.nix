# Legacy BIOS 启动：用 GRUB 装到 /dev/sda，关闭 systemd-boot。
{ lib, ... }:
{
  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.loader.efi.canTouchEfiVariables = lib.mkForce false;

  boot.loader.grub = {
    enable = true;
    useOSProber = true;
    device = lib.mkDefault "/dev/sda";
  };
}
