# fastfetch.nix：手动执行 fastfetch 时的系统信息横幅（Catppuccin 配色），不自动运行。
{ pkgs, ... }:
{
  home.packages = [ pkgs.fastfetch ];

  xdg.configFile."fastfetch/config.jsonc".text = ''
    {
      "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
      "logo": {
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
}
