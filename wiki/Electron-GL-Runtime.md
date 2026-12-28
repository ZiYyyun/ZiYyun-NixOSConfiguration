# Electron GL 运行时依赖

`buildInputs = [ libglvnd ]` 不保证 ANGLE 的 dlopen(libGL.so.1) 成功；autoPatchelf 主要处理 ELF DT_NEEDED，缺动态库时应用仍可能启动并回退 SwiftShader。

参考锁定 nixpkgs 的 `pkgs/applications/editors/vscode/generic.nix`，在 postFixup 给真实 Electron ELF（非 wrapper）补绝对依赖：

```nix
postFixup = ''
  patchelf \
    --add-needed ${libglvnd}/lib/libGLESv2.so.2 \
    --add-needed ${libglvnd}/lib/libGL.so.1 \
    --add-needed ${libglvnd}/lib/libEGL.so.1 \
    $out/share/example/example
'';
```

2026-12-16 TRAE 2.3.113839 在小米 XWayland 独立 profile 验证：修复前报 Could not dlopen libGL.so.1/EGL 错误，GPU 参数含 swiftshader-webgl，映射 libvk_swiftshader.so；修复后加载 GLVND/Mesa/libgallium、打开 Intel renderD128，原错误/回退参数消失。TRAE/Qoder/CodeBuddy 配方均已构建。这证明渲染路径恢复，不等于已测工作区延迟或功耗。

验证顺序：

1. 筛选 dlopen/EGL/ANGLE 日志，`patchelf --print-needed` 查产物。
2. 限时独立 user-data-dir/extensions-dir 与空工作目录，仅关闭测试进程。
3. 结合 GPU 参数、/proc/PID/maps、fd 与渲染诊断；单凭 GPU 进程、libLLVM 或 render node 不足以断定所有页面加速。
4. 激活后保存工作、完整重启应用，真实工作区复测切换/输入/滚动/扩展，同负载比较延迟与功耗。

无需全局 LD_LIBRARY_PATH、强制软件渲染或忽略 GPU 黑名单。部署会应用当前其他配置改动，先检查 Git；待验证项归 [TODO](../TODO.md)。
