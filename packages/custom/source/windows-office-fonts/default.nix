# windows-office-fonts.nix：Windows 中文办公字体，仓库只存 URL + sha256（商业字体不再分发，按哈希仍可复现）。
# 来源 funggtopp/onlyoffice-chinese-fonts 与 zanjie1999/windows-fonts（后者 simsun 等是空壳，已剔除）；必须钉 commit。
{ lib, stdenvNoCC, fetchurl }:

let
  ooRev = "82112987e5d95071b3f31164e732451a5b9e7156";
  zjRev = "186c62c2bde8a583ab736a678fa58e209e9d92cd";

  # path = 上游路径，name = 装到系统后的文件名，hash = sha256（SRI）
  fonts = [
    {
      repo = "funggtopp/onlyoffice-chinese-fonts";
      rev = ooRev;
      path = "fonts%20for%20oo6/simsun_0.ttf";
      name = "simsun.ttf";
      hash = "sha256-DHZm/djH7XxEyzlENY00Olgq90HAtfi+dS4/s5WozsI=";
    }
    {
      repo = "funggtopp/onlyoffice-chinese-fonts";
      rev = ooRev;
      path = "fonts%20for%20oo6/simsun_1.ttf";
      name = "nsimsun.ttf";
      hash = "sha256-t7T6OebZsH67gHAtgyE0seXOsvW88qMvD2NHgeqk21k=";
    }
    {
      repo = "funggtopp/onlyoffice-chinese-fonts";
      rev = ooRev;
      path = "fonts%20for%20oo6/tsimhei.ttf";
      name = "simhei.ttf";
      hash = "sha256-u3VTtaFwF/G9Q6Ug046tXfZr2Pu3xat6flk1tvTHZI0=";
    }
    {
      repo = "funggtopp/onlyoffice-chinese-fonts";
      rev = ooRev;
      path = "fonts%20for%20oo6/simfang.ttf";
      name = "simfang.ttf";
      hash = "sha256-eNQcS+xxGo6x1pPDZ8Mia8Hq9whNNojzW5B/1389rNE=";
    }
    {
      repo = "funggtopp/onlyoffice-chinese-fonts";
      rev = ooRev;
      path = "fonts%20for%20oo6/simkai.ttf";
      name = "simkai.ttf";
      hash = "sha256-e3trUwwVXQpQShLK6dp/0UKvVWVB226DyR6hXIhfN+o=";
    }
    {
      repo = "funggtopp/onlyoffice-chinese-fonts";
      rev = ooRev;
      path = "fonts%20for%20oo6/STZHONGS.TTF";
      name = "STZHONGS.TTF";
      hash = "sha256-tGvBYOEmlQYeb6W6mQj1hF3tQE9izdiXP8jrcK+bTtc=";
    }
    {
      repo = "funggtopp/onlyoffice-chinese-fonts";
      rev = ooRev;
      path = "fonts%20for%20oo6/fangsongGB2312.ttf";
      name = "fangsong_gb2312.ttf";
      hash = "sha256-73k4WsHjUO/a2LVA3+P/KeieMSVZgUbeXgsD8l/pjqA=";
    }
    {
      repo = "funggtopp/onlyoffice-chinese-fonts";
      rev = ooRev;
      path = "fonts%20for%20oo6/kaitiGB2312.ttf";
      name = "kaiti_gb2312.ttf";
      hash = "sha256-AHONzz5uambt6LwXUsG/HSO6zOkftxLNiHvjpQI45aM=";
    }
    {
      repo = "zanjie1999/windows-fonts";
      rev = zjRev;
      path = "msyh.ttc";
      name = "msyh.ttc";
      hash = "sha256-5LO50Fh1D7gImcJPaONb7aYGypJpTv8On3+R7seoRqo=";
    }
  ];
in
stdenvNoCC.mkDerivation {
  pname = "windows-office-fonts";
  version = "2026-12-09";

  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/fonts/truetype
    ${lib.concatMapStringsSep "\n" (f: ''
      cp ${
        fetchurl {
          name = f.name;
          url = "https://raw.githubusercontent.com/${f.repo}/${f.rev}/${f.path}";
          hash = f.hash;
        }
      } $out/share/fonts/truetype/${f.name}
    '') fonts}
    runHook postInstall
  '';

  meta = {
    description = "Windows CJK office fonts (SimSun/SimHei/FangSong/KaiTi/MS YaHei/…)";
    # 版权归中易/微软等原厂，仅限本机自用。
    license = lib.licenses.unfree;
    platforms = lib.platforms.all;
  };
}
