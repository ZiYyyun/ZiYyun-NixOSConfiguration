# 台式机（Niri + Noctalia），legacy BIOS 启动。
{ inputs, ... }:
{
  imports = [
    inputs.nix-flatpak.nixosModules.nix-flatpak

    ../../common/hardware-configuration.nix
    ../../common/boot/legacy.nix
    ./hardware-configuration.nix
    ../../../modules/system/desktop/workstation.nix
    ../../../modules/system/services/flatpak.nix
  ];
}
