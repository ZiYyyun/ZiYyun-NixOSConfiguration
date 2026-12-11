# webapps.nix：用 Edge --app=URL 把网页打包成桌面应用（豆包/千问/DeepSeek/抖音/快手/B站）。
# 共用主 Edge 的默认 profile 以共享登录态；刻意不传 --class（进程级参数，会让所有 Edge 窗口归到最先启动的 PWA）。
# 图标直接取各站官网/官方 CDN 的 favicon（fetchurl 钉 hash），仓库不存本地图片。
{
  lib,
  stdenv,
  fetchurl,
  microsoft-edge,
}:

let
  buildWebApp =
    { name
    , displayName
    , url
    , icon # 官方 favicon：fetchurl 结果
    , iconFile # 安装后的文件名（扩展名随源站，png/ico）
    }:
    stdenv.mkDerivation {
      pname = name;
      version = "1.0.0";

      dontUnpack = true;
      dontBuild = true;

      installPhase = ''
        runHook preInstall
        mkdir -p $out/bin $out/share/applications $out/share/icons

        install -m644 ${icon} $out/share/icons/${iconFile}

        # 不指定 --user-data-dir → 与主 Edge 共用 profile，登录态互通；不传 --class，
        # 否则共用进程时所有 Edge 窗口会被归到最先启动的 PWA（实测把 Edge 认成抖音）。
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
        Icon=$out/share/icons/${iconFile}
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

  sites = [
    {
      name = "doubao";
      displayName = "豆包";
      url = "https://www.doubao.com";
      iconFile = "doubao.png";
      icon = fetchurl {
        url = "https://lf-flow-web-cdn.doubao.com/obj/flow-doubao/doubao/doubao_avatar_red_favicon_v2.png";
        hash = "sha256-u/JD4E8GLSywtlG7w/TZC8FNO1udQy7iW+KI5s0LH3o=";
      };
    }
    {
      name = "qwen-chat";
      displayName = "千问";
      url = "https://chat.qwen.ai";
      iconFile = "qwen.ico";
      icon = fetchurl {
        url = "https://qwen.ai/favicon.ico";
        hash = "sha256-pPbWphJ5QgZBpjfse/d3aQV/0NpAV+Z+lUZQxOM31FI=";
      };
    }
    {
      name = "deepseek";
      displayName = "DeepSeek";
      url = "https://chat.deepseek.com";
      iconFile = "deepseek.png";
      icon = fetchurl {
        url = "https://fe-static.deepseek.com/chat/icon-180.png";
        hash = "sha256-VH6tVty3FCQxW6U7+PTDXnRe/q7OEGuft+Tc36GcGno=";
      };
    }
    {
      name = "douyin";
      displayName = "抖音";
      url = "https://www.douyin.com";
      iconFile = "douyin.ico";
      icon = fetchurl {
        url = "https://www.douyin.com/favicon.ico";
        hash = "sha256-5nNI46tU+iB+HOS+eOg5nRtzp5TYGaF9hlbqKxehEJ0=";
      };
    }
    {
      name = "kuaishou";
      displayName = "快手";
      url = "https://www.kuaishou.com";
      iconFile = "kuaishou.ico";
      icon = fetchurl {
        url = "https://www.kuaishou.com/favicon.ico";
        hash = "sha256-tBv1+y1KxYQ5mQK7WzQvS0HkjIdQU9li0/49ipWrtLM=";
      };
    }
    {
      name = "bilibili";
      displayName = "哔哩哔哩";
      url = "https://www.bilibili.com";
      iconFile = "bilibili.png";
      icon = fetchurl {
        url = "https://i0.hdslb.com/bfs/static/jinkela/long/images/512.png";
        hash = "sha256-zM+TvWTDC2yGcMuHFGAhMCnREWFVXWPu+c55HIJfJUQ=";
      };
    }
  ];
in
builtins.listToAttrs (map (s: { name = s.name; value = buildWebApp s; }) sites)
