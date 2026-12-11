# winboat.nix：WinBoat 的 Docker/KVM 前置，并修掉启动环境问题。
# 用 Docker 而非 Podman：winboat 前置检查围绕 Docker，Podman 还需 policy.json。
{ pkgs, ... }:
{
  # 从 trae/vscode 派生的终端启动会继承泄漏的 ELECTRON_RUN_AS_NODE，导致启动即崩。
  nixpkgs.overlays = [
    (final: prev: {
      winboat = prev.winboat.overrideAttrs (old: {
        postFixup = (old.postFixup or "") + ''
          sed -i '2i unset ELECTRON_RUN_AS_NODE ELECTRON_DISABLE_SANDBOX ELECTRON_FORCE_IS_PACKAGED VSCODE_RUN_IN_ELECTRON ICUBE_IS_ELECTRON ICUBE_ELECTRON_PATH DISABLE_GPU_SANDBOX' \
            "$out/bin/winboat"
        '';
      });
    })
  ];

  boot.kernelModules = [
    "kvm-intel"
    "tun"
  ];

  # docker 自带 compose v2；enableOnBoot 显式写出以对应 winboat 的检查项
  virtualisation.docker = {
    enable = true;
    enableOnBoot = true;
    autoPrune = {
      enable = true;
      dates = "weekly";
    };
  };

  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;

  # 不加 docker 组普通用户连不上 daemon，加组后需重新登录才生效
  users.users."ziyun".extraGroups = [
    "docker"
    "kvm"
    "libvirtd"
  ];

  environment.systemPackages = with pkgs; [
    virt-manager
  ];
}
