{ pkgs, ... }:
let
  compilerPackages = import ../libs/compiler-packages.nix { inherit pkgs; };
  mkCompilerShell = import ../libs/compiler-shell.nix;
in
mkCompilerShell {
  inherit pkgs;
  name = "c-cpp";
  packages = compilerPackages.cFamily;
  # 勿导出 CPATH 等头文件路径：会打乱 glibc 的 -idirafter 顺序，#include_next <stdlib.h> 报错。
  env = {
    CC = "clang";
    CXX = "clang++";
  };
  tools = [
    "clang / clang++"
    "clangd"
    "cmake"
    "ninja"
    "gdb / lldb"
    "pkg-config"
  ];
  libraries = [
    "glibc and linuxHeaders"
    "pthread via glibc; compile with -pthread"
    "libmodbus"
    "paho-mqtt-c"
    "openssl"
    "zlib"
    "boost"
    "fmt"
    "spdlog"
  ];
  versionCommands = [
    { name = "clang"; bin = "clang"; command = "clang --version"; }
    { name = "clangd"; bin = "clangd"; command = "clangd --version"; }
    { name = "cmake"; bin = "cmake"; command = "cmake --version"; }
    { name = "pkg-config"; bin = "pkg-config"; command = "pkg-config --version"; }
  ];
  message = "C/C++ shell: clang/clangd, glibc headers, pthread support, libmodbus, Eclipse Paho MQTT C, OpenSSL/Zlib, CMake/Ninja, gdb/lldb. Use -pthread for pthread code.";
}
