# wine-app.nix：Wine 打包 Windows 应用的通用模板，extract（直接跑 exe）与 firstrun-install（首次启动装进 WINEPREFIX）两种模式。
{
  lib,
  pkgs,
  stdenv,
  ...
}:
{
  pname,
  version,
  src,                       # fetchurl/fetchzip 结果或本地路径
  mode ? "extract",          # "extract" | "firstrun-install"
  mainExe ? null,            # extract 模式：$out/lib/<pname> 下的主 exe
  installer ? null,          # firstrun-install 模式：src 里的安装包文件名
  installerArgs ? "/S",      # 静默安装参数（NSIS 风格）
  installCmd ? null,         # 自定义安装命令，可用 $APP_DIR / $WINEPREFIX
                             # （如 InstallShield 响应文件）
  preInstall ? "",           # 文件复制到 $out/lib/<pname> 后追加的 shell
  unpackPhase ? null,        # 归档没有顶层目录时需自定义解包
  extraNativeBuildInputs ? [ ],  # 额外构建工具（如 unshield）
  exeSearchDir ? "Program Files",  # firstrun-install：drive_c 下找 exe 的目录
  desktopName ? pname,
  description ? "",
  categories ? "Network;",
  winePkg ? pkgs.wineWow64Packages.wayland,
  # 字体必须能被 Wine 文本引擎光栅化：wqy 系 .ttc 会走 unsupported font
  # format 路径，中文全变方块；且要按真实家族名注册，否则替换解析不到。
  cjkFont ? pkgs.noto-fonts-cjk-sans,
  # Wine 自带 Arial/Times 是劣质点阵伪字体，Liberation 才有正常 TTF 轮廓。
  latinFont ? pkgs.liberation_ttf,
  forceX11 ? false,          # 强制 X11(XWayland)：修复原生 Wayland 下窗口
                             # 无法点击/拖动（如红蜘蛛广播窗口）
  dontStrip ? false,         # PE 不能被 GNU strip：PyInstaller onefile 会连同
                             # 引导器后附加的 PKG 归档一起剥掉，exe 直接坏
  wineArch ? null,           # "win32" | "win64" | null=沿用现有架构；64 位 app
                             # 必须 win64，需 winePkg 为 WoW64
  windowsVersion ? "win10",  # 模拟的 Windows 版本（默认 WinXP 观感太差）
  # 抠图标的来源 exe（相对 $out/lib/<pname>）；installCmd 自定义流程没有单个
  # installer，必须显式指定；null 表示不做图标。
  iconExe ? (if mode == "extract" then mainExe else installer),
}:

assert mode == "extract" -> mainExe != null;
assert mode == "firstrun-install" -> (installer != null || installCmd != null);

