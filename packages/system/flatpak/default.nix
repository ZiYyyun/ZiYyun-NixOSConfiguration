# flatpak/default.nix：Flatpak 应用清单入口，按用途分类聚合（daily/dev/office）。
# 仅声明 services.flatpak.packages；flatpak 服务的启用与仓库配置在 modules/system/services/flatpak.nix。
{ ... }:
{
  imports = [
    ./daily.nix
    ./dev.nix
    ./office.nix
  ];
}