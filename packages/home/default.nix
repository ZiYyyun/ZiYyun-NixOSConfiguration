# home/default.nix：Home Manager 包组的入口。
{ ... }:
{
  imports = [
    ./apps.nix
  ];
}