let
  fontFile = "${cjkFont}/share/fonts/opentype/noto-cjk/NotoSansCJK-VF.otf.ttc";

  # 每次启动都检查字体文件是否存在再注入，同时也修复旧配方建的 prefix。
  fontInitBlock = ''
    if [ ! -f "$WINEPREFIX/drive_c/windows/Fonts/NotoSansCJK.ttc" ] || \
       [ ! -f "$WINEPREFIX/drive_c/windows/Fonts/LiberationSans-Regular.ttf" ]; then
      wineboot -u >/dev/null 2>&1 || true
      FONTS_DIR="$WINEPREFIX/drive_c/windows/Fonts"
      mkdir -p "$FONTS_DIR"
      cp "${fontFile}" "$FONTS_DIR/NotoSansCJK.ttc"
      # 控制台必须用等宽 CJK 字体，否则 cmd.exe 列对不齐。
      cp "${cjkFont}/share/fonts/opentype/noto-cjk/NotoSansMonoCJK-VF.otf.ttc" "$FONTS_DIR/NotoSansMonoCJK.ttc"
      # Liberation 拉丁字体（Arial/Times/Courier 兼容）
      cp "${latinFont}/share/fonts/truetype/LiberationSans-Regular.ttf" "$FONTS_DIR/"
      cp "${latinFont}/share/fonts/truetype/LiberationSerif-Regular.ttf" "$FONTS_DIR/"
      cp "${latinFont}/share/fonts/truetype/LiberationMono-Regular.ttf" "$FONTS_DIR/"
      for FONTVIEW in "HKLM\\Software\\Microsoft\\Windows NT\\CurrentVersion" \
                      "HKLM\\Software\\Wow6432Node\\Microsoft\\Windows NT\\CurrentVersion"; do
        wine reg add "$FONTVIEW\\Fonts" /v "Noto Sans CJK SC (TrueType)" /d "C:\\windows\\Fonts\\NotoSansCJK.ttc" /f >/dev/null 2>&1 || true
        wine reg add "$FONTVIEW\\Fonts" /v "Noto Sans Mono CJK SC (TrueType)" /d "C:\\windows\\Fonts\\NotoSansMonoCJK.ttc" /f >/dev/null 2>&1 || true
        wine reg add "$FONTVIEW\\Fonts" /v "Liberation Sans (TrueType)" /d "C:\\windows\\Fonts\\LiberationSans-Regular.ttf" /f >/dev/null 2>&1 || true
        wine reg add "$FONTVIEW\\Fonts" /v "Liberation Serif (TrueType)" /d "C:\\windows\\Fonts\\LiberationSerif-Regular.ttf" /f >/dev/null 2>&1 || true
        wine reg add "$FONTVIEW\\Fonts" /v "Liberation Mono (TrueType)" /d "C:\\windows\\Fonts\\LiberationMono-Regular.ttf" /f >/dev/null 2>&1 || true
        # 拉丁字符仍走点阵 System（保持度量），中文回退到 Noto。
        wine reg add "$FONTVIEW\\FontLink\\SystemLink" /v "System" /d "NotoSansCJK.ttc,Noto Sans CJK SC\\0" /f >/dev/null 2>&1 || true
        # GBK 时代应用会请求宋体/黑体/雅黑等，全部映射到 Noto。
        for SUB in System "MS Sans Serif" "MS Serif" "Small Fonts" Modern Roman Script Tahoma "Tahoma Bold" Arial "Arial Black" "Segoe UI" "Segoe UI Bold" "Times New Roman" "Microsoft Sans Serif" Calibri Verdana Georgia SimSun NSimSun SimSun-ExtB SimSun-18030 "MS Song" "宋体" "新宋体" "宋体-18030" SimHei "黑体" "Microsoft YaHei" "微软雅黑" "Microsoft YaHei UI" KaiTi "楷体" "楷体_GB2312" FangSong "仿宋" "仿宋_GB2312" PMingLiU MingLiU DFKai-SB "MingLiU_HKSCS" "SimSun-PUA" DengXian "等线" "MS Shell Dlg" "MS Shell Dlg 2"; do
          wine reg add "$FONTVIEW\\FontSubstitutes" /v "$SUB" /d "Noto Sans CJK SC" /f >/dev/null 2>&1 || true
        done
        # 等宽字体单独路由到 Mono 面。
        for SUB in "Courier New" "Courier New Bold" Courier "Terminal" Fixedsys Consolas "Consolas Bold" "Lucida Console" "Lucida Sans Typewriter"; do
          wine reg add "$FONTVIEW\\FontSubstitutes" /v "$SUB" /d "Noto Sans Mono CJK SC" /f >/dev/null 2>&1 || true
        done
      done
      # cmd.exe 默认 Lucida Console 无中文字形。
      wine reg add "HKCU\\Console" /v FaceName /d "Noto Sans Mono CJK SC" /f >/dev/null 2>&1 || true
      wine reg add "HKCU\\Console" /v FontFamily /d "0" /t REG_DWORD /f >/dev/null 2>&1 || true
      wine reg add "HKCU\\Console" /v FontWeight /d "400" /t REG_DWORD /f >/dev/null 2>&1 || true
      touch "$WINEPREFIX/.cjk-fonts-installed"
    fi
  '';

  installCommand = if installCmd != null then installCmd else ''
    wine "$APP_DIR/${installer}" ${installerArgs} >/dev/null 2>&1 || true
  '';

  installBlock = if mode == "firstrun-install" then ''
    if [ ! -f "$WINEPREFIX/.${pname}-installed" ]; then
      echo "Installing ${pname} into $WINEPREFIX ..."
      ${fontInitBlock}
      ${installCommand}
      sleep 3
      touch "$WINEPREFIX/.${pname}-installed"
    fi
    SEARCH_DIR="$WINEPREFIX/drive_c/${exeSearchDir}"
    EXE=$(find "$SEARCH_DIR" -iname '*.exe' -not -iname 'unins*' 2>/dev/null | head -1)
    if [ -z "$EXE" ]; then
      echo "error: ${pname} does not seem to be installed in $WINEPREFIX" >&2
      exit 1
    fi
    cd "$(dirname "$EXE")"
    exec wine "$(basename "$EXE")" "$@"
  '' else ''
    cd "$APP_DIR"
    exec wine "${mainExe}" "$@"
  '';
