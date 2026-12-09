# luatools.nix：合宙 LuaTools（PyInstaller 单文件 exe）用 Wine 打包。
# exe 会在自身目录写 _temp/config/log 等文件夹，store 只读，故用 firstrun-install 复制进 WINEPREFIX。
{ pkgs, callPackage }:
let
  mkWineApp = callPackage ./wine-app.nix { };
  src = pkgs.fetchurl {
    name = "Luatools_v3.exe";
    url = "https://luatos.com/luatools/download/last";
    sha256 = "sha256-iquekiUinyJeMTnN1PCS+KbNLYtRyBgGKIjUn4MmOzI=";
  };
in
mkWineApp {
  pname = "luatools";
  version = "3.4.6"; # 首启可自更新
  inherit src;
  mode = "firstrun-install";
  # 64 位 PE32+ exe，必须 win64 前缀，否则报 "EXE 格式无效"；旧前缀需删除重建。
  wineArch = "win64";
  # PyInstaller onefile 的 PKG 归档追加在 exe 末尾，strip 会剥掉只剩引导头。
  dontStrip = true;
  # 单文件 exe：放进构建目录（默认 unpack 不识别 exe）。
  unpackPhase = "cp ${src} Luatools_v3.exe";
  # 复制到可写前缀（等价官方“放入 LuaTools 文件夹”）。
  installCmd = ''
    mkdir -p "$WINEPREFIX/drive_c/Luatools"
    cp "$APP_DIR/Luatools_v3.exe" "$WINEPREFIX/drive_c/Luatools/"
  '';
  exeSearchDir = "Luatools";
  # 图标从归档里的单文件 exe 提取（firstrun-install 无 installer 参数）。
  iconExe = "Luatools_v3.exe";
  desktopName = "LuaTools";
  description = "合宙 LuatOS 官方调试/烧录工具（Windows, via Wine）";
  categories = "Development";
}
