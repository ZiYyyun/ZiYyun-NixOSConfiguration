<div align="center">
  <img src="https://raw.githubusercontent.com/NixOS/nixos-artwork/master/logo/nix-snowflake-colours.svg" alt="NixOS Logo" width="100px" />
  <h1>ZiYyun's NixOS Configuration</h1>
  <a href="https://github.com/catppuccin/catppuccin">
    <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/palette/macchiato.png" alt="Catppuccin Macchiato Palette" width="600px" />
  </a>
</div>

<p align="center">
  Nix Flakes + Lix + Home Manager 多主机桌面与开发环境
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
  <a href="#主机">主机</a> ·
  <a href="#构建与切换">构建与切换</a> ·
  <a href="#配置索引">配置索引</a> ·
  <a href="#开发">开发</a> ·
  <a href="#运行期配置">运行期配置</a> ·
  <a href="#专题">专题</a>
</p>

---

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

Nix Flakes + Lix + Home Manager 多主机桌面与开发环境。中文用户 `ziyun`；具体版本、缓存与输入以 [flake.nix](flake.nix)、[configuration.nix](configuration.nix) 和锁文件为准。

## 主机

| flake 输出 | 设备 / 引导 | 入口 |
| --- | --- | --- |
| `xiaomi-book-air13` | 小米 Book Air 13，UEFI，GNOME + Niri | [Xiaomi](hosts/Laptop/Xiaomi-Book-Air13/default.nix) |
| `p14s` | ThinkPad P14s Gen5 Intel，UEFI | [P14s](hosts/Laptop/ThinkPad-P14s/default.nix) |
| `x270` | ThinkPad X270，BIOS | [X270](hosts/Laptop/ThinkPad-x270/default.nix) |
| `x230` | ThinkPad X230i，BIOS | [X230i](hosts/Laptop/ThinkPad-x230i/default.nix) |
| `nec-m720q` | NEC PC-MKL31CZG3 / M720q Tiny，UEFI | [M720q](hosts/Dektop/NEC-M720q/default.nix) |
| `desktop-default` | 通用台式机，UEFI | [入口](hosts/Dektop/desktop-default/default.nix) |
| `niri-default` | 通用台式机，BIOS | [入口](hosts/Dektop/niri-default/default.nix) |

除小米外均为 Plasma 6 + Niri；共享 SDDM，Noctalia 随 Niri 会话启动。硬件/磁盘专属设置不放公共层；部署前检查目标主机磁盘。

## 构建与切换

替换 `<host>` 后在仓库根执行：

```bash
nix build .#nixosConfigurations.<host>.config.system.build.toplevel
sudo nixos-rebuild test --flake .#<host>
sudo nixos-rebuild switch --flake .#<host>
sudo nixos-rebuild switch --rollback
```

Git flake 不含未跟踪文件：新增模块需针对性 `git add`，或用 `path:.#<host>` 测试。`test` 不更改默认启动项。小米安装更新包装入口后，`switch` 求值前批量更新已支持的自打包；首次安装需手动更新，离线用 `--skip-custom-updates`。详见 [更新手册](wiki/Package-Updates.md)。

新装 M720q 的 UEFI 标签布局与数据保护见 [主机部署](wiki/Host-Switching.md)。

## 配置索引

| 目录 | 职责 |
| --- | --- |
| `hosts/` | 主机 imports、引导和磁盘；`Dektop` 为现有目录拼写 |
| `modules/system/{desktop,hardware,services}` | 桌面、硬件、系统服务 |
| `modules/home/{programs,config-files,accounts}` | Home Manager |
| `packages/{system,home}` | 软件清单；Flatpak 清单在 `packages/system/flatpak` |
| `packages/custom/{dist,source,binary,winapps}` | 自打包；`default.nix` 注册，`update.sh` 更新入口 |
| `dev_toolchains/{compilers,embedded,libs}` | 按需语言/交叉编译工具链 |
| `dotfiles/`、`wallpaper/`、`shells/` | 配置素材、壁纸、辅助脚本 |

