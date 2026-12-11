# 台式机（KDE 工作站），UEFI 启动。
{ inputs, ... }:
{
  imports = [
    inputs.nix-flatpak.nixosModules.nix-flatpak
    inputs.nixos-hardware.nixosModules.common-pc
    inputs.nixos-hardware.nixosModules.common-pc-ssd

    ../../common/hardware-configuration.nix
    ../../common/boot/uefi.nix
    ./hardware-configuration.nix
    ../../../modules/system/desktop/workstation.nix
    ../../../modules/system/services/flatpak.nix
  ];
}
