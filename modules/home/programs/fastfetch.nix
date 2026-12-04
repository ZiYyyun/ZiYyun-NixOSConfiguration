/**
 * File: fastfetch.nix
 * Author: ziyun
 * Date: 2026-10-09
 * Description: fastfetch 终端系统信息横幅（neofetch 的现代替代）。
 *
 * 每次打开交互终端显示一次系统信息（Catppuccin 配色 + NixOS logo）。
 * 嫌每次显示烦就删掉 programs.bash.initExtra 里的 fastfetch 行，
 * 或改成 alias fastfetch='fastfetch' 手动调用。
 */
{ pkgs, ... }:
{
  home.packages = [ pkgs.fastfetch ];

  xdg.configFile."fastfetch/config.jsonc".text = ''
    {
      "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
      "logo": {
        "type": "nixos",
        "color": { "1": "blue", "2": "cyan" }
      },
      "display": {
        "separator": "  ",
        "color": { "keys": "cyan", "title": "blue" }
      },
      "modules": [
        "title",
        "separator",
        "os",
        "kernel",
        "uptime",
        "packages",
        "shell",
        "display",
        "wm",
        "terminal",
        "cpu",
        "gpu",
        "memory",
        "disk",
        "localip",
        "break"
      ]
    }
  '';

  # 每次打开交互终端显示一次系统信息。
  programs.bash.initExtra = ''
    fastfetch
  '';
}
