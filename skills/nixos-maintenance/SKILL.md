---
name: nixos-maintenance
description: 维护 ZiYyun-NixOSConfiguration 的主机模块、Home Manager 和自打包应用，诊断本仓库系统的性能与能耗问题。用于此项目的配置和打包任务。
---

# NixOS 项目维护

先遵守根目录 [agent.md](../../agent.md)，然后只选择与任务相关的流程。

## 配置修改

沿 `flake.nix → 主机 imports → 模块` 找实际生效路径。Home Manager 共享系统 pkgs，但 flake 自定义包在独立的 `pkgs` 上创建，不能假定系统 overlay 自动影响独立 packages 输出。选项变更先查锁定 nixpkgs 的定义和默认值，避免重复添加已有功能。

先检查 `git status --short` 和涉及文件的 diff。新 Nix 文件未跟踪时 Git flake 可能看不到它；不要为验证擅自暂存用户所有文件，可使用 `path:` 输入或针对性求值，并说明与 Git flake 的差别。

根据范围验证：

```bash
nix-instantiate --parse path/to/changed.nix >/dev/null
nix eval --raw .#nixosConfigurations.xiaomi-book-air13.config.system.build.toplevel.drvPath
nix build .#trae-code --no-link --print-out-paths
```

主机只按实际目标替换。语法检查、求值、构建、部署后验证是不同层次；报告实际完成哪一层。构建前检查缓存和依赖规模，笔记本上控制并发，避免诊断本身造成卡顿。缺少 Python、patchelf 等工具时优先使用已存在的 store 工具或临时开发环境。

## 第三方应用打包

检查源包布局、真实可执行文件、`.desktop` 的 Exec、wrapper、autoPatchelf 和子进程环境，不只看 `buildInputs`。

- `autoPatchelfHook` 主要处理 ELF 依赖；`dlopen` 库可能需要 `runtimeDependencies`、局部 wrapper 或显式 `--add-needed`。先参考锁定 nixpkgs 的同类应用。
- Electron/ANGLE 会动态加载 `libGL.so.1` 等。参考 nixpkgs `pkgs/applications/editors/vscode/generic.nix` 的 GL 依赖处理；检查实际 GPU 子进程、日志和驱动映射，不能凭“有 gpu-process”判断硬件加速。
- 不把通用 `LD_LIBRARY_PATH`、软件渲染变量或单个应用兼容性开关设为全局。Tauri/WebKit 与 Electron 的修复不能互相套用。
- 原生 Wayland、XWayland、HiDPI、输入法和子窗口装饰需要一起验证；先查明已有兼容措施的用途，不要在无关修复中删除。
- 不通过升级版本或覆盖用户设置掩盖打包错误。更新下载地址/hash 时看 `packages/custom/update.sh` 和 `wiki/Package-Updates.md`；检查写入与失败恢复语义，普通诊断使用只读检查，不运行批量升级。

应用测试优先使用独立临时 profile，限定时长，仅关闭本次启动的进程。确认无新增 GL 加载错误，并核对硬件渲染状态；最终用户的真实工作区仍需复测切换、输入和滚动。

## 性能与能耗诊断

先记录具体应用、卡顿动作、会话、供电状态；检查 `/proc/pressure/*`、`free`、`swapon --show`、`vmstat` 的时间序列与进程数据。沙箱内只看得到少量进程时不能据此判断宿主空闲。

切回窗口卡顿：关联切换时的换入/主缺页、渲染线程/GPU 进程、扩展宿主与应用日志。swap 非零是线索，不是结论；zram 逻辑容量也不是实际预留 RAM。

整机检查：PPD 档位、intel_pstate/EPP/睿频、thermald、温度与热降频计数增量、MGLRU、zram/zswap、GPU 驱动、磁盘余量/TRIM、容器和定时维护任务。电池放电功率是整机瞬时值，不能当 CPU 封装功耗或优化收益。

先消除软件渲染等无效工作。再在相同亮度、供电、工作负载下对比延迟、CPU 时间和功耗；SCX/EEVDF、回收参数、电源策略一次只改一个变量。不要声称现有默认值或某个调度器“必然最优”“无风险”。需要进一步测量但未完成时明确留下可复现步骤。

性能配置的设计说明见 [性能说明](../../wiki/Xiaomi-Book-Air13-Performance.md)。问题与待验证项放根目录 `TODO.md`；验证后的可复用方法另写 `wiki/` 经验文档，不在本技能记录 bug 现状或阶段进度。
