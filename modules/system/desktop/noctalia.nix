# 随 Niri 会话启停的桌面 shell。
{ inputs, pkgs, ... }:
{
  programs.noctalia = {
    enable = true;
    # tarball 无 Git rev；直接调用锁定配方并传标识。
    package = pkgs.callPackage (inputs.noctalia + "/nix/package.nix") {
      rev = "source-${builtins.substring 0 12 (builtins.hashString "sha256" inputs.noctalia.narHash)}";
      # 与锁定 nixpkgs 的 noctalia 配方保持一致：5.10 会在启动时崩溃。
      libqalculate = pkgs.libqalculate.overrideAttrs {
        version = "5.12.0";
        src = pkgs.fetchFromGitHub {
          owner = "qalculate";
          repo = "libqalculate";
          tag = "v5.12.0";
          hash = "sha256-f9FzFcu2LtBM6B6apYo7uobeR5uZVb02FxX7Kng/rRI=";
        };
      };
    };
    recommendedServices.enable = true;
    systemd.enable = true;
    # Niri 仅提供 Type=notify 的 niri.service，无 niri-session.target。
    systemd.target = "niri.service";
  };
}
