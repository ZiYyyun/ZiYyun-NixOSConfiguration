# ThinkPad X230i，legacy BIOS 启动。
{ inputs, ... }:
{
  imports = [
    inputs.nix-flatpak.nixosModules.nix-flatpak
    # 无 X230i 专用 profile，用同代的 X230。
    inputs.nixos-hardware.nixosModules.lenovo-thinkpad-x230

    ../../common/hardware-configuration.nix
    ../../common/boot/legacy.nix
    ./hardware-configuration.nix
    ../../../modules/system/desktop/workstation.nix
    ../../../modules/system/hardware/thinkpad.nix
    ../../../modules/system/hardware/thinkpad-legacy.nix
    ../../../modules/system/services/flatpak.nix
  ];
}
