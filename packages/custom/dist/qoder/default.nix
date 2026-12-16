# qoder.nix：Qoder CN IDE（Electron，deb 打包）；改 version + hash 即可更新。Qoder Work 无 Linux 版。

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
  pname = "qoder-cn";
  version = "1.25.1";

  src = fetchurl {
    url = "https://ide.qoder.com.cn/qoder/release/lastest/qoder-cn_amd64.deb";
    hash = "sha256-3mEzzYVIaaOcZfDxHsYnA7FDbLLBcuPjK3wej/sZl1c=";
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
    # dpkg-deb -x 会设 chrome-sandbox 的 setuid 位，沙箱不允许，改用 tar 流解压。
    dpkg-deb --fsys-tarfile $src | tar -x --no-same-owner --no-same-permissions
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    mkdir -p $out/share/applications
    mkdir -p $out/share/pixmaps
    mkdir -p $out/share/qoder-cn

    cp -r usr/share/qoder-cn/* $out/share/qoder-cn/
    cp -r usr/share/applications/*.desktop $out/share/applications/ 2>/dev/null || true
    cp -r usr/share/pixmaps/* $out/share/pixmaps/ 2>/dev/null || true

    find $out -name "chrome-sandbox" -exec chmod 0755 {} \; 2>/dev/null || true
    chmod 0755 $out/share/qoder-cn/qoder-cn

    autoPatchelf $out

    # Agents 窗口加载 agents-window.html，没有标题栏 DOM，三键全无；选项工厂认
    # forceNativeTitlebar，置真后改判 native 交回 WM 装饰，只影响 Agents 窗口。
    # 锚点匹配不到就静默跳过，构建照常成功。
    main_js=$out/share/qoder-cn/resources/app/out/main.js
    if grep -aq '{isAgentsWindow:!!e.isAgentsWindow}' "$main_js"; then
      sed -i 's#{isAgentsWindow:!!e.isAgentsWindow}#{isAgentsWindow:!!e.isAgentsWindow,forceNativeTitlebar:!!e.isAgentsWindow}#' "$main_js"
      echo "qoder-cn: 已给 Agents 窗口打上系统标题栏补丁"
    else
      echo "qoder-cn: 未找到 Agents 窗口创建锚点，跳过标题栏补丁（上游结构已变）" >&2
    fi

    if [ -f "$out/share/qoder-cn/qoder-cn" ]; then
      cat > $out/bin/qoder-cn <<EOF
    #!/usr/bin/env bash
    export ELECTRON_FORCE_IS_PACKAGED=1
    export ELECTRON_DISABLE_SANDBOX=1
    # 强制 X11(XWayland)，Mutter 才能给子窗口补装饰；--class 会被应用自身
    # name 覆盖（见 StartupWMClass），缩放交给 GNOME 设置。
    exec $out/share/qoder-cn/qoder-cn --no-sandbox --ozone-platform=x11 --class=qoder-cn "\$@"
    EOF
      chmod +x $out/bin/qoder-cn
    else
      echo "qoder-cn executable was not found under share/qoder-cn" >&2
      exit 1
    fi

    # 桌面项：Exec 改指向包装脚本，图标用绝对路径绕开主题缓存。
    # StartupWMClass 必须写应用自身 name（package.json 里是 "QoderCN"），
    # 启动时会覆盖 --class，写 qoder-cn 匹配不上就只剩通用齿轮图标。
    for f in $out/share/applications/*.desktop; do
      sed -i "s|/usr/share/qoder-cn/qoder-cn|$out/bin/qoder-cn|g" "$f"
      sed -i "s|^Icon=QoderCN\$|Icon=$out/share/pixmaps/QoderCN.png|" "$f"
      if grep -q "^StartupWMClass=" "$f"; then
        sed -i "s|^StartupWMClass=.*|StartupWMClass=QoderCN|" "$f"
      else
        echo "StartupWMClass=QoderCN" >> "$f"
      fi
    done

    runHook postInstall
  '';

  # Electron/ANGLE 的 dlopen 依赖不会仅因 buildInputs 而保留，参照 nixpkgs VS Code。
  postFixup = ''
    patchelf \
      --add-needed ${libglvnd}/lib/libGLESv2.so.2 \
      --add-needed ${libglvnd}/lib/libGL.so.1 \
      --add-needed ${libglvnd}/lib/libEGL.so.1 \
      $out/share/qoder-cn/qoder-cn
  '';

  meta = with lib; {
    description = "Qoder CN IDE - Alibaba Cloud AI coding IDE";
    homepage = "https://qoder.com.cn";
    license = licenses.unfree;
    platforms = platforms.linux;
    mainProgram = "qoder-cn";
  };
}
