# flatpak.nix：用 USTC 镜像启用 flathub；应用清单在 packages/system/flatpak/。
{ ... }:

{
  services.flatpak = {
    enable = true;

    # nix-flatpak 只跑 remote-add --if-not-exists，不做 remote-modify，URL 首次创建后固定。
    # 若系统上已用别的 URL 建过 flathub，需手动一次:
    #   sudo flatpak remote-modify flathub --url=https://mirrors.ustc.edu.cn/flathub
    remotes = [
      {
        name = "flathub";
        location = "https://mirrors.ustc.edu.cn/flathub";
      }
    ];

    # 不在每次 system 激活时更新已有应用
    update.onActivation = false;
  };
}