in
stdenv.mkDerivation {
  inherit pname version src dontStrip;

  nativeBuildInputs = [ pkgs.unzip pkgs.icoutils ] ++ extraNativeBuildInputs;
  unpackPhase = if unpackPhase != null then unpackPhase else null;

  buildPhase = "true";

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/${pname} $out/bin $out/share/applications

    # basename $src 是 store 路径基名，永远不是 $PWD 里的文件，实际走 else 分支。
    if [ -f "$PWD/$(basename $src)" ] && ! [ -d "$PWD/$(basename $src)" ]; then
      cp "$PWD/$(basename $src)" $out/lib/${pname}/
    else
      cp -rT "$PWD" $out/lib/${pname}/ 2>/dev/null || true
    fi
    # 整目录复制可能把 stdenv 生成的 env-vars 带进来。
    rm -f $out/lib/${pname}/env-vars
    ${preInstall}

    cat > $out/bin/${pname} <<'WRAPPER'
    #!/usr/bin/env bash
    set -e
    export WINEPREFIX="''${WINEPREFIX:-$HOME/.local/share/winapps/${pname}}"
    export WINEDLLOVERRIDES="winemenubuilder.exe=d;mscoree,mshtml=d"
    export WINEFSYNC=1
    export WINEDEBUG=-all
    # 用打包的 WoW64 wine：PATH 上的 wine 建出的 prefix 是 win32，跑不了 64 位 app。
    export PATH="${winePkg}/bin:$PATH"
    ${lib.optionalString (wineArch != null) "export WINEARCH=${wineArch}"}
    mkdir -p "$WINEPREFIX"
    wine reg add "HKCU\\Software\\Wine" /v Version /d "${windowsVersion}" /f >/dev/null 2>&1 || true
    ${lib.optionalString forceX11 ''
      # 强制 X11(XWayland) 显示驱动。
      wine reg add "HKCU\\Software\\Wine\\Drivers" /v Graphics /d "x11" /f >/dev/null 2>&1 || true
      wineserver -w 2>/dev/null || true
    ''}

    APP_DIR="${placeholder "out"}/lib/${pname}"
    ${fontInitBlock}
    ${installBlock}
    WRAPPER
    chmod +x $out/bin/${pname}

    # 图标：从 exe 的 RT_GROUP_ICON 资源抠最大一张转 PNG；抠不出来就不写 Icon=。
    ICON_LINE=""
    # iconExe 为 null 时该路径退化成目录，-f 判假，自然跳过图标。
    iconExePath="$out/lib/${pname}/${lib.optionalString (iconExe != null) iconExe}"
    mkdir -p icon-out
    if [ -f "$iconExePath" ] \
       && wrestool -x -t 14 -o app.ico "$iconExePath" 2>/dev/null \
       && icotool -x -o icon-out app.ico 2>/dev/null; then
      best=$(ls -S icon-out/*.png 2>/dev/null | head -1)
      if [ -n "$best" ]; then
        install -Dm644 "$best" "$out/share/icons/hicolor/256x256/apps/${pname}.png"
        ICON_LINE="Icon=${pname}"
      fi
    fi

    cat > $out/share/applications/${pname}.desktop <<EOF
    [Desktop Entry]
    Type=Application
    Name=${desktopName}
    Comment=${description}
    Exec=$out/bin/${pname}
    Categories=${categories};
    $ICON_LINE
    Terminal=false
    EOF

    runHook postInstall
  '';

  meta = with lib; {
    description = "${desktopName} (Windows app via Wine)";
    homepage = "https://www.winehq.org/";
    license = licenses.unfree;
    platforms = platforms.linux;
    mainProgram = pname;
  };
}
