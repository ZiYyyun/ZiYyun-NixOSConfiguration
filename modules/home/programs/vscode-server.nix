# vscode-server.nix：VS Code Server 集成（enableFHS 让原生扩展能跑）。
{ pkgs, ... }:
{
  services.vscode-server = {
    enable = true;
    enableFHS = true;
    nodejsPackage = pkgs.nodejs;
  };
}
