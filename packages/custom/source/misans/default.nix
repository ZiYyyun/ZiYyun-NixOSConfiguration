/**
 * File: default.nix
 * Author: ziyun
 * Date: 2026-11-16
 * Description: MiSans —— 小米官方系统字体（圆润无衬线，中英文）。
 *
 *   官网：https://hyperos.mi.com/font/
 *   官方 zip：https://hyperos.mi.com/font-download/MiSans.zip（无版本号路径，
 *   内容变化即重新打包，更新时改 hash 即可；zip 内 ttf/ 共 10 个字重）。
 *
 * 只装 ttf 字重（woff/woff2/otf 桌面端用不上），macOS 资源分叉（._*）被
 * glob 天然跳过。
 */
{ lib, stdenvNoCC, fetchurl, unzip }:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "misans";
  version = "3.0.0";

  src = fetchurl {
    url = "https://hyperos.mi.com/font-download/MiSans.zip";
    hash = "sha256-tqofyCcDWSJhLfjt825WCbyhxUQeJc1XVyIEVpt7gdk=";
  };

  nativeBuildInputs = [ unzip ];
  sourceRoot = "MiSans";
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/fonts/truetype
    install -m644 ttf/MiSans-*.ttf $out/share/fonts/truetype/
    runHook postInstall
  '';

  meta = {
    description = "MiSans — Xiaomi's system font family (rounded sans, CJK + Latin)";
    homepage = "https://hyperos.mi.com/font/";
    # 小米免费商用授权（见 zip 内《MiSans 字体使用许可协议》）。
    license = lib.licenses.unfreeRedistributable;
    platforms = lib.platforms.all;
  };
})
