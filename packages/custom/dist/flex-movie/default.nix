# flex-movie.nix：Flex Movie（Tauri 媒体播放器，deb 打包），改 version + hash 更新。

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
  gnutls,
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
  # 系统托盘：Tauri dlopen 加载，必须走 LD_LIBRARY_PATH。
  libayatana-appindicator,
  # WebKitGTK 的 TLS 后端（缺了白屏报 "TLS support is not available"）。
  glib-networking,
  # WebKitGTK 播放依赖 GStreamer 插件：base 有 sink、good/libav 有编解码。
  gst_all_1,
}:

stdenv.mkDerivation rec {
  pname = "flex-movie";
  version = "1.6.1";

  # 运行时需 dlopen 的库（Tauri 的 appindicator 不读 RPATH），经 LD_LIBRARY_PATH 提供。
  runtimeLibraryPath = lib.makeLibraryPath [
    libayatana-appindicator
    webkitgtk_4_1
    # 插件 dlopen 时要解析核心库的 DT_NEEDED，缺了元素变 NULL。
    gst_all_1.gstreamer
  ];

  # glib-networking 提供 libgiognutls.so，缺了 WebKit 白屏（TLS 不可用）。
  gioModulesDir = "${glib-networking}/lib/gio/modules";

  # GST_PLUGIN_SYSTEM_PATH 会覆盖默认搜索路径，必须把核心插件目录也加进来；
  # gstreamer 默认 output 是 bin，核心插件在 out，所以要显式取 .out。
  gstPluginsPath = lib.makeSearchPath "lib/gstreamer-1.0" [
    gst_all_1.gstreamer.out
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-libav
  ];

  src = fetchurl {
    url = "https://download.flex.movie/updates/flex-movie_${version}_amd64.deb";
    # 版本以 latest.json 的 linux-x86_64.url 为准（旧版下架后返回站点 HTML）；
    # hash 用 nix store prefetch-file <url> 取。
    hash = "sha256-VG9TprF5zA+0mCo2+IMXrIIru4Q+4od6b4bNN2bhHnM=";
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
    gnutls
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
    libayatana-appindicator
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-libav
  ];

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb --fsys-tarfile $src | tar -x --no-same-owner --no-same-permissions
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin $out/share/applications $out/share/icons

    local exe=usr/bin/flex-movie
    if [ ! -f "$exe" ]; then
      echo "flex-movie executable not found in usr/bin" >&2
      find usr -maxdepth 3 -type f -executable 2>/dev/null | head
      exit 1
    fi

    # 真二进制放到隐藏路径，wrapper 放在 $out/bin/flex-movie（同名 -> 桌面 Exec 无需改）。
    cp "$exe" $out/bin/.flex-movie-real
    cp -r usr/share/applications/* $out/share/applications/ 2>/dev/null || true
    cp -r usr/share/icons/* $out/share/icons/ 2>/dev/null || true

    chmod -R u+w $out

    autoPatchelf "$out"

    # 注入 dlopen 所需 LD_LIBRARY_PATH 与 GIO_EXTRA_MODULES，否则白屏/TLS 不可用。
    makeWrapper "$out/bin/.flex-movie-real" $out/bin/flex-movie \
      --prefix LD_LIBRARY_PATH : "$runtimeLibraryPath" \
      --set GIO_EXTRA_MODULES "$gioModulesDir" \
      --set GST_PLUGIN_SYSTEM_PATH "$gstPluginsPath"
    runHook postInstall
  '';
}