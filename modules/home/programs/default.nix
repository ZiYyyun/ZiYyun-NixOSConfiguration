# programs/default.nix：用户程序设置入口。
{ ... }:
{
  imports = [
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
