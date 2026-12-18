<div align="center">
  <img src="https://raw.githubusercontent.com/NixOS/nixos-artwork/master/logo/nix-snowflake-colours.svg" alt="NixOS Logo" width="100px" />
  <h1>ZiYyun's NixOS Configuration</h1>
  <a href="https://github.com/catppuccin/catppuccin">
    <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/palette/macchiato.png" alt="Catppuccin Macchiato Palette" width="600px" />
  </a>
</div>

<p align="center">
  基于 Nix Flakes、Lix 与 Home Manager 的多主机可复现 NixOS 桌面与嵌入式开发环境配置
</p>

<p align="center">
  <strong>简体中文</strong> · <a href="README.en.md">English</a> · <a href="README.ja.md">日本語</a>
</p>

<div align="center">
  <a href="https://github.com/ZiYyyun/ZiYyun-NixOSConfiguration/stargazers">
    <img src="https://img.shields.io/github/stars/ZiYyyun/ZiYyun-NixOSConfiguration?color=F5BDE6&labelColor=303446&style=for-the-badge&logo=starship&logoColor=F5BDE6" alt="GitHub Stars">
  </a>
  <a href="https://github.com/ZiYyyun/ZiYyun-NixOSConfiguration">
    <img src="https://img.shields.io/github/repo-size/ZiYyyun/ZiYyun-NixOSConfiguration?color=C6A0F6&labelColor=303446&style=for-the-badge&logo=github&logoColor=C6A0F6" alt="Repo Size">
  </a>
  <a href="https://nixos.org">
    <img src="https://img.shields.io/badge/NixOS-26.05-91D7E3?style=for-the-badge&logo=nixos&logoColor=white&label=NixOS&labelColor=303446" alt="NixOS 26.05">
  </a>
  <a href="https://lix.systems">
    <img src="https://img.shields.io/badge/Lix-Flakes-89B4FA?style=for-the-badge&logo=nixos&logoColor=89B4FA&labelColor=303446" alt="Lix + Flakes">
  </a>
  <a href="https://github.com/nix-community/home-manager">
    <img src="https://img.shields.io/badge/Home_Manager-26.05-A6E3A1?style=for-the-badge&labelColor=303446" alt="Home Manager 26.05">
  </a>
  <a href="https://github.com/ZiYyyun/ZiYyun-NixOSConfiguration/commits/main">
    <img src="https://img.shields.io/github/last-commit/ZiYyyun/ZiYyun-NixOSConfiguration?color=FAB387&labelColor=303446&style=for-the-badge&logo=git&logoColor=FAB387" alt="Last Commit">
  </a>
</div>

<p align="center">
  <a href="#主机矩阵">主机矩阵</a> ·
  <a href="#快速开始与部署">快速开始</a> ·
  <a href="#核心技术栈">核心技术栈</a> ·
  <a href="#开发与嵌入式环境">开发工具链</a> ·
  <a href="#仓库目录结构">目录结构</a> ·
  <a href="#进阶说明与专题参考">进阶参考</a> ·
  <a href="#文档与专题索引">Wiki 索引</a>
</p>

---

## 视觉与壁纸预览

仓库统一采用 **Catppuccin Mocha / Macchiato** 视觉基调（WezTerm、Starship、btop、Yakuake、Nixvim 全线统一），配套壁纸与登录主题资源均保存在仓库内：

<table>
  <tr>
    <td align="center" width="50%">
      <img src="wallpaper/wallpaperMain_light.jpg" alt="Main Light Wallpaper" />
      <br />
      <sub><b>主桌面壁纸（浅色）</b> · <code>wallpaper/wallpaperMain_light.jpg</code></sub>
    </td>
    <td align="center" width="50%">
      <img src="wallpaper/wallpaper3_dark.jpg" alt="Dark Wallpaper" />
      <br />
      <sub><b>暗色桌面壁纸</b> · <code>wallpaper/wallpaper3_dark.jpg</code></sub>
    </td>
  </tr>
</table>

<details>
<summary>查看更多视觉素材（登录壁纸 & KDE 桌面布局参考图）</summary>

