# embedded-mcu-shell.nix：MCU 原生工具链 devShell 的通用 helper。
{
  pkgs,
  name,
  packages,
  env ? { },
  tools ? [ ],
  libraries ? [ ],
  versionCommands ? [ ],
  message ? "",
  extraShellHook ? "",
}:

let
  shellBanner = import ./shell-banner.nix { inherit pkgs; };
in
pkgs.mkShell {
  inherit name packages;

  shellHook = ''
    ${shellBanner.renderEnv env}
    ${shellBanner.renderBanner { inherit name tools libraries versionCommands message; }}
    ${extraShellHook}
  '';
}
