# system/default.nix：所有系统级包组的入口。
{ ... }:
{
  imports = [
    ./base.nix
    ./apps.nix
    ./development.nix
    ./flatpak
  ];
}
