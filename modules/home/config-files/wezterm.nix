# wezterm.nix：dotfiles/wezterm/wezterm.lua 直链到 ~/.config（不进 store，改完即生效）。
{ config, ... }:
let
  repoFile = "/home/ziyun/Documents/GitHub/ZiYyun-NixOSConfiguration/dotfiles/wezterm/wezterm.lua";
in
{
  xdg.configFile."wezterm/wezterm.lua".source = config.lib.file.mkOutOfStoreSymlink repoFile;
}
