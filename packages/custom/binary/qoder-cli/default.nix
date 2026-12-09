# qoder-cli.nix：Qoder CN CLI（Bun 编译单文件 ELF）打包；更新改 version + src.hash（版本见 manifest.json）。
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
}:

stdenv.mkDerivation rec {
  pname = "qoder-cli-cn";
  version = "1.1.29";

  src = fetchurl {
    url = "https://static.qoder.com.cn/qoder-cli-cn/releases/${version}/qoderclicn-linux-x64.tar.gz";
    hash = "sha256-gS9Ze2AYXT/My1oy6HepipzjdiOZNZc3kgjpf46pH+I=";
  };

  dontBuild = true;
  dontConfigure = true;
  # Bun 单文件二进制：stripPhase 会破坏内嵌应用数据，必须跳过（同 qoder-wake）。
  dontStrip = true;
  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [ stdenv.cc.cc.lib ];

  unpackPhase = "true";

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib/qodercli" "$out/bin"

    tar xzf ${src} -C "$out/lib/qodercli" --strip-components=1
    chmod 0755 "$out/lib/qodercli/qoderclicn"

    # 只链接 glibc（解释器 /lib64/ld-linux-x86-64.so.2），改解释器即可在 NixOS 运行。
    autoPatchelf "$out"

    # 本体是 qoderclicn，官方文档/NPM 入口是 qodercli，两者都提供。
    ln -s "$out/lib/qodercli/qoderclicn" "$out/bin/qodercli"
    ln -s qodercli "$out/bin/qoderclicn"

    runHook postInstall
  '';

  meta = with lib; {
    description = "Qoder CLI CN - terminal AI coding assistant (qoder.com.cn)";
    homepage = "https://qoder.com.cn";
    license = licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "qodercli";
  };
}
