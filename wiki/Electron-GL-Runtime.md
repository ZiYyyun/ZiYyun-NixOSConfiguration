# NixOS 自打包 Electron：GL 运行时依赖

## 已验证的结论

Electron 应用列出 `libglvnd` 为 `buildInputs` 并不保证 ANGLE 的 `dlopen("libGL.so.1")`
成功。autoPatchelf 根据 ELF 依赖修补路径，而动态加载的库可能没有出现在
`DT_NEEDED` 中。缺库时 Electron 仍可能启动，却回退 SwiftShader，增加 CPU 渲染负担。

2026-12-16 在 Xiaomi Book Air 13 上验证的 TRAE 2.3.113839 修复：

- 修复前启动日志出现 `Could not dlopen libGL.so.1` 和 EGL 初始化失败。
- 旧 GPU 进程含 `--use-angle=swiftshader-webgl`，映射 `libvk_swiftshader.so`。
- 按锁定 nixpkgs 的 VS Code 包做法补充 GL 依赖后，独立临时 profile 的 GPU
  进程加载 GLVND、Mesa/libgallium，打开 Intel `/dev/dri/renderD128`；不再出现上述回退参数与初始化错误。
- 测试保持原 XWayland 路径，说明修复此加载故障不需要先迁移原生 Wayland。

这验证了 GL 加载和硬件渲染路径的恢复，不等于测量过所有工作区的延迟或功耗改善。

## 修复方法

参考锁定 nixpkgs `pkgs/applications/editors/vscode/generic.nix`，在 `postFixup`
给真实 Electron ELF（不是 shell wrapper）补入绝对依赖：

```nix
postFixup = ''
  patchelf \
    --add-needed ${libglvnd}/lib/libGLESv2.so.2 \
    --add-needed ${libglvnd}/lib/libGL.so.1 \
    --add-needed ${libglvnd}/lib/libEGL.so.1 \
    $out/share/example/example
'';
```

实际路径按包布局选择。TRAE、Qoder、CodeBuddy 的对应修改均已构建通过。
不用全局 `LD_LIBRARY_PATH`，不强制软件渲染，也不添加忽略 GPU 黑名单等无关参数。

## 验证方法

1. 从应用启动日志筛选 `dlopen`、EGL/ANGLE 初始化错误；避免输出完整环境或用户内容。
2. 用 `patchelf --print-needed` 检查构建产物包含 GL 的绝对依赖。
3. 保存工作后重启应用，或用独立 `--user-data-dir`、`--extensions-dir`、空工作目录短时测试；退出时仅关闭测试进程。
4. 查对应 GPU 子进程的参数、`/proc/<pid>/maps` 和 `/proc/<pid>/fd`，结合渲染器诊断判断。
   单凭 GPU 子进程存在、libLLVM 被加载或 render node 打开都不足以独立证明所有页面均已硬件加速。
5. 最后用真实工作区复测切换、输入、滚动及扩展，并在同负载条件下比较延迟与能耗。

## 生效

仓库真实主机输出名是 `xiaomi-book-air13`：

```bash
sudo nixos-rebuild switch --flake .#xiaomi-book-air13
```

部署前检查当前 Git 改动，系统切换会同时应用当前配置中的其他修改。
应用已运行的旧 ELF 不会被替换，需要保存工作并完整退出后重新启动。
未完成的部署、工作区复测和后续调优跟踪在根目录 `TODO.md`。
