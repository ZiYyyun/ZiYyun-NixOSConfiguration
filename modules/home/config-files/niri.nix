# niri.nix：dotfiles/niri/config.kdl 直链到 ~/.config（不进 store，改完即生效）。
{ config, lib, ... }:
let
  repoFile = "/home/ziyun/Documents/GitHub/ZiYyun-NixOSConfiguration/dotfiles/niri/config.kdl";
in
{
  xdg.configFile."niri/config.kdl".source = config.lib.file.mkOutOfStoreSymlink repoFile;
}
