# shell-banner.nix：devShell 启动横幅的统一渲染，被三个 shell helper 共用。
{ pkgs }:
let
  lib = pkgs.lib;

  renderEnv = env: builtins.concatStringsSep "\n" (
    builtins.attrValues (
      builtins.mapAttrs (key: value: "export ${key}=${lib.escapeShellArg value}") env
    )
  );

  renderList = title: values:
    lib.optionalString (values != [ ]) ''
      echo "${title}:"
      ${builtins.concatStringsSep "\n" (map (value: "echo \"  - ${value}\"") values)}
    '';

  renderVersions = versionCommands:
    lib.optionalString (versionCommands != [ ]) ''
      echo "Versions:"
      ${builtins.concatStringsSep "\n" (map (cmd: ''
        if command -v ${cmd.bin} >/dev/null 2>&1; then
          # 有的工具版本打到 stderr（如 openocd），合并后取首行以免只打印半行。
          _ver="$(${cmd.command} 2>&1 | ${pkgs.coreutils}/bin/head -n 1)"
          printf "  - ${cmd.name}: %s\n" "$_ver"
        fi
      '') versionCommands)}
    '';

  renderBanner =
    { name
    , info ? [ ]
    , tools ? [ ]
    , libraries ? [ ]
    , versionCommands ? [ ]
    , message ? ""
    }:
    ''
      echo ""
      echo "========================================="
      echo " ${name}"
      echo "========================================="
      ${builtins.concatStringsSep "\n" (map (line: "echo \"${line}\"") info)}
      ${renderList "Tools" tools}
      ${renderList "Libraries" libraries}
      ${renderVersions versionCommands}
      ${lib.optionalString (message != "") ''echo "${message}"''}
      echo "========================================="
      echo ""
    '';
in
{
  inherit renderEnv renderList renderVersions renderBanner;
}
