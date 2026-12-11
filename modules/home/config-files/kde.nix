# kde.nix：KDE dotfiles 用 activation 强制覆盖。KDE 保存时会原子替换配置，
# 把 home.file 的链接换成普通文件，下次 rebuild 报 would be clobbered。
{ config, lib, pkgs, ... }:

let
  # 必须与真实仓库路径一致，否则 activation 会拷错文件
  dotfilesRoot = "/home/ziyun/Documents/GitHub/ZiYyun-NixOSConfiguration/dotfiles";
  configRoot = "${dotfilesRoot}/kde/config";
  wallpapersRoot = "${dotfilesRoot}/kde/wallpapers";

  link = config.lib.file.mkOutOfStoreSymlink;

  # 每次 switch 强制覆盖的 KDE 配置文件（仓库 → ~/.config）
  managedFiles = [
    "plasma-org.kde.plasma.desktop-appletsrc"
    "plasma-localerc"
    "kdeglobals"
    "kwinrc"
    "plasmashellrc"
  ];

  copyOne = f: "${pkgs.coreutils}/bin/cp -f \"${configRoot}/${f}\" \"$HOME/.config/${f}\"";
  copyCmds = lib.concatStringsSep "\n" (map copyOne managedFiles);

  # 用 kwriteconfig6 只写 [KTextEditor Editor] 段，不动会话/最近文件等动态配置
  kwriteconfig6 = "${pkgs.kdePackages.kconfig}/bin/kwriteconfig6";
  kdevelopEditorCmds = with pkgs.kdePackages; [
    "${kwriteconfig6} --file kdeveloprc --group 'KTextEditor Editor' --key 'Text Font' 'Mononoki,12,-1,5,50,0,0,0,0,0,Regular'"
    "${kwriteconfig6} --file kdeveloprc --group 'KTextEditor Editor' --key 'Color Theme' 'Breeze Dark'"
  ];
in
{
  home.pointerCursor = {
    package = pkgs.oreo-cursors-plus;
    name = "oreo_purple_cursors";
    size = 32;
    gtk.enable = true;
    x11.enable = true;
  };

  # GTK 字体；Qt/KDE 走 dotfiles 里的 kdeglobals
  gtk.font.name = "Nunito 11";

  # 壁纸目录 KDE 不会写，普通链接即可
  xdg.dataFile = lib.mkMerge [
    {
      "wallpapers".source = link wallpapersRoot;
    }
  ];

  home.activation.kdeConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    ${copyCmds}
    ${lib.concatStringsSep "\n" kdevelopEditorCmds}
  '';
}
