# fonts.nix：把 Windows 办公字体（宋体/黑体/雅黑等）放进用户字体目录。
# 系统级 fonts.packages 只写进 /etc/fonts 的 store 路径，Flatpak（WPS 等）沙箱
# 看不到；沙箱只挂载 ~/.local/share/fonts（映射为 /run/host/user-fonts），
# 且 home.file 的 /nix/store 软链在沙箱内不可达，所以这里复制实体文件。
{ pkgs, lib, ... }:
let
  officeFonts = pkgs.callPackage ../../../packages/custom/source/windows-office-fonts { };
in
{
  home.activation.windowsOfficeFonts = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    fontDir="$HOME/.local/share/fonts/windows-office"
    run mkdir -p "$fontDir"
    run find ${officeFonts}/share/fonts -type f \
      \( -iname '*.ttf' -o -iname '*.ttc' -o -iname '*.otf' \) \
      -exec install -m644 {} "$fontDir"/ \;
    run ${pkgs.fontconfig}/bin/fc-cache -f "$fontDir"
  '';
}