<table>
  <tr>
    <td align="center" width="50%">
      <img src="wallpaper/login.jpg" alt="Login Wallpaper" />
      <br />
      <sub><b>锁屏 / 登录壁纸</b> · <code>wallpaper/login.jpg</code></sub>
    </td>
    <td align="center" width="50%">
      <img src="dotfiles/kde/wallpapers/ZiYyun_KDE_DesktopShort.png" alt="KDE Layout Reference" />
      <br />
      <sub><b>KDE Plasma 6 面板与 Dock 布局参考</b> · <code>dotfiles/kde/wallpapers/ZiYyun_KDE_DesktopShort.png</code></sub>
    </td>
  </tr>
</table>

</details>

---

## 主机矩阵

本仓库通过 [flake.nix](flake.nix) 导出 **7 台物理/桌面主机配置**，均共享 `configuration.nix`、`modules/system`、`packages/system` 与 `ziyun` 的 Home Manager 配置：

| Flake 输出 | 设备型号 / 定位 | 引导与磁盘布局 | 桌面会话 | 硬件栈与特色服务 | 入口文件 |
| --- | --- | --- | --- | --- | --- |
| **`nec-m720q`** ✨ | **NEC PC-MKL31CZG3**（联想 ThinkCentre M720q Tiny 同平台，i3-8100T / UHD 630 / 16 GiB） | **UEFI**（`systemd-boot`）· `by-label/boot` + `by-label/nixos`（均 `mkDefault`） | KDE Plasma 6 + Niri（SDDM 2560×1440 缩放） | `common/cpu/intel/coffee-lake` + `common-pc` + `common-pc-ssd` + 增量 `nec-m720q.nix`（蓝牙、thermald、8 GiB zram、fwupd）+ Flatpak + WinBoat + WayDroid | [NEC-M720q](hosts/Dektop/NEC-M720q/default.nix) |
| `xiaomi-book-air13` | **小米 Book Air 13（2022）**（Alder Lake 翻转本，2880×1800） | **UEFI**（`systemd-boot`）· UUID 挂载 `/`, `/boot`, swap | **GNOME + Niri**（`gnome.nix` + `niri.nix`，SDDM 2K+ 缩放） | `xiaomi-book-air13.nix` + `xiaomi-book-air13-perf.nix`（`scx_lavd`、zram）+ Flatpak + WinBoat + WayDroid + Steam + CLion | [Xiaomi-Book-Air13](hosts/Laptop/Xiaomi-Book-Air13/default.nix) |
| `p14s` | **ThinkPad P14s Gen 5 Intel** | **UEFI**（`systemd-boot`）· UUID 挂载（`mkDefault`） | KDE Plasma 6 + Niri | `lenovo-thinkpad-p14s-intel-gen5` + `thinkpad.nix` + `nvidia.nix`（PRIME/RTD3）+ `fprintd` + Flatpak + WinBoat + WayDroid | [ThinkPad-P14s](hosts/Laptop/ThinkPad-P14s/default.nix) |
| `x270` | **ThinkPad X270** | **Legacy BIOS**（GRUB `/dev/sda`）· 根分区 `/dev/sda2` | KDE Plasma 6 + Niri | `lenovo-thinkpad-x270` + `thinkpad.nix` + `thinkpad-legacy.nix`（`thinkfan`、`acpi_osi=Linux`）+ Flatpak | [ThinkPad-x270](hosts/Laptop/ThinkPad-x270/default.nix) |
| `x230` | **ThinkPad X230i** | **Legacy BIOS**（GRUB `/dev/sdb`）· UUID 挂载根与 swap（保留 `系统` NTFS 盘） | KDE Plasma 6 + Niri | `lenovo-thinkpad-x230` + `thinkpad.nix` + `thinkpad-legacy.nix` + Flatpak | [ThinkPad-x230i](hosts/Laptop/ThinkPad-x230i/default.nix) |
| `desktop-default` | **通用台式机（UEFI）** | **UEFI**（`systemd-boot`）· 根分区 `/dev/nvme0n1p2` | KDE Plasma 6 + Niri | `common-pc` + `common-pc-ssd` + Flatpak | [desktop-default](hosts/Dektop/desktop-default/default.nix) |
| `niri-default` | **通用台式机（Legacy）** | **Legacy BIOS**（GRUB `/dev/sda`）· 根分区 `/dev/sda1` | KDE Plasma 6 + Niri | 无额外硬件 profile，含 Flatpak | [niri-default](hosts/Dektop/niri-default/default.nix) |

