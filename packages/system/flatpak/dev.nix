# dev.nix：开发/专业类 Flatpak 应用。
{ ... }:

{
  services.flatpak.packages = [
    "com.st.STM32CubeMX"
    "cn.lceda.LCEDAPro"
    "cc.arduino.IDE2"
    "io.qt.QtCreator"
    "com.serial_studio.Serial-Studio"
    "org.wireshark.Wireshark"
    "com.cherry_ai.CherryStudio"
    "dev.zed.Zed"
    "com.github.tchx84.Flatseal"
    "org.dupot.easyflatpak"
    "io.github.prateekmedia.appimagepool"
    "com.zerobrane.studio"
    "com.jetbrains.IntelliJ-IDEA-Ultimate"
  ];
}
