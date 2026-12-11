# terminal.nix：统一 Catppuccin Mocha 主题（btop + Yakuake）。
# btop 会原子重写 btoprc，故用 activation 写；主题文件只读，用 home.file 链接。
{ config, lib, pkgs, ... }:

let
  # 配色取自 catppuccin/btop 官方
  btopTheme = ''
    # Catppuccin Mocha theme for btop (manual port)
    theme[main_bg]=""
    theme[main_fg]="#cdd6f4"
    theme[title]="#cba6f7"
    theme[hi_fg]="#f9e2af"
    theme[selected_bg]="#cba6f7"
    theme[selected_fg]="#11111b"
    theme[inactive_fg]="#6c7086"
    theme[proc_misc]="#89b4fa"
    theme[cpu_box]="#89b4fa"
    theme[mem_box]="#a6e3a1"
    theme[net_box]="#f9e2af"
    theme[proc_box]="#f38ba8"
    theme[div_line]="#45475a"
    theme[hw_temp]="#fab387"
    theme[temp_mid]="#f9e2af"
    theme[temp_high]="#f38ba8"
    theme[temp_low]="#a6e3a1"
    theme[fan]="#89dceb"
    theme[cpu_start]="#89b4fa"
    theme[cpu_mid]="#74c7ec"
    theme[cpu_end]="#cba6f7"
    theme[free]="#a6e3a1"
    theme[cached]="#89dceb"
    theme[available]="#94e2d5"
    theme[used]="#f38ba8"
    theme[download]="#89b4fa"
    theme[upload]="#a6e3a1"
    theme[process_start]="#89b4fa"
    theme[process_mid]="#74c7ec"
    theme[process_end]="#cba6f7"
  '';

  kwriteconfig6 = "${pkgs.kdePackages.kconfig}/bin/kwriteconfig6";
in
{
  # 主题文件只读，链接即可
  home.file.".config/btop/themes/catppuccin_mocha.theme".text = btopTheme;

  home.activation.terminalTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    # 幂等启用主题
    mkdir -p "$HOME/.config/btop"
    btoprc="$HOME/.config/btop/btoprc"
    touch "$btoprc"
    sed -i "/^theme =/d" "$btoprc"
    printf 'theme = "Catppuccin Mocha"\n' >> "$btoprc"

    # Yakuake 默认皮肤
    ${kwriteconfig6} --file yakuakerc --group General --key Skin "Catppuccin-mocha"
  '';
}
