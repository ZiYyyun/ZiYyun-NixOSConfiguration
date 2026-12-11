# compiler-shell.nix：编程类 devShell 的通用 helper，横幅渲染见 shell-banner.nix。
# env 会覆盖 stdenv 变量，勿设 CPATH 等头文件路径（会破坏 glibc 的 -idirafter 顺序）。
{
  pkgs,
  name,
  packages,
  env ? { },
  tools ? [ ],
  libraries ? [ ],
  versionCommands ? [ ],
  message ? "",
}:

let
  shellBanner = import ./shell-banner.nix { inherit pkgs; };
in
pkgs.mkShell {
  inherit name packages;

  shellHook = ''
    ${shellBanner.renderEnv env}
    ${shellBanner.renderBanner { inherit name tools libraries versionCommands message; }}
  '';
}
