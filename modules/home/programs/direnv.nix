# direnv.nix：direnv + nix-direnv，提供按项目的开发环境。
{ ... }:
{
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
}
