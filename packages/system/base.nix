# base.nix：所有主机都保留的核心系统包。
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    vim
    wget
    git
    curl
    usbutils   # lsusb
    pciutils   # lspci
    unzip      # waydroid-init.sh 解压镜像等
    peazip
  ];
}
