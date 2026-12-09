# misans.nix：小米 MiSans 字体，只装 ttf 字重（woff/otf 桌面端用不上）。
# 官方 zip 路径无版本号，内容变了只需改 hash。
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
