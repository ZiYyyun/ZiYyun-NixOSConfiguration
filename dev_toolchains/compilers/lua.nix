# lua.nix：Lua 开发环境，复用 cFamily 以便同时编译 LuatOS 原生模块。
{ pkgs, ... }:
let
  compilerPackages = import ../libs/compiler-packages.nix { inherit pkgs; };
  mkCompilerShell = import ../libs/compiler-shell.nix;
in
mkCompilerShell {
  inherit pkgs;
  name = "lua";
  packages = compilerPackages.lua;
  # `;;` 保留默认搜索路径。
  env = {
    LUA_PATH = "./?.lua;;";
    LUA_CPATH = "./?.so;;";
  };
  tools = [
    "lua (5.4) / luajit"
    "lua-language-server (sumneko)"
    "luarocks / luacheck / luaunit"
    "C: clang / clangd / gcc（原生模块与 LuatOS CSDK）"
  ];
  libraries = [
    "Lua: lua5_4 / luajit 解释器与头文件"
    "C: glibc, openssl, zlib, boost, fmt, spdlog, libmodbus, paho-mqtt-c"
  ];
  versionCommands = [
    { name = "lua"; bin = "lua"; command = "lua -v"; }
    { name = "luajit"; bin = "luajit"; command = "luajit -v"; }
    { name = "lua-language-server"; bin = "lua-language-server"; command = "lua-language-server --version"; }
    { name = "luarocks"; bin = "luarocks"; command = "luarocks --version"; }
    { name = "luacheck"; bin = "luacheck"; command = "luacheck --version"; }
    { name = "clang"; bin = "clang"; command = "clang --version"; }
  ];
  message = "Lua shell: lua5_4 + luajit + lua-language-server + luarocks，并复用 C 工具链（cFamily）编译原生模块；LuatOS 烧录/交叉编译另用 nix develop .#luatos";
}
