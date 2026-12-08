/**
 * File: default.nix
 * Author: ziyun
 * Date: 2026-08-21
 * Description: Local package definition for TraeCode — TRAE 的新版 AI IDE（GUI）。
 *
 * 这是 TRAE 大版本迭代后的 IDE（官网首页「下载 TraeCode」按钮指向它），
 * 与旧版 trae 包（2.3.18716，仍保留）并存；旧版包按用户要求冻结不再改动。
 *
 * 下载 URL 模式（从官网下载按钮捕获，版本号随发布更新）：
 *   https://lf-cdn.trae.com.cn/obj/trae-com-cn/pkg/app/releases/stable/<version>/linux/TraeCode_CN-linux-x64.deb
 *
 * 更新：改 version + hash（nix build 报错会给出真实 hash）。
 */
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
    # 注意：2.3.90452 起 CDN 文件名改为 TRAE_CN-linux-x64.deb（旧名 TraeCode_CN 已 404）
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
    # dpkg-deb -x 会尝试设置 chrome-sandbox 的 setuid 位，Nix 沙箱不允许；
    # 改用 tar 流解压并忽略原权限（installPhase 里再统一 chmod）。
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

    # ── 给独立的 Agent 窗口补系统标题栏（最小化/最大化/关闭）─────────────
    # Trae 在 Linux 上所有窗口都走 CSD（frame=!1 + titleBarStyle="hidden"）：
    # IDE 主窗口的标题栏按钮由渲染层自己画，所以 window.titleBarStyle=custom
    # 就够了；但 Agent 窗口加载的是另一套 UI，没有那段标题栏 DOM，于是三个
    # 控件彻底消失。
    # main.js 里所有窗口共用同一个 BrowserWindow 选项工厂，它认
    # `forceNativeTitlebar` 这个开关：置真时 titleBarStyle 判为 native，不再写
    # frame=!1，窗口装饰交回 WM（Mutter），就有系统标题栏和三键了。
    # 只对 windowType === "Agent" 的窗口打开（Oe.Agent 的字符串值就是 "Agent"）。
    # 补丁「匹配到才改」：上游压缩变量改名后 sed 静默跳过，构建照常成功，
    # 只是退回没有按钮的状态，不会把应用改坏。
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
    # 强制 X11（XWayland）：Electron 在原生 Wayland 下拿不到服务端装饰，
    # 除主窗口外（对话框、浮动面板）都没有最小化/最大化/关闭按钮；走 X11 后
    # Mutter 统一补装饰。-class 让 WM_CLASS 固定为 trae-code，任务栏才能
    # 通过 StartupWMClass 匹配到桌面项（否则钉在 dock 上是一张白纸图标）。
    # 缩放不要写死 --force-device-scale-factor：2 倍屏上写 1.0 会让整个 IDE
    # 变小一半；交给 Mutter/XWayland 自带的缩放处理（用户设置里可用
    # window.titleBarStyle=native 配合系统标题栏）。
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

    # 修正 desktop entry 的 Exec：上游 .deb 写死 FHS 路径
    # /usr/share/trae-cn/bin/trae-cn，在 NixOS 上不存在，导致菜单点了没反应。
    # 注意上游路径在 2.3.90452 之后从 trae-cn/ 改成了 trae-cn/bin/，
    # 所以用宽松匹配（可选中段路径），不要写死成某一种。
    for f in $out/share/applications/*.desktop; do
      [ -f "$f" ] || continue
      sed -i -E "s|^Exec=/usr/share/trae-cn/(bin/)?trae-cn|Exec=$out/bin/trae-code|" "$f"
      # 任务栏图标：WM_CLASS 由包装脚本固定成 trae-code（--class=trae-code），
      # StartupWMClass 必须同名才能匹配；Icon 用绝对路径，绕开主题缓存查找。
      sed -i -E \
        -e "s|^StartupWMClass=.*|StartupWMClass=trae-code|" \
        -e "s|^Icon=.*|Icon=$out/share/pixmaps/trae-cn.png|" \
        "$f"
    done

    if [ -f "$out/share/applications/trae-cn.desktop" ]; then
      mv $out/share/applications/trae-cn.desktop $out/share/applications/trae-code.desktop
    fi

    runHook postInstall
  '';

  meta = {
    description = "TraeCode - TRAE AI IDE (new major version)";
    homepage = "https://www.trae.cn";
    license = lib.licenses.unfree;
    platforms = lib.platforms.linux;
    mainProgram = "trae-code";
  };
}
