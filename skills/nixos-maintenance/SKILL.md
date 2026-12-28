---
name: nixos-maintenance
description: 维护本仓库的 NixOS、Home Manager、自打包与性能/能耗配置。
---

# 维护流程

遵守 [agent.md](../../agent.md)，仅选相关流程与专题。

## 配置

- 沿 `flake.nix → hosts imports → 模块` 定位，选项查锁定 nixpkgs 定义，避免重复已有功能。
- Home Manager 共享系统 pkgs；flake 自定义 packages 独立创建 pkgs，系统 overlay 不一定生效。
- 先看 Git 状态与相关 diff。Git flake 忽略未跟踪文件，可用 `path:` 验证；不要暂存用户所有文件。
- 按范围做语法、求值、构建、激活后验证，报告已完成层次。构建前估算依赖，笔记本限制并发；缺工具优先用现有 store 或临时 shell。

```bash
nix-instantiate --parse path/to/changed.nix >/dev/null
nix eval --raw .#nixosConfigurations.xiaomi-book-air13.config.system.build.toplevel.drvPath
nix build .#trae-code --no-link --print-out-paths
```

## 打包

核对源布局、真实二进制、desktop Exec、wrapper 和子进程环境。`autoPatchelfHook` 不保证修复 `dlopen`；参考锁定 nixpkgs 同类包，用局部 runtimeDependencies/wrapper/DT_NEEDED，勿全局设 LD_LIBRARY_PATH 或软件渲染变量。

Electron GL 参考 nixpkgs VSCode generic.nix；以日志、GPU 子进程驱动映射/render node 确认硬件加速，不能只看 gpu-process。Tauri/WebKit 与 Electron 不混用修复。联测 Wayland/XWayland、缩放、输入法和子窗口，保留已有兼容措施。

用限时独立 profile，仅关闭本次进程；真实工作区切换/输入/滚动另行复测。不要用升级或覆盖用户设置掩盖打包错误。更新前读 [更新器语义](../../wiki/Package-Updates.md)，普通诊断不运行批量升级。GL 方法见 [运行时依赖](../../wiki/Electron-GL-Runtime.md)。

## 性能

记录复现动作、会话、供电；同步观察 PSI、vmstat 换页/主缺页、进程/GPU/扩展宿主与日志。累计 swap、CPU、热降频不是当前故障证据；zram 逻辑容量不是预留 RAM，沙箱可见进程不代表宿主全貌。

整机核对 PPD/EPP/睿频、thermald、热降频增量、MGLRU、zram/zswap、GPU、磁盘/TRIM及后台任务。先排软件渲染等无效工作；同供电/亮度/负载，一次改一项，对比延迟、CPU 时间和功耗。电池瞬时功率不等于封装功耗；没有对照数据不宣称调度器或默认值最优。设计见 [性能说明](../../wiki/Xiaomi-Book-Air13-Performance.md)。
