# daily.nix：日常/社交/娱乐类 Flatpak 应用。
{ ... }:

{
  services.flatpak.packages = [
    "com.qq.QQ"
    "com.tencent.WeChat"
    "org.telegram.desktop"
    "com.discordapp.Discord"
    "com.spotify.Client"
    "io.github.qier222.YesPlayMusic"
    "com.obsproject.Studio"
    "org.gnome.SoundRecorder"
    "org.torproject.torbrowser-launcher"
    "com.baidu.NetDisk"
    "org.freedownloadmanager.Manager"
    "org.desktop_plus.desktop-plus"
  ];
}
