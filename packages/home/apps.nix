# apps.nix：Home Manager 用户级包列表。
{ pkgs, customPackages, ... }:
{
  home.packages = with pkgs; [
    winboat
    clash-verge-rev
    mihomo
    koodo-reader
    microsoft-edge
    eudic
    libreoffice
    wine
    winetricks
    #openclaw

    #cc-switch
    #wechat
    notepad-next
    vlc
    baidupcs-go
    mqttx
    postman
    gerbv

    #snipaste

    ticktick
    # 自打包桌面应用（出现在 KDE 应用菜单）。
    customPackages.trae-code
    customPackages.feiq
    customPackages.redspider-student
    customPackages.qoder-cn
    customPackages.qoder-wake
    customPackages.codebuddy
    customPackages.qwen
    customPackages.flex-movie
    customPackages.cc-switch
    customPackages.webapps.doubao
    customPackages.webapps.qwen-chat
    customPackages.webapps.deepseek
    customPackages.webapps.douyin
    customPackages.webapps.kuaishou
    customPackages.webapps.bilibili
    customPackages.qoder-cli-cn
    customPackages.luatools
  ];

  # nixpkgs 的 flclash.desktop 没有 StartupWMClass，KWin 对不上窗口（上游 g_set_prgname
  # 用 APPLICATION_ID=com.follow.clash）→ dock 丢图标、名字显示成窗口 class。
  # 用户级同名 desktop 覆盖系统那份（~/.local/share 优先级更高）。
  xdg.dataFile."applications/flclash.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=FlClash
    GenericName=FlClash
    Comment=Clash Meta 代理客户端
    Exec=FlClash %U
    Icon=flclash
    Terminal=false
    Categories=Network;
    Keywords=FlClash;Clash;ClashMeta;Proxy;
    StartupNotify=true
    StartupWMClass=com.follow.clash
  '';
}
