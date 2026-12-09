# custom/default.nix：独立打包的用户应用注册表。
{ pkgs }:

(import ./winapps {
  inherit (pkgs) callPackage;
})
// {
  trae-code = pkgs.callPackage ./dist/trae-code { };
  codebuddy = pkgs.callPackage ./dist/codebuddy { };
  qwen = pkgs.callPackage ./dist/qwen { };
  flex-movie = pkgs.callPackage ./dist/flex-movie { };
  cc-switch = pkgs.callPackage ./dist/cc-switch { };
  cisco-packet-tracer = pkgs.callPackage ./dist/cisco-packet-tracer { };

  webapps = pkgs.callPackage ./dist/webapps { };
  dsh = pkgs.callPackage ./source/deepseek-harness { };
  yakuake-skins = pkgs.callPackage ./source/yakuake-skins { };
  qoder-cn = pkgs.callPackage ./dist/qoder { };
  qoder-wake = pkgs.callPackage ./binary/qoder-wake { };
  qoder-cli-cn = pkgs.callPackage ./binary/qoder-cli { };
}
