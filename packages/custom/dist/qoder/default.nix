/**
 * File: default.nix
 * Author: ziyun
 * Date: 2026-08-23
 * Description: Qoder CN IDE —— 阿里云通义 AI 编程 IDE（Electron，deb 打包）。
 *
 * 下载 URL（从 qoder.com.cn/download 页面的 JS chunk 捕获）：
 *   https://ide.qoder.com.cn/qoder/release/lastest/qoder-cn_amd64.deb
 * 更新：改 version + hash（nix build 报错会给出真实 hash）。
 *
 * 注意：Qoder Work（agent 工作台）只有 Win/Mac 版，无 Linux 客户端。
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
    mkdir -p $out/share/qoder-cn

    cp -r usr/share/qoder-cn/* $out/share/qoder-cn/
    cp -r usr/share/applications/*.desktop $out/share/applications/ 2>/dev/null || true
    cp -r usr/share/pixmaps/* $out/share/pixmaps/ 2>/dev/null || true

    find $out -name "chrome-sandbox" -exec chmod 0755 {} \; 2>/dev/null || true
    chmod 0755 $out/share/qoder-cn/qoder-cn

    autoPatchelf $out

    # ── 给独立的 Agents 窗口补系统标题栏（最小化/最大化/关闭）─────────────
    # 同 trae-code：Linux 下所有窗口都走 CSD（frame=!1 + titleBarStyle="hidden"），
    # IDE 主窗口自己画三键，而 Agents 窗口加载的是 agents-window.html，
    # 没有那段标题栏，导致没有任何窗口控件。
    # 窗口选项工厂认 `forceNativeTitlebar`：置真后 titleBarStyle 判为 native，
    # 不再写 frame=!1，装饰交回 WM（Mutter），就会有系统标题栏。
    # Qoder 的 CodeWindow 构造里固定传 {isAgentsWindow:!!e.isAgentsWindow}，
    # 在这里补一个同条件的 forceNativeTitlebar 即可；非 Agents 窗口不受影响。
    # 补丁「匹配到才改」：上游结构变了就静默跳过，构建照常成功。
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
    # --ozone-platform=x11：走 XWayland，Mutter 才能给出窗口装饰，
    # 子窗口（对话框/浮动面板）才有最小化/最大化/关闭控件；
    # --class 固定 WM_CLASS，供桌面项 StartupWMClass 匹配任务栏图标。
    # 不再强制 --force-device-scale-factor：交给 GNOME 的缩放设置决定。
    exec $out/share/qoder-cn/qoder-cn --no-sandbox --ozone-platform=x11 --class=qoder-cn "\$@"
    EOF
      chmod +x $out/bin/qoder-cn
    else
      echo "qoder-cn executable was not found under share/qoder-cn" >&2
      exit 1
    fi

    # 桌面项：Exec 换成包装脚本（含 --new-window 子项）、图标改绝对路径
    # （绕开图标主题缓存，装完立刻有图标）、补 StartupWMClass。
    for f in $out/share/applications/*.desktop; do
      sed -i "s|/usr/share/qoder-cn/qoder-cn|$out/bin/qoder-cn|g" "$f"
      sed -i "s|^Icon=QoderCN\$|Icon=$out/share/pixmaps/QoderCN.png|" "$f"
      grep -q "^StartupWMClass=" "$f" || echo "StartupWMClass=qoder-cn" >> "$f"
    done

    runHook postInstall
  '';

  meta = with lib; {
    description = "Qoder CN IDE - Alibaba Cloud AI coding IDE";
    homepage = "https://qoder.com.cn";
    license = licenses.unfree;
    platforms = platforms.linux;
    mainProgram = "qoder-cn";
  };
}
