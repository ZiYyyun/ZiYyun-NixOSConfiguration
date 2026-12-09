# qwen.nix：Qwen Studio 社区 Linux 版（Tauri v2 + WebKitGTK）；官方只有 Win/Mac，若出 Linux 版应优先换源。
# 更新：改 version + src.hash。

{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  makeWrapper,
  autoPatchelfHook,
  webkitgtk_4_1,
  gtk3,
  glib,
  gdk-pixbuf,
  cairo,
  pango,
  atk,
  libsoup_3,
  openssl,
  libnotify,
  dbus,
  zlib,
  harfbuzz,
  fontconfig,
  freetype,
  libxcb,
  libx11,
  libxrender,
  libxi,
  libGL,
  libayatana-appindicator,
  glib-networking,
}:

stdenv.mkDerivation rec {
  pname = "qwen";
  version = "2.2.3";

  # Tauri 的 appindicator 用 dlopen 加载（不读 RPATH），须经 LD_LIBRARY_PATH 提供。
  runtimeLibraryPath = lib.makeLibraryPath [
    libayatana-appindicator
    webkitgtk_4_1
  ];

  # WebKitGTK 的 TLS 后端，缺了界面白屏并报 TLS support is not available。
  gioModulesDir = "${glib-networking}/lib/gio/modules";

  src = fetchurl {
    url = "https://github.com/youssefvdel/qwen-studio/releases/download/v${version}/Qwen.Studio_${version}_amd64.deb";
    hash = "sha256-ThLYNnf+jHV5nNJMsXioIkQYRkYpT6YMB1MYOSBojKI=";
  };

  nativeBuildInputs = [
    dpkg
    makeWrapper
    autoPatchelfHook
  ];

  buildInputs = [
    webkitgtk_4_1
    gtk3
    glib
    gdk-pixbuf
    cairo
    pango
    atk
    libsoup_3
    openssl
    libnotify
    dbus
    zlib
    harfbuzz
    fontconfig
    freetype
    libxcb
    libx11
    libxrender
    libxi
    libGL
    # 系统托盘：dlopen 加载，需经 LD_LIBRARY_PATH（见 runtimeLibraryPath）。
    libayatana-appindicator
  ];

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb --fsys-tarfile $src | tar -x --no-same-owner --no-same-permissions
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin $out/share/applications $out/share/icons

    # Tauri deb 通常把二进制放 usr/bin，资源放 usr/lib/<name>/
    if [ -f usr/bin/qwen-studio ] || [ -f usr/bin/QwenStudio ] || [ -f usr/bin/qwen ]; then
      local exe=$(ls usr/bin/* 2>/dev/null | head -1)
      mkdir -p $out/lib
      # 保持二进制与同级资源的相对结构
      cp -r $(dirname "$exe")/. $out/lib/ 2>/dev/null
      cp -r usr/share/applications/* $out/share/applications/ 2>/dev/null || true
      cp -r usr/share/icons/* $out/share/icons/ 2>/dev/null || true

      local binname=$(basename "$exe")
      # 若还有 usr/lib/qwen-studio 等资源目录，一并拷
      if [ -d usr/lib ]; then
        cp -r usr/lib/* $out/lib/ 2>/dev/null || true
      fi

      # 注入 dlopen 所需 LD_LIBRARY_PATH 与 GIO_EXTRA_MODULES，否则白屏/TLS 不可用。
      makeWrapper "$out/lib/$binname" $out/bin/$binname \
        --prefix LD_LIBRARY_PATH : "$runtimeLibraryPath" \
        --set GIO_EXTRA_MODULES "$gioModulesDir"

      # 修正 .desktop 的 Exec 指向 wrapper。
      sed -i "s|/usr/bin/$binname|$out/bin/$binname|g" \
        $out/share/applications/*.desktop 2>/dev/null || true
    else
      echo "qwen-studio executable not found in usr/bin" >&2
      find usr -maxdepth 3 -type f -executable 2>/dev/null | head
      exit 1
    fi
    runHook postInstall
  '';

  meta = with lib; {
    description = "Qwen Studio (community Linux build) - Alibaba Qwen AI desktop client";
    homepage = "https://github.com/youssefvdel/qwen-studio";
    license = licenses.unfreeRedistributable;
    platforms = platforms.linux;
    mainProgram = "qwen-studio";
  };
}