> [!NOTE]
> - 除 `xiaomi-book-air13` 单独使用 GNOME + Niri（[gnome.nix](modules/system/desktop/gnome.nix) + [niri.nix](modules/system/desktop/niri.nix)）外，其余图形主机均导入 [workstation.nix](modules/system/desktop/workstation.nix)（KDE Plasma 6 + Niri）。`noctalia.nix` 因上游 flake 存在 `dirtyShortRev` 问题暂时注释禁用。
> - 硬件专属参数与磁盘配置严格放在 `hosts/` 与 `modules/system/hardware/`，不污染公共基础层；引导方式显式选择 [uefi.nix](hosts/common/boot/uefi.nix) 或 [legacy.nix](hosts/common/boot/legacy.nix)。

---



## 文档与专题索引

| 文档 | 内容说明 |
| --- | --- |
| [agent.md](agent.md) | 仓库协作约定、配置边界与验证规范 |
| [skill.md](skill.md) / [SKILL.md](skills/nixos-maintenance/SKILL.md) | 仓库内 NixOS 维护与性能/打包工作流技能 |
| [TODO.md](TODO.md) | 当前待办事项、待验证任务与自动更新改进项 |
| [wiki/Host-Switching.md](wiki/Host-Switching.md) | 多主机切换、测试与硬件 Profile 说明 |
| [wiki/Package-Updates.md](wiki/Package-Updates.md) | 自定义软件包版本探测与更新手册 |
| [wiki/Electron-GL-Runtime.md](wiki/Electron-GL-Runtime.md) | 自打包 Electron 应用 GL 运行时依赖排障与验证方法 |
| [wiki/Dev-Programming-Toolchains.md](wiki/Dev-Programming-Toolchains.md) | 通用编程语言 `devShell` 使用说明 |
| [wiki/Dev-Embedded-Toolchains.md](wiki/Dev-Embedded-Toolchains.md) | 嵌入式 MCU / SoC `devShell` 与烧录工具说明 |
| [wiki/Xiaomi-Book-Air13-Performance.md](wiki/Xiaomi-Book-Air13-Performance.md) | 小米 Book Air 13 性能调优、zram 与 `scx_lavd` 说明 |
| [wiki/xiaomi-book-air13-linux-hardware-research.md](wiki/xiaomi-book-air13-linux-hardware-research.md) | 小米 Book Air 13 Linux 硬件调研档案 |
| [packages/custom/winapps/README.md](packages/custom/winapps/README.md) | Wine 打包的局域网 Windows 应用说明 |



---

## 快速开始与部署

### 日常构建与切换

在仓库根目录执行（以 `nec-m720q` 或目标主机名替换 `<host>`）：

```bash
# 1. 仅构建系统闭包，不激活（适合提前验证与拉取缓存）
nix build .#nixosConfigurations.<host>.config.system.build.toplevel

# 2. 临时切换测试（不写入默认启动项，重启即可回退）
sudo nixos-rebuild test --flake .#<host>

# 3. 正式切换并写入启动项
sudo nixos-rebuild switch --flake .#<host>
```

> [!TIP]
> 在 Git 托管的 Flake 中，未跟踪的新 `.nix` 文件会被 Nix 忽略。新增主机或模块文件后请先执行 `git add` 暂存，或临时使用 `path:.#<host>` 进行测试。

### NEC M720q（`nec-m720q`）全新 UEFI 安装指南

由于原机 256 GB NVMe（Maxio `1e4b:1001`）原 Windows `C:` 分区仅余 ~10.35 GiB、ESP 仅 100 MiB，[hosts/Dektop/NEC-M720q/hardware-configuration.nix](hosts/Dektop/NEC-M720q/hardware-configuration.nix) 默认采用**整盘/新盘单独安装 NixOS** 的标签挂载方案（均带 `lib.mkDefault`）：

