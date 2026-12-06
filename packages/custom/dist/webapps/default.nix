/**
 * File: default.nix (packages/custom/dist/webapps)
 * Author: ziyun
 * Date: 2026-09-05
 * Description: 复用浏览器原生 PWA 能力（Chromium --app=URL 独立窗口）把网页
 *   应用打包成桌面应用（豆包 / 千问 / DeepSeek / 抖音 / 快手 / 哔哩哔哩）。
 *
 *   理念：不搞 Electron 二次封装（体积大、体验重），直接用宿主 Chromium
 *   （microsoft-edge）的 --app 模式开独立无地址栏窗口。
 *
 *   登录态共享：WebApp 不再指定独立 --user-data-dir，而是与主 Edge 浏览器共用
 *   默认 profile（~/.config/microsoft-edge）。这样 PWA 与 Edge 的 cookies/登录态
 *   完全互通 —— 在 Edge 里登录一次，抖音/快手/B站/豆包等 PWA 直接带着登录态打开。
 *
 *   窗口类（--class）不能用：PWA 与 Edge 共用同一个 profile，Chromium 只有
 *   一个浏览器主进程，--class 是进程级参数——后启动的 PWA 会复用已在跑的
 *   进程并忽略自己的 --class，于是「谁先启动，所有窗口就都归谁」。实测过
 *   加上 --class=douyin 后，正常登录的 Edge 窗口会被系统当成抖音。所以
 *   这里刻意不传 --class/StartupWMClass，所有 Edge 窗口统一归到 Edge 图标。
 *
 * 更新：加新站点只需在 sites 里加一组记录即可（可自定义品牌 SVG 图标）。
 */
{
  lib,
  stdenv,
  writeText,
  microsoft-edge,
}:

