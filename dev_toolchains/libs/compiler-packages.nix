# compiler-packages.nix：编程类 devShell 的复用包组。
{ pkgs }:
rec {
  programmingCommon = with pkgs; [
    git
    gnumake
    cmake
    ninja
    pkg-config
  ];

  # 勿加 glibc/glibc.dev，也勿导出 CPATH 等：会把 glibc 头挤到 C++ 头之前，
  # libstdc++ 的 #include_next <stdlib.h> 失效并报 "stdlib.h: 没有那个文件或目录"。
  cFamily = programmingCommon ++ (with pkgs; [
    clang
    clang-tools
    gcc
    linuxHeaders
    libmodbus
    pkgs."paho-mqtt-c"
    openssl
    zlib
    gdb
    lldb
    bear
    valgrind
    boost
    fmt
    spdlog
  ]);

  rust = programmingCommon ++ (with pkgs; [
    rustup
    rustc
    cargo
    rust-analyzer
    clippy
    rustfmt
    openssl
    gcc
  ]);

  python = programmingCommon ++ (with pkgs; [
    python3
    uv
    ruff
    pyright
    python3Packages.pip
    python3Packages.virtualenv
    python3Packages.ipython
    gcc
  ]);

  node = with pkgs; [
    nodejs
    pnpm
    yarn
    typescript
    typescript-language-server
    prettier
    eslint
    
  ];

  go = [
    pkgs.go
    pkgs.gopls
    pkgs.delve
    pkgs.gotools
    pkgs.golangci-lint
  ];

  java = with pkgs; [
    jdk
    maven
    gradle
    jdt-language-server
  ];

  dotnet = with pkgs; [
    dotnet-sdk
    csharp-ls
  ];

  # 复用 cFamily 编译 LuatOS 原生模块/CSDK；工具统一取 lua5_4.pkgs，避免混用默认 5.2。
  lua = cFamily ++ (with pkgs; [
    lua5_4
    luajit
    lua-language-server
    lua5_4.pkgs.luarocks
    lua5_4.pkgs.luacheck
    lua5_4.pkgs.luaunit
  ]);
}
