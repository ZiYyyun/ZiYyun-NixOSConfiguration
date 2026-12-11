# ThinkPad X270，legacy BIOS 启动。
{ inputs, ... }:
{
  imports = [
    inputs.nix-flatpak.nixosModules.nix-flatpak
    inputs.nixos-hardware.nixosModules.lenovo-thinkpad-x270

    ../../common/hardware-configuration.nix
    ../../common/boot/legacy.nix
    ./hardware-configuration.nix
    ../../../modules/system/desktop/workstation.nix
    ../../../modules/system/hardware/thinkpad.nix
    ../../../modules/system/hardware/thinkpad-legacy.nix
    ../../../modules/system/services/flatpak.nix
  ];
}
