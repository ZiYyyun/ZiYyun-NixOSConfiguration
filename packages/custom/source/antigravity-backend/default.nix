# agy 固定版本并 patchelf，HM 部署到 ~/.gemini/bin，避免扩展下载不兼容 ELF。
# 更新 version/build/sha256/sha512；manifest：
# https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests/linux_amd64.json
{
  lib,
  stdenvNoCC,
  fetchurl,
  patchelf,
  makeWrapper,
  glibc,
}:

let
  version = "1.5.31";
  build = "6688508300099584";
  sha512 = "b9ac5518d117a83a2e785a9d8e82f923a3b90fc2babf412fce90d374d82627a1b40e3b54896420e70b2cb2ecbdd92ba83f14b1400ca543d377da1ade3437bb9b";
in
stdenvNoCC.mkDerivation {
  pname = "antigravity-backend";
  inherit version;

  src = fetchurl {
    url = "https://storage.googleapis.com/antigravity-public/antigravity-cli/${version}-${build}/linux-x64/cli_linux_x64.tar.gz";
    sha256 = "sha256-Wqi371/pxdAIv87rnbatlRn1pL5LMtFXEeWZHpE40HY=";
  };

  nativeBuildInputs = [
    patchelf
    makeWrapper
  ];

  # 352MB 的单文件，别 strip，保持与上游一致的符号信息。
  dontStrip = true;
  dontConfigure = true;
  dontBuild = true;
  # 无顶层目录，手动解包避免 produced no directories。
  dontUnpack = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/libexec
    tar xzf $src
    cp antigravity $out/libexec/agy
    chmod +x $out/libexec/agy
    patchelf --set-interpreter ${glibc}/lib/ld-linux-x86-64.so.2 \
             --set-rpath ${glibc}/lib \
             $out/libexec/agy

    # GNOME 的"系统代理"只对 Chromium/GTK 生效，不会导出环境变量，而这个 Go
    # 后端读 HTTPS_PROXY；不注入的话 OAuth 回调拿到了 code 也换不到 token。
    # 用 set-default：调用方已设置代理时不覆盖。NO_PROXY 放行 loopback 回调端口。
    makeWrapper $out/libexec/agy $out/bin/agy \
      --set-default HTTPS_PROXY http://127.0.0.1:7890 \
      --set-default HTTP_PROXY http://127.0.0.1:7890 \
      --set-default ALL_PROXY http://127.0.0.1:7890 \
      --set-default NO_PROXY localhost,127.0.0.1,::1

    # 记录最终二进制的 sha512，供 home 侧生成 sidecar（扩展只为自制下载校验
    # manifest 的 checksum，不校验已安装文件，这里保持自洽即可）。
    mkdir -p $out/share
    sha512sum $out/bin/agy | cut -d' ' -f1 > $out/share/agy.sha512

    # 扩展读取同目录的 agy.version.json 决定是否需要重新下载：
    # size 必须等于文件实际大小，mtimeMs 对齐 store 里的 1ms，ino=0 跳过 inode 校验。
    size=$(stat -c%s $out/bin/agy)
    cat > $out/bin/agy.version.json <<EOF
    {
      "schemaVersion": 1,
      "version": "${version}",
      "size": $size,
      "mtimeMs": 1000,
      "ino": 0,
      "installedAt": 1767225600,
      "sha512": "${sha512}",
      "releaseBaseUrl": "https://antigravity-cli-auto-updater-974169037036.us-central1.run.app"
    }
    EOF

    runHook postInstall
  '';

  meta = {
    description = "Google Antigravity VS Code extension backend (agy)";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
