# development.nix：全局 IDE 与 GUI 开发工具。
{ pkgs, unstable, ... }:
let
  deepseekHarness = pkgs.callPackage ../../packages/custom/source/deepseek-harness { };
  # Electron 的 Linux app ID 为 ai.opencode.desktop；跟随上游 nixpkgs 的
  # desktop ID 修复。稳定分支合入同样修复后可移除此兼容层。
  opencodeDesktop = pkgs.symlinkJoin {
    name = "opencode-desktop-with-desktop-id-${pkgs.opencode-desktop.version}";
    paths = [ pkgs.opencode-desktop ];
    postBuild = ''
      desktop="$out/share/applications"
      rm "$desktop/opencode-desktop.desktop"
      cp ${pkgs.opencode-desktop}/share/applications/opencode-desktop.desktop "$desktop/ai.opencode.desktop.desktop"
      substituteInPlace "$desktop/ai.opencode.desktop.desktop" \
        --replace-fail 'StartupWMClass=OpenCode' 'StartupWMClass=ai.opencode.desktop'
      # 已固定到旧 desktop ID 的 Dock 保留入口；菜单只展示新入口。
      cp "$desktop/ai.opencode.desktop.desktop" "$desktop/opencode-desktop.desktop"
      echo 'NoDisplay=true' >> "$desktop/opencode-desktop.desktop"
    '';
    meta = pkgs.opencode-desktop.meta;
  };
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
    opencodeDesktop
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
