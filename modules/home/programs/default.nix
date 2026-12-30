# 用户程序设置入口。
{ osConfig, lib, ... }:
{
  disabledModules = lib.optionals osConfig.services.desktopManager.gnome.enable [ ./yakuake.nix ];
  imports = [
    ../../../packages/home/gemini-cli.nix
    ./gnome-terminal-style.nix
    ./private-agent-data.nix
    ./wps-fonts.nix
    ./antigravity-backend.nix
    ./direnv.nix
    ./edge.nix
    ./fastfetch.nix
    ./nixvim.nix
    ./qoder-cli.nix
    ./starship.nix
    ./terminal.nix
    ./thunderbird.nix
    ./vscode-server.nix
    ./yakuake.nix
  ];
}
