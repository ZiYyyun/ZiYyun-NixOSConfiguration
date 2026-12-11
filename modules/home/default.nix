# home/default.nix：ziyun 的 Home Manager 根模块。
{ ... }:
{
  imports = [
    ./accounts
    ./programs
    ./config-files
  ];

  home.stateVersion = "26.05";
}
