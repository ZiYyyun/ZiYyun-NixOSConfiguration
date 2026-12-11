# development.nix：全局 IDE 与 GUI 开发工具。
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    neovim
    vscode
    eclipses.eclipse-embedcpp
    kicad
    codeblocks
    # 重型 IDE 从厂商 CDN 拉取，首次 rebuild 较久。
    # nixpkgs 26.05 起包名改为 jetbrains.idea（idea-ultimate 已废弃并抛错）。
    jetbrains.idea
    android-studio
    # KDevelop 的 Clangd 补全/静态分析插件依赖它。
    clang-tools
    # 大体积厂商 IDE 走外部 CDN，会让常规 rebuild 卡很久，默认不装。
    # jetbrains.clion
    # claude-code
    # dotnet-runtime_7
    # dotnet-runtime_6

    podman
    docker
    docker-compose
    podman-desktop
  ];
}
