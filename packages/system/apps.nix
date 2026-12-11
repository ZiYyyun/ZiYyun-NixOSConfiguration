# apps.nix：全局安装的桌面/系统应用。
{ pkgs, ... }:
let
  # 打包细节见该目录（archive.org 镜像 + 固定 hash 替代 requireFile，并修图标尺寸与桌面项 Icon）。
  ciscoPacketTracer = pkgs.callPackage ../../packages/custom/dist/cisco-packet-tracer { };
  deepseekHarness = pkgs.callPackage ../../packages/custom/source/deepseek-harness { };
in
{
  environment.systemPackages = with pkgs; [
    gnome-software
    wezterm           # 仓库统一终端
    kdePackages.flatpak-kcm
    nix-search-tv
    nix-search
    nixos-option
    warehouse
    filezilla
    honeyfetch
    # lmstudio：从厂商 CDN 取的超大 AppImage，暂不纳入默认重建路径。
    # lmstudio
    saber
    flclash

    # DeepSeek Harness：命令 dsh（`dsh web` 起 Web UI，默认 127.0.0.1:3080）。
    deepseekHarness

    # Workbench 只有 8.0 分支的 GUI；8.4 LTS 提供服务端 + 客户端。
    mysql-workbench
    mysql84           # mysql、mysqldump、mysqladmin、mysqld；mysqlsh 另装 mysql-shell

    ciscoPacketTracer

    # EIDE 启动时执行 `dotnet --list-runtimes`，且只认 .NET 6，故装 dotnet-runtime_6；
    # GUI 只继承系统 profile 的 PATH，devshell 里的 dotnet 对 VS Code 不可见。
    dotnet-runtime_6
  ];
}
