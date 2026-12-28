let
  flake = builtins.getFlake (toString ../.);
  pkgs = flake.nixosConfigurations.xiaomi-book-air13.pkgs;
in
pkgs.mkShell {
  packages = with pkgs; [ bash coreutils dbus glib niri python3 ];
  # winit loads these dynamically only for the test's nested X11 backend.
  LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath (with pkgs; [ libxcursor libx11 libxi libxrandr ]);
}
