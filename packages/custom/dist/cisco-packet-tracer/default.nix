# cisco-packet-tracer.nix：Cisco Packet Tracer 9.0.1；nixpkgs 的 requireFile 换成 archive.org 固定 hash FOD，否则 eval 阶段就失败。
# 上游图标只有 48x48，补 128/256/512；桌面项 Icon 改绝对路径，避免主题缓存解析不到导致快捷方式空白。
{
  lib,
  pkgs,
  fetchurl,
}:
let
  pname = "cisco-packet-tracer";
  version = "9.0.1";

  # 上游 .deb（nixpkgs 固定的就是这一份，文件名/hash 都不能改）
  base = pkgs.cisco-packet-tracer_9.override {
    requireFile =
      {
        name,
        hash ? null,
        sha256 ? null,
        ...
      }:
      fetchurl {
        inherit name;
        url = "https://archive.org/download/packettracer901/${name}";
        hash = if hash != null then hash else sha256;
      };
  };
in
pkgs.runCommand "${pname}-${version}"
  {
    nativeBuildInputs = [ pkgs.imagemagick ];
    meta = with lib; {
      description = "Cisco Packet Tracer ${version} network simulation tool (course use)";
      homepage = "https://www.netacad.com/";
      license = licenses.unfree;
      platforms = [ "x86_64-linux" ];
      mainProgram = "packettracer9";
    };
  }
  ''
    mkdir -p $out/bin $out/share/applications $out/share/icons/hicolor
    ln -s ${base}/bin/packettracer9 $out/bin/packettracer9

    # 上游只带 48x48，补高分辨率版本。
    for s in 48 128 256 512; do
      d="$out/share/icons/hicolor/''${s}x''${s}/apps"
      mkdir -p "$d"
      magick ${base}/share/icons/hicolor/48x48/apps/cisco-packet-tracer-9.png \
        -filter Lanczos -resize "''${s}x''${s}" \
        "$d/cisco-packet-tracer-9.png"
    done

    # 桌面项（含 PTSA 学生版）：Icon 换绝对路径，避开图标主题缓存。
    for f in ${base}/share/applications/*.desktop; do
      cp "$f" $out/share/applications/
    done
    sed -i \
      "s|^Icon=.*|Icon=$out/share/icons/hicolor/256x256/apps/cisco-packet-tracer-9.png|" \
      $out/share/applications/*.desktop
  ''
