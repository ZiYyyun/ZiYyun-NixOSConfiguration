# noctalia.nix：启用 Noctalia（上游 flake 有 bug，默认未 import）。
{ ... }:
{
  programs.noctalia = {
    enable = true;
    recommendedServices.enable = true;
    systemd.enable = false;
  };
}
