# luatos.nix：合宙 LuatOS 环境（RISC-V/ARM 交叉工具链 + 烧录脚本）。
{ pkgs, ... }:
let
  embeddedPackages = import ../libs/embedded-packages.nix { inherit pkgs; };
  mkEmbeddedMcuShell = import ../libs/embedded-mcu-shell.nix;
  luatosTools = pkgs.callPackage ../../packages/custom/source/luatos-tools { };
in
mkEmbeddedMcuShell {
  inherit pkgs;
  name = "luatos";
  packages = embeddedPackages.luatos ++ [
    luatosTools.luatool
    luatosTools.luatosUtils
    luatosTools.luatosCli  # Air780EPM 等 Cat.1 模组，luatool 不适用
  ];
  tools = [
    "riscv64-none-elf-gcc (Air101/Air103)"
    "riscv64-unknown-elf-* 别名"
    "riscv32-none-elf-gcc (ESP32-C3)"
    "arm-none-eabi-gcc (Air32F103)"
    "luatool / mkscriptbin / esptool / luatos-cli"
    "串口: picocom/minicom/screen"
  ];
  libraries = [ ];
  versionCommands = [
    { name = "riscv64-none-elf-gcc"; bin = "riscv64-none-elf-gcc"; command = "riscv64-none-elf-gcc --version"; }
    { name = "riscv32-none-elf-gcc"; bin = "riscv32-none-elf-gcc"; command = "riscv32-none-elf-gcc --version"; }
    { name = "arm-none-eabi-gcc"; bin = "arm-none-eabi-gcc"; command = "arm-none-eabi-gcc --version"; }
    { name = "luatool"; bin = "luatool"; command = "luatool --help"; }
    { name = "esptool"; bin = "esptool"; command = "esptool version"; }
  ];
  message = "LuatOS 开发：CSDK 编译用 riscv64-unknown-elf-* 别名；在线测试服务器与 LuaTools 说明见 wiki/Dev-Embedded-Toolchains.md";
  # 别名逻辑放独立脚本：Nix 多行字符串会插值 $VAR。
  extraShellHook = ''
    source ${../../shells/luatos-hook.sh}
  '';
}
