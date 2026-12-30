# 原生 nixpkgs CLI；不依赖桌面，可供服务器用户导入。
{ pkgs, ... }:
{ home.packages = [ pkgs.gemini-cli-bin ]; }
