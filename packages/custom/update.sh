#!/usr/bin/env bash
# Standalone entry; the NixOS wrapper supplies these tools from pinned nixpkgs.
set -euo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
if ! command -v python3 >/dev/null || ! command -v nix-update >/dev/null || ! command -v dpkg-deb >/dev/null; then
  exec nix shell --inputs-from "$repo" nixpkgs#python3 nixpkgs#nix-update nixpkgs#dpkg nixpkgs#curl nixpkgs#git -c bash "$repo/packages/custom/update.sh" "$@"
fi
exec python3 "$repo/packages/custom/update.py" "$@"
