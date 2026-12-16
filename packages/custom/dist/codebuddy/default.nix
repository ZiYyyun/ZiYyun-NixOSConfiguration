# codebuddy.nix：CodeBuddy IDE（腾讯 AI 编程 IDE，Electron deb 打包）。
# 更新：改 version + 直链里的 build/hash + src.hash（版本号见 codebuddy-ide-cn-linux 的 Makefile 顶部）。

{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  fontconfig,
  freetype,
  gdk-pixbuf,
  glib,
  gtk3,
  libappindicator-gtk3,
  libdrm,
  libgcrypt,
  libglvnd,
  libnotify,
  libpulseaudio,
  libsecret,
  libsoup_3,
  libxkbcommon,
  libxshmfence,
  mesa,
  nspr,
  nss,
  pango,
  udev,
  wayland,
  webkitgtk_4_1,
  libxcb,
  libx11,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxi,
  libxinerama,
  libxrandr,
  libxscrnsaver,
  libxcursor,
  libxkbfile,
}:

stdenv.mkDerivation rec {
  pname = "codebuddy";
  version = "4.12.0";

  src = fetchurl {
    url = "https://download.codebuddy.cn/aiide/linux-x64/CodeBuddy-linux-x64-4.12.0.37847260-b4c35ed0-cn.deb";
    hash = "sha256-HW2I6xO7BPSVP8NwITDyjNi7iwpWiM1QIyMP8s/N9/A=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    fontconfig
    freetype
    gdk-pixbuf
    glib
    gtk3
    libappindicator-gtk3
    libdrm
    libgcrypt
    libglvnd
    libnotify
    libpulseaudio
    libsecret
    libsoup_3
    libxkbcommon
    libxshmfence
    mesa
    nspr
    nss
    pango
    stdenv.cc.cc.lib
    udev
    wayland
    webkitgtk_4_1
    libxcb
    libx11
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxi
    libxinerama
    libxrandr
    libxscrnsaver
    libxcursor
    libxkbfile
  ];

  autoPatchelfIgnoreMissingDeps = [ "libc.musl-x86_64.so.1" ];

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb --fsys-tarfile $src | tar -x --no-same-owner --no-same-permissions
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/share/applications $out/share/pixmaps
    cp -r usr/share/* $out/share/ 2>/dev/null || true

    # 完整应用在 share/buddycn/，主程序为同级 buddycn。
    local appDir="$out/share/buddycn"
    local mainbin="$appDir/buddycn"

    # chrome-sandbox 无法 setuid，强改 0755 并加 --no-sandbox。
    find $out -name "chrome-sandbox" -exec chmod 0755 {} \; 2>/dev/null || true

    autoPatchelf $out

    # 缩放固定 1.0 交给系统 DPI（KDE/niri），再叠加 --force-device-scale-factor 会过大。
    cat > $out/bin/codebuddy <<EOF
    #!/usr/bin/env bash
    export ELECTRON_FORCE_IS_PACKAGED=1
    export ELECTRON_DISABLE_SANDBOX=1
    export ELECTRON_OZONE_PLATFORM_HINT=auto
    exec "$mainbin" --no-sandbox --force-device-scale-factor=1.0 "\$@"
    EOF
    chmod +x $out/bin/codebuddy

    # 修正 .desktop 的 Exec 指向 wrapper。
    sed -i "s|^Exec=/usr/share/buddycn/bin/buddycn|Exec=$out/bin/codebuddy|g" \
      $out/share/applications/*.desktop 2>/dev/null || true

    runHook postInstall
  '';

  # Electron/ANGLE 的 dlopen 依赖不会仅因 buildInputs 而保留，参照 nixpkgs VS Code。
  postFixup = ''
    patchelf \
      --add-needed ${libglvnd}/lib/libGLESv2.so.2 \
      --add-needed ${libglvnd}/lib/libGL.so.1 \
      --add-needed ${libglvnd}/lib/libEGL.so.1 \
      $out/share/buddycn/buddycn
  '';

  meta = with lib; {
    description = "CodeBuddy IDE - Tencent AI-powered full-stack IDE";
    homepage = "https://www.codebuddy.cn/ide/";
    license = licenses.unfree;
    platforms = platforms.linux;
    mainProgram = "codebuddy";
  };
}
