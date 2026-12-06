/**
 * File: default.nix
 * Author: ziyun
 * Date: 2026-08-07
 * Description: Home Manager entrypoint for repository-managed config file links.
 */
{ ... }:
{
  imports = [
    ./ghostty.nix
    ./kde.nix
    ./libreoffice.nix
    ./niri.nix
    # Temporarily disabled while upstream noctalia flake has dirtyShortRev bug.
    # ./noctalia.nix
    ./user-dirs.nix
  ];
}
