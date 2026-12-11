# UEFI 启动：用 systemd-boot，关闭 GRUB。
{ lib, ... }:
{
  boot.loader.grub.enable = lib.mkForce false;

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
}
