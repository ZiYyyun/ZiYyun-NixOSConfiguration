/**
 * File: default.nix
 * Author: ziyun
 * Date: 2026-08-07
 * Description: Home program settings entrypoint.
 */
{ ... }:
{
  imports = [
    ./direnv.nix
    ./edge.nix
    ./fastfetch.nix
    ./nixvim.nix
    ./qoder-cli.nix
    ./starship.nix
    ./terminal.nix
    ./thunderbird.nix
    ./vscode-server.nix
    ./yakuake.nix
  ];
}
