# Flatpak 无法跟随指向 /nix/store 的字体软链，复制字体实体。
{ pkgs, lib, ... }:
let fonts = pkgs.callPackage ../../../packages/custom/source/wps-symbol-fonts { };
in {
  home.activation.wpsSymbolFonts = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    dir="$HOME/.local/share/fonts/wps-symbols"
    run mkdir -p "$dir"
    run cp -f ${fonts}/share/fonts/truetype/* "$dir/"
    run chmod 644 "$dir/"*
    run ${pkgs.fontconfig}/bin/fc-cache -f "$dir"
  '';
}
