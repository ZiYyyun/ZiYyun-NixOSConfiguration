# plasmoid-onlyrics.nix：Plasma 面板歌词 plasmoid（vendor 自上游，GPL-2.0+）。
# 两个补丁：lrclib.patch 默认改查 LRCLIB（上游默认 apiURL=none，永远显示无歌词）；mainxml.patch 修畸形 default 标签。
{
  lib,
  stdenv,
  fetchurl,
}:

stdenv.mkDerivation {
  pname = "plasmoid-onlyrics";
  version = "2024-01-08";

  # 直连 github 的原始 tarball。
  src = fetchurl {
    url = "https://github.com/Illuminate-dev/plasmoid-onlyrics/archive/e98548bfa516cf7fab44eb8d0fa20dd7b50b32ce.tar.gz";
    sha256 = "0jcpcxy66ycnlnxh2008k0d8knkmxb9l8c10qwmr968favvdpj5z";
  };

  dontBuild = true;
  dontConfigure = true;

  patches = [
    ./lrclib.patch
    ./mainxml.patch
  ];

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/plasma/plasmoids/com.github.illuminate-dev.onlyrics"
    cp -r package/* "$out/share/plasma/plasmoids/com.github.illuminate-dev.onlyrics/"
    runHook postInstall
  '';

  meta = with lib; {
    description = "Plasma panel widget showing the current song's lyrics (LRCLIB)";
    homepage = "https://github.com/Illuminate-dev/plasmoid-onlyrics";
    license = licenses.gpl2Plus;
    platforms = platforms.linux;
    maintainers = [ ];
  };
}