1. **进 BIOS 确认**：开启 `UEFI` 引导（关闭 Secure Boot 即可直接加载未签名模块），并在需要使用 WinBoat / KVM 时确认开启 `VT-x` 与 `VT-d`。
2. **GPT 分区与打标**（注意 FAT32 卷标区分大小写，`/dev/disk/by-label/boot` 需小写 `boot`；建议 ESP ≥ 512 MiB）：

   ```bash
   parted /dev/nvme0n1 -- mklabel gpt
   parted /dev/nvme0n1 -- mkpart ESP fat32 1MiB 512MiB
   parted /dev/nvme0n1 -- set 1 esp on
   parted /dev/nvme0n1 -- mkpart primary ext4 512MiB 100%

   mkfs.fat -F 32 -n boot /dev/nvme0n1p1
   mkfs.ext4 -L nixos /dev/nvme0n1p2
   ```

3. **挂载并安装**：

   ```bash
   mount /dev/disk/by-label/nixos /mnt
   mkdir -p /mnt/boot
   mount -o umask=077 /dev/disk/by-label/boot /mnt/boot

   nixos-install --flake .#nec-m720q
   ```

> 如使用 Calamares 图形安装器或保留多分区布局，安装后运行 `lsblk -f` 查看实际 UUID，替换 `hosts/Dektop/NEC-M720q/hardware-configuration.nix` 中 `/` 与 `/boot` 的 `device` 即可。本主机未配置磁盘 `swapDevices`（由 `zramSwap` 提供 8 GiB zstd 压缩交换空间），避免无独立 swap 分区时开机超时。

---

## 核心技术栈

| 领域 | 当前配置状态 |
| --- | --- |
| **Nix / Flakes** | 启用 `nix-command` 与 `flakes`，使用 nixpkgs 提供的 **Lix**（`nix.package = pkgs.lix`），主仓库锁定 `nixos-26.05` 分支 |
| **二进制缓存** | 优先使用国内镜像（SJTU → TUNA → USTC），官方 `cache.nixos.org` 兜底 |
| **用户与本地化** | 普通用户 `ziyun`（`wheel`、`networkmanager`、`dialout` 组），中文环境 `zh_CN.UTF-8`，时区 `Asia/Shanghai`，XKB 布局 `cn` |
| **网络与通信** | NetworkManager、OpenSSH；防火墙放行飞秋（2425 TCP/UDP）与红蜘蛛教师端（1688 TCP / 1688-1691 UDP） |
| **音频与打印** | PipeWire（ALSA / 32-bit ALSA / PulseAudio 兼容 / RTKit），CUPS 打印服务 |
| **桌面会话** | 共享 SDDM（`pixel_sakura` 动态主题 + `oreo_purple_cursors`）；Plasma 6（含 QML applet 补齐 overlay）+ Niri；小米翻转本使用 GNOME + Niri |
| **中文输入法** | Fcitx5 + Rime + `qt6Packages.fcitx5-chinese-addons`，配置 `environment.d` 以适配 Wayland 桌面；GNOME 额外集成 `kimpanel` 候选窗扩展 |
| **字体方案** | 西文 `Nunito` + 中文 `MiSans`（自打包）/ `Noto CJK SC` + 等宽 `JetBrainsMono Nerd Font` + `corefonts` + Windows 办公字体（同步至 `~/.local/share/fonts` 供 Flatpak 读取） |
| **浏览器与书签** | Firefox + Microsoft Edge；Edge 通过受管策略声明式安装扩展，书签使用 `edge-export-bookmarks` / `edge-import-bookmarks` 同步，http/https 默认处理器锁定 Edge |
| **终端与编辑器** | **WezTerm** + Starship（Catppuccin Powerline）+ fastfetch + btop + Yakuake + **Nixvim**（Catppuccin Mocha / Treesitter / Telescope / Lualine / Which-key / Yazi） |
| **软件商店与 Flatpak** | `nix-flatpak`（**USTC** Flathub 镜像，按 `daily` / `dev` / `office` 拆分清单）+ 如意玲珑（Linyaps）+ Warehouse / Discover / GNOME Software / `nix-search-tv` |
| **开发与 AI 工具** | Neovim、VS Code、IntelliJ IDEA、Android Studio、Eclipse Embedded CDT、Code::Blocks、MySQL 8.4 LTS（`127.0.0.1:3306`）、Docker & Podman、TRAE CN、CodeBuddy、Qoder、DeepSeek Harness 等 |
| **跨平台兼容层** | **WinBoat**（Docker + KVM/libvirt 运行 Windows 容器，支持主机：`p14s`、`xiaomi-book-air13`、`nec-m720q`）；**WayDroid**（全声明式清华镜像 GAPPS + `libndk`）；**WinApps**（Wine 打包飞秋、红蜘蛛、Luatools） |
| **自动更新** | `custom-update-rebuild` 在 `nixos-rebuild switch` 求值前用 `update.sh --bump --all --verify` 更新自打包配方（失败即中止，不自动提交推送）；`system.autoUpgrade` 每周拉取 TUNA `nixpkgs` 镜像重建系统（不自动重启） |

