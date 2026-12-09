# deepseek-harness.nix：直接打 npm 上的 @deepseek-ai/dsh 发行 tarball（不在 Nix 里重建 pnpm monorepo）。
# 升级：改 version/hash，从 tarball 重新生成 package-lock.json，npmDepsHash 先用 fakeHash 试出真实值。

{ pkgs, lib }:

pkgs.buildNpmPackage rec {
  pname = "deepseek-harness";
  version = "0.2.2-rc.5";
  src = pkgs.fetchurl {
    url = "https://registry.npmjs.org/@deepseek-ai/dsh/-/dsh-${version}.tgz";
    hash = "sha256-Z9paPEWPRs0njg7satDjpE6Z/RMIfG8RobNiJokApSw=";
  };
  npmDepsHash = "sha256-5qGgBkj9s9lVrLoWg6bFdIRM+d0drsbAvkqa++ODbhE=";

  # 桌面图标来自上游仓库（npm tarball 没有），钉 tag 免得 master 一改就 hash 不匹配。
  iconSrc = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/deepseek-ai/deepseek-harness/dsh-v${version}/apps/desktop/resources/icon.png";
    hash = "sha256-mCwoWVaNg9JXYRClJ8VF8EZB9ACL2yz+tnWPMzwPsHo=";
  };
  # 发行 tarball 里已经是构建好的 lib/*.js，没有构建步骤可跑。
  dontNpmBuild = true;

  # npm tarball 不带 lock，塞入从 tarball 生成的 lock 来固定 npmDepsHash；
  # 同时剪掉 devDependencies（vendored lock 里也没有），否则离线安装报 ENOTCACHED。
  postPatch = ''
    cp ${./package-lock.json} package-lock.json
    ${lib.getExe pkgs.nodejs} -e "const fs=require('fs');const p=JSON.parse(fs.readFileSync('package.json','utf8'));delete p.devDependencies;fs.writeFileSync('package.json',JSON.stringify(p,null,2)+'\n')"
  '';

  nativeBuildInputs = [
    pkgs.makeWrapper
    pkgs.copyDesktopItems
  ];

  # 上游原生 addon 靠反汇编 V8 猜字段偏移，只对 nodejs.org 官方二进制成立；
  # nixpkgs 的 Node 是源码构建，addon 报 "unsupported: no-getter" 后 dsh 启动即崩。
  # 改用 --expose-internals + require('internal/...')（dsh-hmr 自带的回退路径）。
  postInstall = ''
    dshRoot="$out/lib/node_modules/@deepseek-ai/dsh"

    rm -rf "$dshRoot/node_modules/node-addon-require-builtin"
    mkdir -p "$dshRoot/node_modules/node-addon-require-builtin"
    cat > "$dshRoot/node_modules/node-addon-require-builtin/package.json" <<'EOF'
{ "name": "node-addon-require-builtin", "version": "0.1.10", "main": "index.js" }
EOF
    cat > "$dshRoot/node_modules/node-addon-require-builtin/index.js" <<'EOF'
'use strict';
// 用 --expose-internals 下的 require() 代替原生 addon 读 Node 内部模块。
const { createRequire } = require('node:module');
const nativeRequire = createRequire(__filename);
module.exports.requireBuiltin = (id) => nativeRequire(id);
EOF

    rm -f "$out/bin/dsh"
    makeWrapper ${lib.getExe pkgs.nodejs} "$out/bin/dsh" \
      --add-flags "--expose-internals" \
      --add-flags "$dshRoot/lib/bin.js"

    install -Dm644 ${iconSrc} \
      "$out/share/icons/hicolor/512x512/apps/deepseek-harness.png"
  '';

  desktopItems = [
    (pkgs.makeDesktopItem {
      name = "deepseek-harness";
      desktopName = "DeepSeek Harness";
      genericName = "AI coding agent";
      comment = "Launch the DeepSeek Harness web interface";
      exec = "dsh web";
      icon = "deepseek-harness";
      terminal = false;
      categories = [ "Development" "Utility" ];
      keywords = [
        "AI"
        "DeepSeek"
        "coding"
        "agent"
      ];
    })
  ];

  meta = with lib; {
    description = "DeepSeek Harness AI coding agent";
    homepage = "https://github.com/deepseek-ai/deepseek-harness";
    license = licenses.mit;
    platforms = platforms.linux;
    mainProgram = "dsh";
  };
}
