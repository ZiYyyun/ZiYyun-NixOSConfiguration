# antigravity-backend.nix：Google Antigravity 的后端（agy）与 IDE 代理环境。
#
# 1) 后端：扩展会把 agy 下到 ~/.gemini/bin，但它是动态链接 glibc 的 ELF，
#    NixOS 上跑不起来，下载源也在墙外。这里用 nix 固定版本并 patchelf。
#    注意不能软链到 store：扩展的安装器会往该路径写文件（提取失败会报
#    "check disk permissions"），所以由 activation 放一份真实可写副本。
# 2) 代理：GNOME 的系统代理只对 Chromium/GTK 生效，不会导出环境变量，而
#    agy（Go）和扩展宿主（Node）读 HTTPS_PROXY。给两个 IDE 套一层 wrapper，
#    启动时从 gsettings 读取系统代理（FlClash 设的就是这个），未开启则不注入。
{ pkgs, lib, ... }:
let
  agy = pkgs.callPackage ../../../packages/custom/source/antigravity-backend { };

  withSystemProxy = name: prog: pkgs.writeShellScriptBin name ''
    mode=$(gsettings get org.gnome.system.proxy mode 2>/dev/null | tr -d "'")
    if [ "$mode" = "manual" ]; then
      host=$(gsettings get org.gnome.system.proxy.http host | tr -d "'")
      port=$(gsettings get org.gnome.system.proxy.http port)
      export HTTPS_PROXY="http://$host:$port"
      export HTTP_PROXY="http://$host:$port"
      export ALL_PROXY="http://$host:$port"
      export NO_PROXY="''${NO_PROXY:-localhost,127.0.0.1,::1}"
    fi
    exec ${prog} "$@"
  '';
in
{
  home.packages = [
    (withSystemProxy "code" "${pkgs.vscode}/bin/code")
    (withSystemProxy "antigravity" "${pkgs.antigravity}/bin/antigravity")
  ];

  # 扩展用 sidecar 的 size/mtimeMs/ino 判断已安装版本是否可用（ino=0 跳过校验），
  # 所以这里每次都按真实文件重新生成，扩展就不会再去下载或重装。
  home.activation.antigravityBackend = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    bin="$HOME/.gemini/bin"
    src=${agy}/bin/agy
    mkdir -p "$bin"
    if [ -L "$bin/agy" ] || [ ! -f "$bin/agy" ] || ! cmp -s "$src" "$bin/agy"; then
      rm -f "$bin/agy"
      install -m 0755 "$src" "$bin/agy"
    fi
    size=$(stat -c%s "$bin/agy")
    mtime_ms=$(( $(stat -c%Y "$bin/agy") * 1000 ))
    ino=$(stat -c%i "$bin/agy")
    sha512=$(cat ${agy}/share/agy.sha512)
    cat > "$bin/agy.version.json" <<EOF
    {
      "schemaVersion": 1,
      "version": "${agy.version}",
      "size": $size,
      "mtimeMs": $mtime_ms,
      "ino": $ino,
      "installedAt": $(date +%s),
      "sha512": "$sha512",
      "releaseBaseUrl": "https://antigravity-cli-auto-updater-974169037036.us-central1.run.app"
    }
    EOF
  '';
}
