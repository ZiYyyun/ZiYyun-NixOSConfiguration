# Package Updates — 软件包更新手册

本仓库的更新分四层，各有各的入口：

| 层 | 内容 | 更新入口 |
|---|---|---|
| Flake 输入 | nixpkgs、home-manager 等 | `nix flake update` |
| 自定义包 | `packages/custom/` 下的 trae-code、flex-movie 等 | `packages/custom/update.sh` |
| Flatpak 应用 | `packages/system/flatpak/` 清单里的应用 | `flatpak update` |
| 系统本体 | 上述全部 + NixOS 模块 | `nixos-rebuild switch` |

---

## 1. 日常一键更新（推荐流程）

```bash
cd ~/Documents/GitHub/ZiYyun-NixOSConfiguration

# ① 更新 flake.lock 里的 nixpkgs（走 TUNA git 镜像）
nix flake update nixpkgs

# ② 检查自定义包有哪些可更新
bash packages/custom/update.sh --check

# ③ 已安装包装入口时，步骤⑤会批量更新自定义包；首次安装前可手动执行
# bash packages/custom/update.sh --bump --all --verify

# ④ 更新 Flatpak 应用
flatpak update

# ⑤ 应用到系统
sudo nixos-rebuild switch --flake .#xiaomi-book-air13

# ⑥ 可选：清理旧代
sudo nix-collect-garbage -d
```

> 原生 `nixos-rebuild` 不更新版本；本机包装入口在 switch 前更新自定义配方。
> nixpkgs 和 Flatpak 的版本更新仍分别由①④负责。新文件（新建的 .nix）必须先 `git add`，否则
> flake 在纯求值模式下报 "No such file or directory"。

---

## 2. Flake 输入

### 2.1 nixpkgs（自动）

```bash
nix flake update nixpkgs
```

- 来源是 `git+https://mirrors.tuna.tsinghua.edu.cn/git/nixpkgs.git?ref=nixos-26.05`
  （见 [flake.nix](../flake.nix)），不经过 github.com。
- TUNA 偶尔抽风：先 `timeout 15 git ls-remote https://mirrors.tuna.tsinghua.edu.cn/git/nixpkgs.git HEAD`
  探活；超时就等会儿再试，不要换 channel tarball 镜像（重打包会
  导致 narHash 校验失败）。
- 只更新 nixpkgs 这一个输入；其余 github: 输入保持锁定
  （避免一次性重拉所有输入）。

### 2.2 nixpkgs-unstable / nixpkgs-esp 等（手动 rev bump）

这些输入直接取 github 的 tarball 并锁死在特定 rev（需代理）。升级流程：

```bash
# 查上游分支最新 commit
git ls-remote https://github.com/NixOS/nixpkgs.git refs/heads/nixos-unstable

# 把 flake.nix 对应 url 里的 <rev> 换成查到的值，然后
nix flake lock nixpkgs-unstable   # 只重锁这一个输入
```

### 2.3 每周定时自动更新（已配置）

[configuration.nix](../configuration.nix) 里的 `system.autoUpgrade`：

- 每周自动执行 `nix flake update nixpkgs` + `nixos-rebuild switch`
- 不自动重启（`allowReboot = false`），内核更新后自己挑时间 reboot
- 日志：`journalctl -u nixos-upgrade`

---

## 3. 自定义包：switch 前批量更新

本机启用 `programs.custom-update-rebuild` 后，常用命令保持不变：

```bash
sudo nixos-rebuild switch --flake .#xiaomi-book-air13
```

系统 PATH 中的包装入口先以 `ziyun` 身份运行更新，再调用原生 rebuild。更新发生在
求值之前，新版本进入同一次系统构建；不是 activation 脚本，也没有每日自动提交推送。
`flake.lock` 不会因此自动升级。

### 首次安装与离线恢复

第一次需要用现有原生命令 switch 安装包装入口；这一轮不会自动触发新钩子。
如果希望首次部署也更新，先手动运行下面的批量命令，再执行 switch。
安装完成后可以显式跳过联网更新，用当前锁定配方恢复系统：

```bash
sudo nixos-rebuild switch --flake .#xiaomi-book-air13 --skip-custom-updates
```

仅匹配配置的本地仓库路径和 `switch` 动作。其他仓库、远端 flake、build/test/boot、
`--rollback`、`--store-path` 和帮助命令交给原生 rebuild。
必须使用 `--flake <本地仓库>#<主机>`；未带 `--flake` 的原生默认寻址不被劫持。
直接调用 Nix store 内的原生 rebuild 或其他工具（如 nh）不会经过此包装入口。

### 手动检查与批量更新

```bash
bash packages/custom/update.sh --check
bash packages/custom/update.sh --bump --all --verify
bash packages/custom/update.sh --bump trae-code 2.3.113839 --verify
```

