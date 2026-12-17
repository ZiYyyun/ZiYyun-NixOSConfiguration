# 在原生 nixos-rebuild 求值前更新本地包配方；可独立复用的模块。
{ config, lib, pkgs, ... }:
let
  cfg = config.programs.custom-update-rebuild;
  settings = pkgs.writeText "custom-update-rebuild.json" (builtins.toJSON {
    inherit (cfg) repository user command;
    rebuild = "${config.system.build.nixos-rebuild}/bin/nixos-rebuild";
  });
  wrapper = pkgs.writeShellApplication {
    name = "nixos-rebuild";
    runtimeInputs = [ pkgs.python3 ] ++ cfg.runtimeInputs;
    text = ''
      exec python3 ${../../../shells/rebuild-with-updates.py} ${settings} "$@"
    '';
  };
in {
  options.programs.custom-update-rebuild = {
    enable = lib.mkEnableOption "custom recipe updates before local flake switch";
    repository = lib.mkOption { type = lib.types.str; description = "Absolute local flake directory."; };
    user = lib.mkOption { type = lib.types.str; description = "Unprivileged owner running the update command."; };
    command = lib.mkOption { type = lib.types.listOf lib.types.str; description = "Update argv; nonzero exit aborts switch."; };
    runtimeInputs = lib.mkOption { type = lib.types.listOf lib.types.package; default = [ ]; };
    package = lib.mkOption { type = lib.types.package; readOnly = true; default = wrapper; };
  };
  config = lib.mkIf cfg.enable {
    assertions = [
      { assertion = lib.hasPrefix "/" cfg.repository; message = "custom-update-rebuild.repository must be absolute"; }
      { assertion = cfg.command != [ ]; message = "custom-update-rebuild.command must not be empty"; }
    ];
    # Keep system.build.nixos-rebuild native for its re-exec logic; only replace PATH entry.
    system.tools.nixos-rebuild.enable = false;
    environment.systemPackages = [ wrapper ];
  };
}
