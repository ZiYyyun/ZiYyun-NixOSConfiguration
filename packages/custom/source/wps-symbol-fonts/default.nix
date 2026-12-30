# WPS 要求的原始符号字体；固定来源和校验值，不使用字体别名替代。
{ lib, stdenvNoCC, fetchurl }:
let fonts = [
    { name = "mtextra.ttf"; url = "https://raw.githubusercontent.com/iykrichie/wps-office-19-missing-fonts-on-Linux/9ec55e80bfef51a9d4e4ac79a1b1341f3da64b51/mtextra.ttf"; hash = "sha256-4RdiSqzfNtrb/fqmzgtn5pfI0PrZJ8VUBCQEAn8lQV4="; }
    { name = "symbol.ttf"; url = "https://raw.githubusercontent.com/iykrichie/wps-office-19-missing-fonts-on-Linux/9ec55e80bfef51a9d4e4ac79a1b1341f3da64b51/symbol.ttf"; hash = "sha256-v/3C/WddmvQUgkroTYRWUEVCSAr7NPvGv9aQNlbE+FQ="; }
    { name = "wingding.ttf"; url = "https://raw.githubusercontent.com/iykrichie/wps-office-19-missing-fonts-on-Linux/9ec55e80bfef51a9d4e4ac79a1b1341f3da64b51/wingding.ttf"; hash = "sha256-18ODVb1S9S4EPtkE80Y9R2klMA0b3KnoQrKAd8o1Sbg="; }
    { name = "WINGDNG2.ttf"; url = "https://raw.githubusercontent.com/iykrichie/wps-office-19-missing-fonts-on-Linux/9ec55e80bfef51a9d4e4ac79a1b1341f3da64b51/WINGDNG2.ttf"; hash = "sha256-+mcbb93t1X8VirkLaqanwz229Bq2INtyt60eV8OL2l8="; }
    { name = "WINGDNG3.ttf"; url = "https://raw.githubusercontent.com/iykrichie/wps-office-19-missing-fonts-on-Linux/9ec55e80bfef51a9d4e4ac79a1b1341f3da64b51/WINGDNG3.ttf"; hash = "sha256-rJ7ghZIKPYsHbV4MYdyd9CxLrCjR/JaDRPnO3bOXL2k="; }
    { name = "WEBDINGS.TTF"; url = "https://raw.githubusercontent.com/iykrichie/wps-office-19-missing-fonts-on-Linux/9ec55e80bfef51a9d4e4ac79a1b1341f3da64b51/WEBDINGS.TTF"; hash = "sha256-EWHOURxE61RkpPgUSq8+uWWlDtZpV619OOSXq52Vjlo="; }
]; in stdenvNoCC.mkDerivation {
  pname = "wps-symbol-fonts";
  version = "1";
  dontUnpack = true;
  installPhase = ''
    mkdir -p $out/share/fonts/truetype
    ${lib.concatMapStringsSep "\n" (f: "install -m644 ${fetchurl { inherit (f) url hash; }} $out/share/fonts/truetype/${f.name}") fonts}
  '';
  meta.license = lib.licenses.unfree;
}