共享功能：NetworkManager/OpenSSH、PipeWire/CUPS、Fcitx5/Rime、Nunito/MiSans/Noto/JetBrainsMono、Edge/Firefox、WezTerm/Starship/Nixvim。Flatpak 使用 USTC；WinBoat/WayDroid/Steam 按主机导入，Wine 应用独立 prefix。上游输入保留锁定：nixpkgs 用 TUNA Git 镜像，其他固定 commit tarball；ESP 工具链另用 25.11 依赖。不要为网络故障换重打包的 channel tarball。

## 开发

```bash
nix develop                 # c / cpp / c-cpp 同一环境
nix develop .#rust          # 另有 python/node/go/java/dotnet/lua
nix develop .#stm           # 另有 esp/nordic/segger/luatos/jieli
nix develop .#arm32         # 另有 arm64/allwinner/rockchip
```

项目 `.envrc` 可写 `use flake <仓库路径>#c`；IDE 用 `nix develop .#c --command code .`。工具链按需进入 shell，不加入全局闭包。Keil 不打包，51 用 sdcc/stcflash，STM32 用 stm 工具链与项目构建配置。

## 运行期配置

- 输入法：系统 [input-method.nix](modules/system/services/input-method.nix)，GNOME kimpanel 在 [gnome.nix](modules/system/desktop/gnome.nix)。使用 Qt6 插件；环境同时覆盖登录与 systemd 用户应用，不另建争抢 D-Bus 的 fcitx5 服务。`fcitx5-diagnose` 排错，Rime 改后 `fcitx5-remote -r`。
- WezTerm 使用仓库直链；Niri 用 store 快照，修改需激活。KDE/btop 用 activation 避免原子保存破坏链接；Noctalia 仅首次初始化可写设置；LibreOffice/Qt Creator 增量合并。Edge 书签导入/导出前退出浏览器及 PWA。
- Nixvim：Space 为 Leader，`<leader>ff` 找文件、`fg` 检索、`e` 打开 Yazi。
- WinBoat 数据备份 `~/.winboat` 与 Docker 卷；WayDroid 在 Wayland 运行 `waydroid session start`、`waydroid show-full-ui`。Flatpak 不在 activation 自动更新。Wine 网络应用防火墙规则见 configuration.nix。

## 专题

| 文档 | 用途 |
| --- | --- |
| [agent.md](agent.md) / [skill.md](skill.md) | agent 约定与按需维护技能 |
| [TODO.md](TODO.md) | bug、进度、待验证项 |
| [主机部署](wiki/Host-Switching.md) | 硬件 profile、新装注意事项 |
| [更新手册](wiki/Package-Updates.md) / [包装模块](wiki/Rebuild-Before-Switch-Updates.md) | 更新范围与复用 |
| [Niri + Noctalia](wiki/Niri-Noctalia-Session.md) | 会话、配置和验证 |
| [Electron GL](wiki/Electron-GL-Runtime.md) / [桌面入口](wiki/Third-Party-Desktop-Integration.md) | 动态库、上游版本、Dock、VMware |
| [编程](wiki/Dev-Programming-Toolchains.md) / [嵌入式](wiki/Dev-Embedded-Toolchains.md) | devShell 使用与维护 |
| [小米性能](wiki/Xiaomi-Book-Air13-Performance.md) / [硬件调研](wiki/xiaomi-book-air13-linux-hardware-research.md) | 能耗与硬件方法 |
| [KDE](dotfiles/kde/README.md) / [WinApps](packages/custom/winapps/README.md) | 桌面布局与 Wine |

壁纸见 `wallpaper/`，KDE 布局预览见 `dotfiles/kde/wallpapers/`。

<div align="center">
  <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/footers/gray0_ctp_on_line.svg" alt="Catppuccin Footer" />
  <br />
  <sub>Maintained by <a href="https://github.com/ZiYyyun">ZiYyun</a> · NixOS 26.05 + Lix + Catppuccin Mocha</sub>
</div>
