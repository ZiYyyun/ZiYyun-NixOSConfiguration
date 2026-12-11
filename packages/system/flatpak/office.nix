# office.nix：办公/文档/笔记类 Flatpak 应用。
{ ... }:

{
  services.flatpak.packages = [
    "org.onlyoffice.desktopeditors"
    "com.wps.Office"
    # Thunderbird 已迁到 home-manager 原生包（modules/home/programs/thunderbird.nix）。
    "md.obsidian.Obsidian"
    "com.dingtalk.DingTalk"
    "com.tencent.wemeet"
  ];
}
