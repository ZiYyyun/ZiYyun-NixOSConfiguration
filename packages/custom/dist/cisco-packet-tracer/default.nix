/**
 * File: default.nix
 * Author: ziyun
 * Date: 2026-12-08
 * Description: Cisco Packet Tracer 9.0.1 —— 网络仿真教学软件（课程学习用）。
 *
 * 上游只发闭源的 Ubuntu .deb，nixpkgs 里对应 cisco-packet-tracer_9，但它用
 * requireFile 要求 .deb 先手动落进 /nix/store（eval 阶段就检查，没放好整份
 * 配置都求值失败）。这里把 requireFile 换成 archive.org 公开镜像的 fetchurl
 * （固定 hash 的 FOD）：rebuild 自动下载并校验，换机/重装也能复现。镜像被
 * 替换或篡改都构建不过，安全性等价于从官方下载。
 *
 * 另外修两处上游不足：
 *   1. 图标只有 48x48，2 倍缩放下明显发虚 → 用 ImageMagick 生成 128/256/512；
 *   2. 桌面项 Icon= 是主题名，GNOME 有时解析不到（快捷方式空白）→ 改成
 *      绝对路径，不依赖图标主题缓存，必定显示。
 *
 * 官方下载（需 Cisco SSO）：https://www.netacad.com/resources/lab-downloads
 * 无法访问 archive.org 时可离线入库（一次即可）：
 *   sudo nix-store --add-fixed sha256 <CiscoPacketTracer_901_Ubuntu_64bit.deb>
 */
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

    # 上游只带 48x48，补高分辨率版本（放大后至少不会被 Mutter 拉伸得更糊）
    for s in 48 128 256 512; do
      d="$out/share/icons/hicolor/''${s}x''${s}/apps"
      mkdir -p "$d"
      magick ${base}/share/icons/hicolor/48x48/apps/cisco-packet-tracer-9.png \
        -filter Lanczos -resize "''${s}x''${s}" \
        "$d/cisco-packet-tracer-9.png"
    done

    # 桌面项（含 PTSA 学生版）：Icon 换成绝对路径，避开图标主题缓存问题
    for f in ${base}/share/applications/*.desktop; do
      cp "$f" $out/share/applications/
    done
    sed -i \
      "s|^Icon=.*|Icon=$out/share/icons/hicolor/256x256/apps/cisco-packet-tracer-9.png|" \
      $out/share/applications/*.desktop
  ''
