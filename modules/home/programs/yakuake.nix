# yakuake.nix：Yakuake 下拉终端。kglobalshortcutsrc 全局共享，只维护 [yakuake] 段。
{ config, lib, pkgs, ... }:

let
  yakuakeSkins = pkgs.callPackage ../../../packages/custom/source/yakuake-skins { };
in
{
  home.file = {
    ".local/share/yakuake/skins".source = "${yakuakeSkins}/share/yakuake/skins";
  };

  # 开机自启：KDE 登录时读 ~/.config/autostart/
  xdg.configFile."autostart/yakuake.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Yakuake
    Comment=下拉式终端
    Exec=yakuake
    Terminal=false
    X-GNOME-Autostart-enabled=true
  '';

  home.activation.yakuakeF12Shortcut = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    f="$HOME/.config/kglobalshortcutsrc"
    touch "$f"
    # 幂等：先删旧键再写
    sed -i "/^toggle-window-state=/d" "$f"
    if grep -q "^\[yakuake\]" "$f"; then
      sed -i "/^\[yakuake\]/a toggle-window-state=F12,F12,展开/折叠 Yakuake 窗口" "$f"
    else
      printf "\n[yakuake]\n_k_friendly_name=Yakuake 下拉式终端\ntoggle-window-state=F12,F12,展开/折叠 Yakuake 窗口\n" >> "$f"
    fi
  '';
}