所有写入始终构建验证，`--verify` 保留作兼容参数。工具来自本仓库锁定 nixpkgs；
无本机工具时脚本进入临时 `nix shell`，不会全局安装。

| 包 | 探测/更新方式 |
|---|---|
| qwen、cc-switch | 查询 GitHub latest；宿主 `curl`（自动使用 GNOME 系统代理）下载后 `nix store prefetch-file` 算 hash，再原子写入 version+hash |
| flex-movie | 官方 Tauri JSON 更新清单 |
| trae-code | 官方公开 Linux stable 清单（中国区 x64 deb），也可显式版本 |
| codebuddy | 上游 Makefile 的完整 version/build/hash |
| qoder-cn（兼容名字 qoder） | 固定 URL 下载 deb，读取 control 版本与真实 hash |

TRAE 从官网使用的公开 API 读取下载 URL，并核对版本元数据；从 URL 读取构建号（2.3.x），营销版本（3.x）仅用于展示。下载后验证 product.json 的 tronBuildVersion、平台与架构；deb control.Version 实际是 VS Code 版本，不能用于此校验。API 失败或清单不一致会明确失败并阻止 switch，不依赖本机日志或灰度更新接口。
Qoder 没有可靠版本清单，检查需要下载移动 URL 的 deb；不再用 HEAD 未变推断“最新”。
`--all` 指上表，其他包会列为未自动化，保留声明版本。dsh 的 npm lock 与依赖 hash、
厂商 CLI、Wine/静态资源需要各自的更新策略，不能仅改一个 version。

### 失败与并发语义

- 不自动 git add/commit/push，不覆盖已有修改的目标配方；无关配置可以保持 dirty。
- 每个包独立检查；失败恢复该包更新前的精确内容，继续检查其他包，最后返回失败。
- 任一真实失败都阻止后续 switch；成功包的配方保留供检查。提交/处理这些配方后重试，
  或显式跳过更新。更新器不会把构建成功等同于 GUI 功能验证。
- 更新锁阻止两个批量更新同时写入；包装入口另有 switch 锁阻止同一入口并行执行。
  不要在更新/构建期间手工编辑同一配方或另行运行不经过包装的更新命令。
- 每包预取、探测和构建有超时；构建限制为 2 个作业、每作业 2 核。

### 复用

模块已导出为 `nixosModules.custom-update-rebuild`。其他 flake 可导入并配置
`repository`、`user`、`command` 和 `runtimeInputs`；模块只负责命令生命周期，
不绑定这些厂商，也不要求使用本仓库的更新器。

社区方案选择与原理见 [Rebuild 前更新模块](Rebuild-Before-Switch-Updates.md)。

---

## 4. Flatpak 应用

清单（`packages/system/flatpak/*.nix`）只声明装什么；版本更新用：

```bash
flatpak update                # 全部
flatpak update com.valvesoftware.Steam   # 单个
flatpak remote-info flathub <app-id>     # 看某应用的远端最新版
```

> 坑：系统服务 `flatpak-managed-install.service` 是 oneshot + 无限重试，
> 清单里任何一个包下载卡死会阻塞后面所有包（详见 README Flatpak 章节）。
> 手动 `flatpak update` 不受它影响，卡住时优先手动更新。

---

## 5. Steam

Steam 是 nixpkgs 原生包（`programs.steam.enable`，见
[workstation.nix](../modules/system/desktop/workstation.nix)，模块自动配好
udev 规则和 32 位 GL）。客户端自身的更新不走上述任何机制——它在应用内
自更新（约 500MB/次），启动时先下载更新包才显示主窗口。国内直连下载慢
（数百 KB/s），看起来像"打不开"。

判断它是在更新还是真挂了：

```bash
pgrep -af steam | grep -E 'steam( |$)|child-update-ui'   # 有进程 = 在跑
tail -5 ~/.local/share/Steam/logs/bootstrap_log.txt
# 日志时间戳是 UTC（+8 = 本地时间）；"Downloading update" 行在增长 = 在下载
```

正在下载就不要动它，等它下完；彻底卡死（日志长时间不增长）再杀掉
重开（会断点续传）。

---

## 6. 常见问题

| 症状 | 处理 |
|---|---|
| `nix flake update` 卡住不动 | TUNA 抽风，见 2.1 探活；等恢复再试 |
| 新建的 .nix 文件报不存在 | dirty git tree 不含未跟踪文件，先 `git add` |
| narHash/hash mismatch | 别用 channel tarball 镜像；`nix store prefetch-file <url>` 拿真实哈希 |
| rebuild 后 GUI 没变化 | home-manager 部分需要重登录会话才完全生效 |
| 磁盘紧张 | `sudo nix-collect-garbage -d`（会删掉所有旧代，回滚菜单同时清空） |
