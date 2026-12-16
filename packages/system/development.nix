# development.nix：全局 IDE 与 GUI 开发工具。
{ pkgs, unstable, ... }:
let
  deepseekHarness = pkgs.callPackage ../../packages/custom/source/deepseek-harness { };
in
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
    # DeepSeek Harness：命令 dsh（`dsh web` 起 Web UI，默认 127.0.0.1:3080）。
    deepseekHarness
    claude-code-router
    antigravity
    opencode-desktop
    codex
    # OpenAI 官方 ChatGPT 桌面端（Linux 预览版）；26.05 的 pkgs.chatgpt 只有 darwin，
    # 取 unstable 里的 linux 版本。
    unstable.chatgpt

    podman
    docker
    docker-compose
    podman-desktop
  ];
}
