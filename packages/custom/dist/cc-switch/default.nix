# cc-switch.nix：CC Switch 桌面应用（Tauri v2），用官方自包含 AppImage 经 wrapType2 封装。
# 更新：改 version + hash（以 GitHub Releases 为准），或用 ./packages/custom/update.sh --bump cc-switch。

{
  lib,
  stdenv,
  fetchurl,
  appimageTools,
}:
let
  pname = "cc-switch";
  version = "4.0.60";

  src = fetchurl {
    url = "https://github.com/farion1231/cc-switch/releases/download/v${version}/CC-Switch-v${version}-Linux-x86_64.AppImage";
    hash = "sha256-HVaCnnH5HkzrollsGoks750cotZ3DGBCZH8fQoMcV/E=";
  };

  # AppImage 完全自包含（内联 webkit2gtk/libsoup/gnutls），wrapType2 在 bwrap 的
  # FHS 环境里跑 AppRun，无需 buildInputs 或 LD_LIBRARY_PATH/GIO_EXTRA_MODULES。
  appimage = appimageTools.wrapType2 {
    inherit pname version src;

    # 剥离宿主注入的 LD_PRELOAD：某些 IDE 沙箱（如 Trae 的 sbox.so）会强制 preload，
    # 其 RUNPATH 指向自带旧 libstdc++，先载入后导致内联 webkit 缺 GLIBCXX_3.4.26/29/30。
    # 关闭 WebKitGTK 的 DMABUF 渲染：该路径在部分 GPU/合成器组合下只出白屏。
    extraBwrapArgs = [
      "--unsetenv"
      "LD_PRELOAD"
      "--setenv"
      "WEBKIT_DISABLE_DMABUF_RENDERER"
      "1"
    ];
  };

  # 仅取出 .desktop 与图标。
  contents = appimageTools.extractType2 {
    inherit pname version src;
  };
in
stdenv.mkDerivation {
  inherit pname version src;

  # src 是 AppImage，无需解包/编译；内容全来自上面两个 appimageTools 产物
  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin $out/share/applications $out/share/icons
    cp ${appimage}/bin/${pname} $out/bin/${pname}

    cp -r ${contents}/usr/share/icons/hicolor $out/share/icons/

    cp "${contents}/${pname}.desktop" $out/share/applications/${pname}.desktop
    sed -i \
      -e "s|^Exec=.*|Exec=$out/bin/${pname}|" \
      -e "s|^Icon=.*|Icon=${pname}|" \
      "$out/share/applications/${pname}.desktop"

    runHook postInstall
  '';

  meta = with lib; {
    description = "All-in-one assistant for Claude Code, Codex & Gemini CLI";
    homepage = "https://www.ccswitch.io";
    license = licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = pname;
  };
}
