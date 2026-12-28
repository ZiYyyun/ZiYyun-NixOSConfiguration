# 编程工具链

`nix develop` / `.#c` / `.#cpp` / `.#c-cpp` 为同一 C/C++ 环境；另有 rust/python/node/go/java/dotnet/lua。

共用/语言包归 `dev_toolchains/libs/compiler-packages.nix` 的 programmingCommon/cFamily/各语言组；变量与提示归 `dev_toolchains/compilers/<name>.nix`，输出在 flake.nix 的 devShells 注册；与嵌入式包组分离。

C/C++ 包含 clang/clangd、gcc、glibc.dev、linuxHeaders、gdb/lldb、cmake/ninja/bear/valgrind 及 libmodbus/paho-mqtt/openssl/zlib/boost/fmt/spdlog。`pthread.h` 来自 glibc.dev；链接需 `-pthread`。

```bash
nix develop .#c --command code .
clang main.c -pthread -o main
cmake -S . -B build -G Ninja -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
ln -sf build/compile_commands.json compile_commands.json
# Makefile 编译数据库
bear -- make
```

项目 `.envrc` 写 `use flake <仓库路径>#c`，由 direnv 加载；clangd 应继承 shell 环境并读取 compile_commands.json。
