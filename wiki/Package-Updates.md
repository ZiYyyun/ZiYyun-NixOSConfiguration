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
./packages/custom/update.sh --check

# ③ 全部自动升级并逐个构建验证（失败自动回退该包）
./packages/custom/update.sh --bump --all --verify

# ④ 更新 Flatpak 应用
flatpak update

# ⑤ 应用到系统
sudo nixos-rebuild switch --flake .#xiaomi-book-air13

# ⑥ 可选：清理旧代
sudo nix-collect-garbage -d
```

> `nixos-rebuild` 本身不联网更新任何包版本，它只按 lock 文件构建；
> 版本前进靠 ①③④。新文件（新建的 .nix）必须先 `git add`，否则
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
  （github.com 本网络不可达，动了就拉不下来）。

### 2.2 nixpkgs-unstable / nixpkgs-esp 等（手动 rev bump）

这些输入用 ghfast.top 代理的 GitHub tarball 锁死在特定 rev。升级流程：

```bash
# 通过代理查上游分支最新 commit
git ls-remote https://ghfast.top/https://github.com/NixOS/nixpkgs.git refs/heads/nixos-unstable

# 把 flake.nix 对应 url 里的 <rev> 换成查到的值，然后
nix flake lock nixpkgs-unstable   # 只重锁这一个输入
```

### 2.3 每周定时自动更新（已配置）

[configuration.nix](../configuration.nix) 里的 `system.autoUpgrade`：

- 每周自动执行 `nix flake update nixpkgs` + `nixos-rebuild switch`
- 不自动重启（`allowReboot = false`），内核更新后自己挑时间 reboot
- 日志：`journalctl -u nixos-upgrade`

---

## 3. 自定义包（update.sh）

脚本位置：[packages/custom/update.sh](../packages/custom/update.sh)

```bash
./packages/custom/update.sh                      # 检查全部，报告可更新项
./packages/custom/update.sh --bump flex-movie    # 升级单个（自动探测最新版）
./packages/custom/update.sh --bump --all         # 升级所有自动包
./packages/custom/update.sh --bump --all --verify  # 上述 + 逐个 nix build 验证，败则回退
./packages/custom/update.sh --bump trae-code 2.3.99999   # 手动指定版本
```

各包版本探测方式：

| 包 | 探测源 | 说明 |
|---|---|---|
| flex-movie | flex-download.pages.dev 清单 | 自动 |
| qwen | GitHub releases（直连 API） | 自动 |
| codebuddy | 上游 Makefile（走 ghfast.top） | 自动 |
| dsh | npm dist-tags | 自动 |
| dsh-plugins | GitHub main HEAD（走 ghfast.top） | 自动 |
| qoder | URL 无版本号，永远最新 | 需 `--bump qoder <版本>` |
| trae-code | 无机器可读清单 | 需 `--bump trae-code <版本>` |

bump 只改 `version`/`hash` 并用 `nix store prefetch-file` 取真实哈希；
建议总是带 `--verify`，构建不过会自动回退。

### trae-code 怎么确认有没有新版本

官网无版本清单，CDN 也没法枚举版本号——**最可靠的方法是看应用自己的
更新检查日志**（应用每次启动都会查询官方更新服务）：

```bash
grep -rhoaE 'latestVersion: [0-9.]+' \
  ~/.config/"Trae CN"/logs/*/main.log | tail -1
# 输出形如 latestVersion: 2.3.87416
```

CDN 直链验证（把查到的版本号填进去，200 = 可下载）：

```bash
curl -sI -o /dev/null -w '%{http_code}\n' \
  "https://lf-cdn.trae.com.cn/obj/trae-com-cn/pkg/app/releases/stable/<版本>/linux/TraeCode_CN-linux-x64.deb"
```

拿到新版本号后：

```bash
./packages/custom/update.sh --bump trae-code <版本>
```

> 教训（2026-10-01）：靠 HEAD 探测"猜测的版本号"（74000、74500…）会漏报——
> 真实构建号是不规则的（73737 → 87416），探测法探不出来。版本号以下载器/
> 应用日志为准。官方 changelog（www.trae.cn/changelog）显示的是 3.3.x 的
> appVersion，与 DEB 的构建号（2.3.xxxxx）是两套编号，不要混用。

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