---

## Flake 输入说明

| Input | 用途与来源说明 |
| --- | --- |
| `nixpkgs` | 主软件源，指向 TUNA Git 镜像 `nixos-26.05` 分支（保留完整 git 语义与 `narHash`，切勿换用会被重打包的 channel tarball） |
| `nixpkgs-unstable` | 补充不稳定分支个别桌面应用（如 `chatgpt` Linux 预览版），通过 `codeload.github.com` 固定 commit tarball |
| `home-manager` | Home Manager `26.05`（`follows = "nixpkgs"`） |
| `nix-flatpak` | 声明式 Flatpak 仓库与包管理 |
| `nixos-hardware` | 官方硬件 profile 集合（ThinkPad 系列、通用 Intel/PC/SSD） |
| `vscode-server` | `nixos-vscode-server` Home Manager 模块（`enableFHS` 支持原生扩展） |
| `noctalia` | Noctalia Shell NixOS 模块（当前暂在 `workstation.nix` 注释停用） |
| `nixvim` | 基于 Flake 的 Neovim 配置框架 |
| `nixpkgs-esp` / `nixpkgs-esp-dev` | ESP-IDF 独立 25.11 依赖源（因 ESP-IDF 依赖 26.05 已移除的 `python310`） |
| `flake-parts` / `nixpkgs-lib` / `systems` / `flake-utils` | 传递依赖锁定 |

> 网络说明：除 `nixpkgs` 走 TUNA Git 镜像直连外，其余 GitHub 输入在 [flake.nix](flake.nix) 中均锁定至 `codeload.github.com` 特定 commit tarball，避免 `github.com` 302 跳转在代理环境下不稳定；仅在执行 `nix flake update <name>` 时按需更新。

---

## 开发与嵌入式环境

重型语言工具链与嵌入式烧录/交叉编译 SDK **不进入全局系统闭包**，统一按 Flake `devShell` 按需加载（已集成 `direnv` + `nix-direnv`）：

### 编程语言开发环境

```bash
nix develop            # 默认 C / C++ 环境（等价于 .#c / .#cpp / .#c-cpp，含 clangd / cmake / pthread / libmodbus / paho-mqtt）
nix develop .#rust     # Rust 工具链
nix develop .#python   # Python 工具链
nix develop .#node     # Node.js 工具链
nix develop .#go       # Go 工具链
nix develop .#java     # Java 工具链
nix develop .#dotnet   # .NET 工具链
nix develop .#lua      # Lua + C 工具链（供 LuatOS 脚本与原生模块）
```

### 嵌入式 MCU / SoC 开发环境

```bash
nix develop .#stm        # STM32（gcc-arm-none-eabi / openocd / stm32flash 等）
nix develop .#esp        # ESP32 全系列（基于 25.11 nixpkgs-esp-dev，含 idf.py / esptool / espflash / platformio）
nix develop .#nordic     # Nordic nRF 工具链（已接受 SEGGER J-Link 许可）
nix develop .#segger     # SEGGER J-Link 调试工具
nix develop .#luatos     # 合宙 LuatOS（Air101 / Air103 / ESP32C3 / Air32F103 等）
nix develop .#jieli      # 杰理 AC69 / AC79 蓝牙音频 SoC（需配套 /opt/jieli SDK）
nix develop .#arm32      # ARM32 Linux SoC / i.MX6ULL 交叉编译环境
nix develop .#arm64      # ARM64 Linux SoC 交叉编译环境
nix develop .#allwinner  # 全志平台交叉编译与刷机工具
nix develop .#rockchip   # 瑞芯微平台交叉编译与刷机工具
```

