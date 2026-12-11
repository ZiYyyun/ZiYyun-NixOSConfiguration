# ThinkPad P14s Gen5 Intel（UEFI）。
{ inputs, ... }:
{
  imports = [
    inputs.nix-flatpak.nixosModules.nix-flatpak
    inputs.nixos-hardware.nixosModules.lenovo-thinkpad-p14s-intel-gen5

    ../../common/hardware-configuration.nix
    ../../common/boot/uefi.nix
    ./hardware-configuration.nix
    ../../../modules/system/desktop/workstation.nix
    ../../../modules/system/hardware/thinkpad.nix
    ./nvidia.nix
    ../../../modules/system/services/flatpak.nix
    ../../../modules/system/services/winboat.nix
    ../../../modules/system/services/fprintd.nix
    ../../../modules/system/services/waydroid.nix
  ];

  # waydroid 全声明式，镜像放 Nix store。
  services.waydroid.enable = true;
}
