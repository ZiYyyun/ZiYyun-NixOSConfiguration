# embedded-packages.nix：嵌入式 devShell 的复用包组。
{ pkgs }:
rec {
  buildCore = with pkgs; [
    cmake
    gnumake
    ninja
    pkg-config
    git
    python3
    file
    which
  ];

  firmwareTools = with pkgs; [
    dtc
    ubootTools
    mtdutils
    parted
    dosfstools
    e2fsprogs
    mtools
    dotnet-runtime_6
  ];

  debugAndFlash = with pkgs; [
    openocd
    probe-rs-tools
    dfu-util
    libusb1
  ];

  serialTools = with pkgs; [
    minicom
    picocom
    screen
    usbutils
  ];

  cortexM = with pkgs; [
    pkgs.pkgsCross.arm-embedded.stdenv.cc
    stlink
    stm32flash
  ];

  stm = buildCore ++ debugAndFlash ++ serialTools ++ cortexM;

  esp = buildCore ++ serialTools ++ debugAndFlash ++ (with pkgs; [
    esptool
    espflash
    platformio
    clang-tools   # 提供 clangd，供编辑器补全
  ]);

  nordic = buildCore ++ debugAndFlash ++ serialTools ++ (with pkgs; [
    nrfutil
    pkgsCross.arm-embedded.stdenv.cc   # nRF SDK 固件编译必需
  ]);

  segger = buildCore ++ serialTools ++ (with pkgs; [
    steam-run
  ]);

  linuxSocCommon = firmwareTools ++ (with pkgs; [
    bc
    bison
    flex
    openssl
    ncurses
    rsync
    cpio
    file
  ]);

  nxpImx = with pkgs; [
    uuu
  ];

  allwinner = linuxSocCommon ++ (with pkgs; [
    sunxi-tools
  ]);

  rockchip = linuxSocCommon ++ (with pkgs; [
    rkdeveloptool
    rkflashtool
    rkbin
    rkboot
  ]);

  # 勿加 glibc：-isystem 会插到 GCC 内置 C++ 头之前，#include_next <stdlib.h> 失效。
  c = linuxSocCommon ++ (with pkgs; [
      clang
      paho-mqtt-c
      libclang
  ]);

  # 合宙 LuatOS；luatool/luatos-utils 在 luatos.nix 中额外追加。
  luatos = buildCore ++ serialTools ++ (with pkgs; [
    pkgsCross.riscv64-embedded.stdenv.cc   # Air101/Air103 (C906)
    pkgsCross.riscv32-embedded.stdenv.cc   # ESP32C3 等
    pkgsCross.arm-embedded.stdenv.cc       # Air32F103
    esptool
    gpsbabel
  ]);

  # 杰理工具链闭源，由 shells/jieli-setup.sh 下载，本组只备通用工具与解压依赖。
  jieli = buildCore ++ serialTools ++ (with pkgs; [
    gcc
    clang-tools
    bc
    curl
    unzip
    xz
  ]);
}