> [!TIP]
> 在项目 `.envrc` 中写入 `use flake <仓库路径>#esp`（或 `#c`），Home Manager 已集成的 `direnv` 会自动为终端与 VS Code `clangd` 注入完整环境变量。如需一次性带环境启动 IDE，可执行 `nix develop .#c --command code .`。由于 Keil MDK/C51 安装程序在 Wine 下存在兼容阻塞，仓库故意不打包 Keil，51 单片机推荐使用 `sdcc` + `stcflash`，STM32 使用 `.#arm32` + CMake/Makefile。

---

## 仓库目录结构

```text
.
├── flake.nix                   # Flake 入口：输入锁定、主机输出、devShells、customPackages
├── flake.lock                  # 锁定文件
├── configuration.nix           # 全机共享系统基础配置（Nix/Lix、字体、音频、语言、autoUpgrade 等）
├── hosts/
│   ├── common/
│   │   ├── boot/{legacy,uefi}.nix        # GRUB (BIOS) / systemd-boot (UEFI) 显式选择
│   │   └── hardware-configuration.nix    # 通用基础内核模块与配置保留策略
│   ├── Dektop/
│   │   ├── NEC-M720q/                    # ✨ NEC PC-MKL31CZG3 (M720q) 主机配置
│   │   ├── desktop-default/              # 通用台式机 (UEFI)
│   │   └── niri-default/                 # 通用台式机 (Legacy BIOS)
│   └── Laptop/
│       ├── ThinkPad-P14s/                # ThinkPad P14s Gen5 + nvidia.nix
│       ├── ThinkPad-x230i/               # ThinkPad X230i (Legacy + UUID)
│       ├── ThinkPad-x270/                # ThinkPad X270
│       └── Xiaomi-Book-Air13/            # 小米 Book Air 13 (GNOME + Niri)
├── modules/
│   ├── system/
│   │   ├── desktop/                      # workstation.nix、kde.nix、gnome.nix、niri.nix、noctalia.nix
│   │   ├── hardware/                     # nec-m720q.nix、xiaomi-book-air13(-perf).nix、thinkpad(-legacy).nix
│   │   └── services/                     # dbus、edge、input-method、linyaps、mysql、sddm、flatpak、winboat、waydroid、fprintd、custom-update-rebuild
│   └── home/
│       ├── accounts/                     # Git 身份配置
│       ├── programs/                     # nixvim、starship、wezterm/btop/yakuake、fastfetch、edge、thunderbird、vscode-server、antigravity-backend 等
│       └── config-files/                 # fcitx5、fonts、kde、libreoffice、niri、noctalia、qtcreator、user-dirs、wezterm
├── packages/
│   ├── system/                           # base.nix、apps.nix、development.nix、flatpak/{daily,dev,office}.nix
│   ├── home/                             # apps.nix（用户级 GUI/自打包应用）
│   └── custom/                           # 自打包定义（dist/、binary/、source/、winapps/、update.sh、update.py）
├── dotfiles/                             # edge/、kde/、niri/、noctalia/、wezterm/
├── dev_toolchains/                       # compilers/、embedded/、libs/
├── shells/                               # 辅助脚本（waydroid-init.sh、jieli-*.sh、luatos-hook.sh、packet-tracer-fetch.py）
├── wallpaper/                            # 桌面与登录壁纸素材
├── skills/                               # 仓库内 Agent 维护技能（nixos-maintenance）
├── wiki/                                 # 专题经验与研究文档
└── TODO.md                               # 待办事项与待验证清单
```

---

## 进阶说明与专题参考

<details>
<summary>1. 中文输入法架构（Fcitx5 + Rime）与排障</summary>

