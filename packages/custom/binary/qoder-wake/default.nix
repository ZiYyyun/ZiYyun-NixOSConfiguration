# qoder-wake.nix：QoderWake CN（Bun 单文件二进制）打包；resources/ 必须与主程序同级，故放 $out/lib。

{ lib, stdenv, fetchurl, autoPatchelfHook, python3 }:

stdenv.mkDerivation rec {
  pname = "qoder-wake";
  version = "0.3.5-cn"; # tarball 内置 qodercli 1.1.8（qodercli-cn-wake）

  src = fetchurl {
    url = "https://ide.qoder.com.cn/qoderwake-cn/releases/${version}/qoderwake-cn_${version}_linux_amd64.tar.gz";
    hash = "sha256-jXP7QcDdy3CTh8VpNsvwJGCEX6D/Gpu7uqKP/6Eqf1w=";
  };

  dontBuild = true;
  dontConfigure = true;
  # Bun 单文件二进制：stripPhase 会破坏内嵌应用数据（退化成纯 bun CLI），必须跳过。
  dontStrip = true;
  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [ stdenv.cc.cc.lib ];

  # 本体目录（二进制 + resources/ 同级，程序按相对路径加载 resources）。
  libDir = "${lib.placeholder "out"}/lib/qoderwake";

  unpackPhase = "true";

  installPhase = ''
    runHook preInstall
    mkdir -p "${libDir}" "$out/bin"

    # 解包 qoderwake-cn + resources/ + qodercli/qodercli-cn-wake
    tar xzf ${src} -C "${libDir}"
    chmod -R u+w "${libDir}"
    chmod 0755 "${libDir}/qoderwake-cn" "${libDir}/qodercli/qodercli-cn-wake"

    autoPatchelf "$out"

    cat > "$out/bin/qoderwake-cn" <<'EOF'
#!/usr/bin/env bash
set -e
QODER_HOME="''${QODERWAKE_HOME:-$HOME/.qoderwake-cn}"
# 守护进程按官方布局在 QODERWAKE_HOME/qodercli 下找 qodercli，首次运行补齐。
mkdir -p "$QODER_HOME/qodercli"
if [ ! -x "$QODER_HOME/qodercli/qodercli-cn-wake" ]; then
  cp "${libDir}/qodercli/qodercli-cn-wake" "$QODER_HOME/qodercli/qodercli-cn-wake"
  chmod 0755 "$QODER_HOME/qodercli/qodercli-cn-wake"
fi
# 触发器脚本等需要 python3；PATH 补上（nix store 只读，不影响）
export PATH="${python3}/bin:$PATH"
exec "${libDir}/qoderwake-cn" "$@"
EOF
    chmod +x "$out/bin/qoderwake-cn"

    cat > "$out/bin/qodercli-cn-wake" <<'EOF'
#!/usr/bin/env bash
set -e
export PATH="${python3}/bin:$PATH"
exec "${libDir}/qodercli/qodercli-cn-wake" "$@"
EOF
    chmod +x "$out/bin/qodercli-cn-wake"

    # Portal 启动器：确保守护进程在跑，然后在默认浏览器打开本地控制台。
    cat > "$out/bin/qoderwake-portal" <<'EOF'
#!/usr/bin/env bash
set -e
export PATH="${python3}/bin:$PATH"
"${libDir}/qoderwake-cn" start >/dev/null 2>&1 || true
exec "${libDir}/qoderwake-cn" portal
EOF
    chmod +x "$out/bin/qoderwake-portal"

    # 兼容旧命令名，避免 switch 后用户习惯的命令失效。
    ln -s qoderwake-cn "$out/bin/qoderwake"
    ln -s qodercli-cn-wake "$out/bin/qodercli-wake"

    # 桌面入口。tarball 没有应用图标，借用内置扩展的 128px Qoder 图标，
    # 否则 Icon=qoderwake 找不到文件，菜单/dock 里是空白通用图标。
    iconPng="$out/lib/qoderwake/resources/browser-connector/chrome-extension/icons/icon-128.png"
    if [ -f "$iconPng" ]; then
      install -Dm644 "$iconPng" "$out/share/icons/hicolor/128x128/apps/qoderwake.png"
    fi

    mkdir -p "$out/share/applications"
    cat > "$out/share/applications/qoderwake.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=QoderWake
Comment=QoderWake 本地控制台（浏览器打开）
Exec=$out/bin/qoderwake-portal
Icon=qoderwake
Categories=Development;IDE;
Terminal=false
EOF

    runHook postInstall
  '';

  meta = with lib; {
    description = "QoderWake CN - local voice wake-up / agent daemon for Qoder";
    homepage = "https://qoder.com.cn";
    license = licenses.unfree;
    platforms = platforms.linux;
    mainProgram = "qoderwake-cn";
  };
}