let
  # 生成单个 WebApp 的 derivation：SVG 图标 + desktop entry + 启动 wrapper。
  # svg 可选：不传则用「渐变方块 + 白色首字」的默认图标；传了则用品牌定制图。
  buildWebApp =
    { name
    , displayName
    , url
    , color # 默认图标背景色（#RRGGBB），仅在无自定义 svg 时使用
    , glyph # 默认图标上的字符（如 豆 / Q / D），仅在无自定义 svg 时使用
    , svg ? null # 自定义品牌 SVG（256x256），优先级高于 color/glyph
    }:
    let
      svgIcon = writeText "${name}-icon.svg" (
        if svg != null then
          svg
        else
          ''
            <svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">
              <defs>
                <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
                  <stop offset="0" stop-color="${color}"/>
                  <stop offset="1" stop-color="black" stop-opacity="0.35"/>
                </linearGradient>
              </defs>
              <rect x="20" y="20" width="216" height="216" rx="56" fill="url(#bg)"/>
              <text x="128" y="152" font-family="sans-serif" font-size="120"
                    font-weight="bold" text-anchor="middle" dominant-baseline="middle"
                    fill="#ffffff">${glyph}</text>
            </svg>
          ''
      );
    in
    stdenv.mkDerivation {
      pname = name;
      version = "1.0.0";

      # 纯生成包：没有源码，跳过解包/编译，只跑 installPhase。
      dontUnpack = true;
      dontBuild = true;

      installPhase = ''
        runHook preInstall
        mkdir -p $out/bin $out/share/applications $out/share/icons/hicolor/scalable/apps

        install -m644 "${svgIcon}" $out/share/icons/hicolor/scalable/apps/${name}.svg

        # 不指定 --user-data-dir → 与主 Edge 共用默认 profile，登录态互通。
        # 不传 --class：共用 profile 时 Chromium 只有一个主进程，--class 是
        # 进程级参数，会让所有 Edge 窗口被归到最先启动的 PWA 名下（实测会把
        # 正常 Edge 窗口认成抖音）。
        cat > $out/bin/${name} <<EOF
        #!/usr/bin/env bash
        exec "${microsoft-edge}/bin/microsoft-edge" --no-sandbox \
          --app="${url}" "\$@"
        EOF
        chmod +x $out/bin/${name}

        cat > $out/share/applications/${name}.desktop <<EOF
        [Desktop Entry]
        Name=${displayName}
        Comment=${displayName} Web App
        Exec=$out/bin/${name}
        Terminal=false
        Type=Application
        Categories=Network;Chat;Web;
        Icon=$out/share/icons/hicolor/scalable/apps/${name}.svg
        StartupNotify=true
        EOF
        runHook postInstall
      '';

      meta = with lib; {
        description = "${displayName} — 浏览器原生 PWA 桌面应用";
        homepage = url;
        license = licenses.unfree;
        platforms = platforms.linux;
        mainProgram = name;
      };
    };

  # 站点清单：name 是包名/命令名，displayName 是菜单位，glyph/color 是默认图标，
  # svg 是品牌定制图标（不填则用默认 glyph 图标）。
  sites = [
    {
      name = "doubao";
      displayName = "豆包";
      url = "https://www.doubao.com";
      color = "#4F7CFF";
      glyph = "豆";
    }
    {
      name = "qwen-chat";
      displayName = "千问";
      url = "https://chat.qwen.ai";
      color = "#615CED";
      glyph = "Q";
    }
    {
      name = "deepseek";
      displayName = "DeepSeek";
      url = "https://chat.deepseek.com";
      color = "#4D6BFE";
      glyph = "D";
    }
    {
      name = "douyin";
      displayName = "抖音";
      url = "https://www.douyin.com";
      color = "#000000";
      glyph = "抖";
      # 抖音品牌符号：黑底 + 白色音符 + 红(右下)/青(左上)双色叠影。
      svg = ''
        <svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">
          <defs>
            <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
              <stop offset="0" stop-color="#2b2b2b"/>
              <stop offset="1" stop-color="#000000"/>
            </linearGradient>
          </defs>
          <rect x="20" y="20" width="216" height="216" rx="56" fill="url(#bg)"/>
          <g transform="translate(50,50) scale(5.4)">
            <path fill="#25F4EE" d="M12 3v10.55c-.59-.34-1.27-.55-2-.55-2.21 0-4 1.79-4 4s1.79 4 4 4 4-1.79 4-4V7h4V3h-6z"/>
          </g>
          <g transform="translate(80,78) scale(5.4)">
            <path fill="#FE2C55" d="M12 3v10.55c-.59-.34-1.27-.55-2-.55-2.21 0-4 1.79-4 4s1.79 4 4 4 4-1.79 4-4V7h4V3h-6z"/>
          </g>
          <g transform="translate(66,64) scale(5.4)">
            <path fill="#FFFFFF" d="M12 3v10.55c-.59-.34-1.27-.55-2-.55-2.21 0-4 1.79-4 4s1.79 4 4 4 4-1.79 4-4V7h4V3h-6z"/>
          </g>
        </svg>
      '';
    }
    {
      name = "kuaishou";
      displayName = "快手";
      url = "https://www.kuaishou.com";
      color = "#FF4906";
      glyph = "快";
      # 快手品牌符号：橙红渐变方块 + 白色摄像机（右上角取景器）。
      svg = ''
        <svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">
          <defs>
            <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
              <stop offset="0" stop-color="#FF9A00"/>
              <stop offset="1" stop-color="#FF4906"/>
            </linearGradient>
          </defs>
          <rect x="20" y="20" width="216" height="216" rx="56" fill="url(#bg)"/>
          <rect x="150" y="52" width="42" height="30" rx="8" fill="#FFFFFF"/>
          <g transform="translate(66,66) scale(5.1)">
            <path fill="#FFFFFF" d="M17 10.5V7c0-.55-.45-1-1-1H4c-.55 0-1 .45-1 1v10c0 .55.45 1 1 1h12c.55 0 1-.45 1-1v-3.5l4 4v-11l-4 4z"/>
          </g>
        </svg>
      '';
    }
    {
      name = "bilibili";
      displayName = "哔哩哔哩";
      url = "https://www.bilibili.com";
      color = "#FB7299";
      glyph = "B";
      # B站品牌符号：粉红渐变方块 + 白色小电视（带天线，屏幕内播放键）。
      svg = ''
        <svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">
          <defs>
            <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
              <stop offset="0" stop-color="#FB7299"/>
              <stop offset="1" stop-color="#F25E8B"/>
            </linearGradient>
          </defs>
          <rect x="20" y="20" width="216" height="216" rx="56" fill="url(#bg)"/>
          <g transform="translate(64,66) scale(5.2)">
            <path fill="#FFFFFF" d="M21 6h-7.59l3.29-3.29L16 2l-4 4-4-4-.71.71L10.59 6H3c-.55 0-1 .45-1 1v12c0 .55.45 1 1 1h18c.55 0 1-.45 1-1V7c0-.55-.45-1-1-1zM21 19H3V7h18v12zM9 8v8l7-4z"/>
          </g>
        </svg>
      '';
    }
  ];
in
builtins.listToAttrs (map (s: { name = s.name; value = buildWebApp s; }) sites)