所有系统级输入法配置集中于 [modules/system/services/input-method.nix](modules/system/services/input-method.nix)，GNOME 专属扩展位于 [modules/system/desktop/gnome.nix](modules/system/desktop/gnome.nix)，快捷键习惯位于 [modules/home/config-files/fcitx5.nix](modules/home/config-files/fcitx5.nix)：

- **框架与插件**：`i18n.inputMethod` 启用 `fcitx5`，搭配 `fcitx5-rime` 与 `qt6Packages.fcitx5-chinese-addons`（Plasma 6 / GNOME 下必须使用 Qt6 变体才能正确加载拼音引擎与候选界面）。前端同时安装 `fcitx5-gtk`、`qt6Packages.fcitx5-qt` 与 `qt6Packages.fcitx5-configtool`。
- **环境变量双写**：`GTK_IM_MODULE`、`QT_IM_MODULE`、`XMODIFIERS`、`SDL_IM_MODULE`、`GLFW_IM_MODULE` 同时写入 `environment.sessionVariables` 与 `/etc/environment.d/90-fcitx5.conf`，确保 Wayland 下由 `systemd --user` 拉起的应用也能读到输入法环境变量。
- **不自建 systemd 用户单元**：避免与 KDE KWin Wayland（`InputMethod`）或 GNOME autostart 抢占 `org.fcitx.Fcitx5` DBus 名称。
- **GNOME 候选窗**：需启用 `kimpanel@kde.org`（系统 GSettings + 用户 dconf 双重固化），配合 `appindicator` 显示托盘图标。
- **Windows 习惯按键**：支持单按 `Shift` / `Ctrl+Space` 切换中英文，`Ctrl+Shift` 轮换输入法，`Super+V` 呼出剪贴板历史；Rime 词库与方案保存在 `~/.local/share/fcitx5/rime/`，修改后执行 `fcitx5-remote -r` 即刻生效；遇到单应用无法输入时优先运行 `fcitx5-diagnose` 检查。

</details>

<details>
<summary>2. Dotfiles 同步策略、Nixvim 与 Home Manager 说明</summary>

- **直链热更新（`mkOutOfStoreSymlink`）**：`dotfiles/niri/config.kdl`、`dotfiles/wezterm/wezterm.lua` 直接软链到 `~/.config`，修改仓库文件立即生效，无需 rebuild。
- **Activation 覆盖/增量合并（防原子替换冲突）**：
  - **KDE**（[kde.nix](modules/home/config-files/kde.nix)）、**btop**（[terminal.nix](modules/home/programs/terminal.nix)）：采用 activation 写入，避免程序保存配置时的“临时文件 + 重命名”破坏软链并导致下次 switch 报错。
  - **Noctalia**（[noctalia.nix](modules/home/config-files/noctalia.nix)）：采用 activation 拷贝 `settings.toml` 与壁纸到 `~/.local/state/noctalia/` 及 `~/Pictures/Wallpapers/`，确保面板可写。
  - **LibreOffice / Qt Creator**（[libreoffice.nix](modules/home/config-files/libreoffice.nix)、[qtcreator.nix](modules/home/config-files/qtcreator.nix)）：按键值增量合并，保留运行期状态（如最近打开文件）。
  - **Edge 书签**：运行 `edge-export-bookmarks` / `edge-import-bookmarks` 同步（执行前需先退出 Edge/PWA）。
  - **Antigravity 后端**：[antigravity-backend.nix](modules/home/programs/antigravity-backend.nix) 自动部署已 patchelf 的 `agy` 可写副本，并为 IDE 注入读取 GNOME 系统代理的 wrapper。
- **Nixvim 快捷键**：默认编辑器设为 `nvim`（带 `vi`/`vim` 别名），`Space` 为 Leader 键，内置 Treesitter、Telescope（`<leader>ff` 找文件、`<leader>fg` 全文检索）、Lualine、Which-key 与 Yazi（`<leader>e`）。

</details>

<details>
<summary>3. 自定义打包（packages/custom）、WebApps、WinBoat、WayDroid 与 WinApps</summary>

