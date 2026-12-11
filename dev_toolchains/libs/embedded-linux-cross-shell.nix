# embedded-linux-cross-shell.nix：Linux SoC 交叉编译 devShell 的通用 helper。
{
  pkgs,
  name,
  crossPkgs,
  arch,
  packages ? [ ],
  tools ? [ ],
  libraries ? [ ],
  versionCommands ? [ ],
  message ? "",
}:

let
  shellBanner = import ./shell-banner.nix { inherit pkgs; };
in
pkgs.mkShell {
  inherit name;

  packages = packages ++ [
    crossPkgs.stdenv.cc
    pkgs.gdb
  ];

  shellHook = ''
    export ARCH=${arch}
    export CROSS_COMPILE=${crossPkgs.stdenv.cc.targetPrefix}

    ${shellBanner.renderBanner {
      inherit name tools libraries versionCommands message;
      info = [
        " Target         : ${crossPkgs.stdenv.targetPlatform.config}"
        " ARCH           : $ARCH"
        " CROSS_COMPILE  : $CROSS_COMPILE"
      ];
    }}
  '';
}
