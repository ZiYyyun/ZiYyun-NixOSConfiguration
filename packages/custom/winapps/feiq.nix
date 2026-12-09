# feiq.nix：飞秋（绿色单文件 FeiQ.exe）用 Wine 打包，走 extract 模式无需安装。
{ pkgs, callPackage }:
let
  mkWineApp = callPackage ./wine-app.nix { };
in
mkWineApp {
  pname = "feiq";
  version = "2013-06-06";
  src = pkgs.fetchzip {
    url = "http://feiq18.com/down/feiq.zip";
    sha256 = "sha256-wgsvNK1Gn4s4JNlql0KWZDhSiEMAQPtf6SkoAPaWXOQ=";
  };
  mode = "extract";
  mainExe = "FeiQ.exe";
  desktopName = "飞秋";
  description = "局域网即时通讯与文件传输（飞秋）";
  categories = "Network";
}