- **自打包结构**：`packages/custom/` 下分 `dist/`（`.deb`/上游发行包解包，如 `trae-code`、`codebuddy`、`qwen`、`qoder`、`flex-movie`、`cc-switch`、`cisco-packet-tracer`、`webapps`）、`binary/`（`qoder-cli`、`qoder-wake`）、`source/`（`deepseek-harness`、`antigravity-backend`、`misans`、`windows-office-fonts`、`yakuake-skins`、`luatos-tools`、`plasmoid-onlyrics`）及 `winapps/`（Wine 打包的 `feiq` 飞秋、`redspider-student` 红蜘蛛学生端、`luatools`）。
- **Edge PWA 桌面应用**：[webapps](packages/custom/dist/webapps/default.nix) 将豆包、千问、DeepSeek、抖音、快手、哔哩哔哩以 Edge `--app` 模式封装为独立窗口类与桌面入口，共享主 Edge 登录态且任务栏图标独立。
- **WinBoat（Windows 容器）**：由 [winboat.nix](modules/system/services/winboat.nix) 启用 Docker 与 KVM/libvirt（并将 `ziyun` 加入 `docker`/`kvm`/`libvirtd` 组），通过 overlay 清除从 Electron IDE 派生终端时泄漏的环境变量，Windows 虚拟机磁盘与容器由 WinBoat GUI 管理（注意备份 `~/.winboat` 与 Docker 卷）。
- **WayDroid（全声明式 GAPPS）**：由 [waydroid.nix](modules/system/services/waydroid.nix) 从清华 `archlinuxcn` 镜像预取 GAPPS 镜像并注入 `/usr/share/waydroid-extra/images/`，开机由 `waydroid-init.service` 幂等完成初始化、`libndk`（ARM→x86 翻译）、`multi_windows=true` 桌面窗口集成及硬件 Vulkan whiteout（防止部分 ARM 应用崩溃）。日常在 Wayland 会话下运行：

  ```bash
  waydroid session start &
  waydroid show-full-ui
  ```

- **Flatpak**：通过 [flatpak.nix](modules/system/services/flatpak.nix) 接入 **USTC** Flathub 镜像，应用列表拆分为 `daily.nix`、`dev.nix`、`office.nix`；已禁用激活期自动更新（`update.onActivation = false`）。

</details>

<details>
<summary>4. 自动更新机制与镜像维护</summary>

- **切换前更新自打包配方（`custom-update-rebuild`）**：[custom-update-rebuild.nix](modules/system/services/custom-update-rebuild.nix) 用同名 wrapper 拦截 `nixos-rebuild`，在求值前以普通用户执行 `packages/custom/update.sh --bump --all --verify`（探测上游版本、预取 SRI hash、`nix build` 验证），失败即中止 switch；不再有定时任务，也不会自动提交/推送。手动命令示例：

  ```bash
  packages/custom/update.sh                         # 检查可更新包
  packages/custom/update.sh --bump codebuddy        # 升级单个自动探测包
  packages/custom/update.sh --bump trae-code <ver>  # 手动指定版本号升级
  sudo nixos-rebuild switch --flake .#<host>                       # 先更新配方再 switch
  sudo nixos-rebuild switch --flake .#<host> --skip-custom-updates # 离线时跳过更新
  ```

  在主机配置中设置 `programs.custom-update-rebuild.enable = false;` 可按需关闭（目前仅 Xiaomi 主机启用）。
- **每周系统自动升级（`system.autoUpgrade`）**：[configuration.nix](configuration.nix) 每周自动执行 `--update-input nixpkgs` 并重建系统（`allowReboot = false`，仅更新来自 TUNA Git 镜像的 `nixpkgs`，其余锁定输入保持不变）。

  ```bash
  sudo systemctl start nixos-upgrade.service
  journalctl -u nixos-upgrade
  ```

- **手动更新单个输入**：

  ```bash
  nix flake update nixpkgs        # 直连 TUNA Git 镜像
  nix flake update home-manager   # 需确保当前网络可访问 codeload.github.com
  ```

</details>

---

<div align="center">
  <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/footers/gray0_ctp_on_line.svg" alt="Catppuccin Footer" />
  <br />
  <sub>Maintained by <a href="https://github.com/ZiYyyun">ZiYyun</a> · NixOS 26.05 + Lix + Catppuccin Mocha</sub>
</div>
