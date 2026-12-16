# trae-code.nix：TRAE 新版 AI IDE（Electron GUI）的 .deb 打包；更新只需改 version + hash。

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
  pname = "trae-code";
  version = "2.3.113839";

  src = fetchurl {
    # 2.3.90452 起 CDN 文件名改为 TRAE_CN-linux-x64.deb（旧名 TraeCode_CN 已 404）
    url = "https://lf-cdn.trae.com.cn/obj/trae-com-cn/pkg/app/releases/stable/${version}/linux/TRAE_CN-linux-x64.deb";
    hash = "sha256-hRGSkKVc6wNcwBuOp+b54lF50Yq6GD49CZ5X+db4/mg=";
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
    # dpkg-deb -x 会设置 chrome-sandbox 的 setuid 位，Nix 沙箱不允许；
    # 改用 tar 流解压并忽略原权限，installPhase 里再统一 chmod。
    dpkg-deb --fsys-tarfile $src | tar -x --no-same-owner --no-same-permissions
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    mkdir -p $out/share/applications
    mkdir -p $out/share/pixmaps
    mkdir -p $out/share/trae-code

    cp -r usr/share/trae-cn/* $out/share/trae-code/
    cp -r usr/share/applications/* $out/share/applications/ 2>/dev/null || true
    cp -r usr/share/pixmaps/* $out/share/pixmaps/ 2>/dev/null || true

    find $out -name "chrome-sandbox" -exec chmod 0755 {} \; 2>/dev/null || true
    chmod 0755 $out/share/trae-code/trae-cn

    autoPatchelf $out

    # Agent 窗口加载另一套 UI，没有标题栏 DOM，三键消失；main.js 里所有窗口
    # 共用同一选项工厂，置 forceNativeTitlebar 即改判 native 交回 WM 装饰。
    # 只对 windowType === "Agent" 生效；锚点匹配不到则静默跳过，不改坏应用。
    main_js=$out/share/trae-code/resources/app/out/main.js
    if grep -aq ',this.windowState,e.browserWindowOverrides,{preload:' "$main_js"; then
      sed -i 's#,this\.windowState,e\.browserWindowOverrides,{preload:#,this.windowState,e.windowType==="Agent"?{...(e.browserWindowOverrides||{}),forceNativeTitlebar:!0}:e.browserWindowOverrides,{preload:#' "$main_js"
      echo "trae-code: 已给 Agent 窗口打上系统标题栏补丁"
    else
      echo "trae-code: 未找到 Agent 窗口创建锚点，跳过标题栏补丁（上游结构已变）" >&2
    fi

    if [ -f "$out/share/trae-code/trae-cn" ]; then
      cat > $out/bin/trae-code <<EOF
    #!/usr/bin/env bash
    export ELECTRON_FORCE_IS_PACKAGED=1
    export ELECTRON_DISABLE_SANDBOX=1
    export DISABLE_GPU_SANDBOX=1
    # 强制 X11(XWayland)：Electron 原生 Wayland 下拿不到服务端装饰，
    # 除主窗口外都没有三键，走 X11 后由 Mutter 统一补。
    # 不要写死 --force-device-scale-factor，2 倍屏上写 1.0 会让 IDE 缩小一半。
    exec $out/share/trae-code/trae-cn \
      --no-sandbox \
      --ozone-platform=x11 \
      --class=trae-code "\$@"
    EOF
      chmod +x $out/bin/trae-code
    else
      echo "TraeCode executable was not found under share/trae-code/trae-cn" >&2
      exit 1
    fi

    # 上游 .deb 的 Exec 写死 FHS 路径 /usr/share/trae-cn/bin/trae-cn，NixOS 上
    # 点了没反应；2.3.90452 后路径多了一层 bin/，所以用宽松匹配不要写死。
    for f in $out/share/applications/*.desktop; do
      [ -f "$f" ] || continue
      sed -i -E "s|^Exec=/usr/share/trae-cn/(bin/)?trae-cn|Exec=$out/bin/trae-code|" "$f"
      # StartupWMClass 必须等于真实 WM_CLASS：它是 VS Code 分支，启动时按自身
      # package.json 的 name 写成 "Trae CN"，--class=trae-code 无效，写错 dock
      # 里就一直是通用齿轮图标。Icon 用绝对路径绕开主题缓存查找。
      sed -i -E \
        -e "s|^StartupWMClass=.*|StartupWMClass=Trae CN|" \
        -e "s|^Icon=.*|Icon=$out/share/pixmaps/trae-cn.png|" \
        "$f"
    done

    if [ -f "$out/share/applications/trae-cn.desktop" ]; then
      mv $out/share/applications/trae-cn.desktop $out/share/applications/trae-code.desktop
    fi

    runHook postInstall
  '';

  # Electron/ANGLE 用 dlopen 查找 GL；仅 buildInputs 不会保留这些运行时依赖。
  # 与 nixpkgs vscode/generic.nix 一致，避免缺 libGL.so.1 后回退 SwiftShader。
  postFixup = ''
    patchelf \
      --add-needed ${libglvnd}/lib/libGLESv2.so.2 \
      --add-needed ${libglvnd}/lib/libGL.so.1 \
      --add-needed ${libglvnd}/lib/libEGL.so.1 \
      $out/share/trae-code/trae-cn
  '';

  meta = {
    description = "TraeCode - TRAE AI IDE (new major version)";
    homepage = "https://www.trae.cn";
    license = lib.licenses.unfree;
    platforms = lib.platforms.linux;
    mainProgram = "trae-code";
  };
}
