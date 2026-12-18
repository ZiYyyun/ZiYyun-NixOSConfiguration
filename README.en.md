<div align="center">
  <img src="https://raw.githubusercontent.com/NixOS/nixos-artwork/master/logo/nix-snowflake-colours.svg" alt="NixOS Logo" width="100px" />
  <h1>ZiYyun's NixOS Configuration</h1>
  <a href="https://github.com/catppuccin/catppuccin">
    <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/palette/macchiato.png" alt="Catppuccin Macchiato Palette" width="600px" />
  </a>
</div>

<p align="center">
  Reproducible multi-host NixOS desktop and embedded development configuration powered by Nix Flakes, Lix, and Home Manager
</p>

<p align="center">
  <a href="README.md">简体中文</a> · <strong>English</strong> · <a href="README.ja.md">日本語</a>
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
  <a href="#host-matrix">Host Matrix</a> ·
  <a href="#quick-start-and-deployment">Quick Start</a> ·
  <a href="#core-technology-stack">Core Stack</a> ·
  <a href="#development-and-embedded-toolchains">Dev Toolchains</a> ·
  <a href="#directory-structure">Directory Map</a> ·
  <a href="#advanced-reference">Reference</a> ·
  <a href="#documentation-index">Wiki Index</a>
</p>

---

## Visual Showcase

The repository standardizes on **Catppuccin Mocha / Macchiato** across WezTerm, Starship, btop, Yakuake, and Nixvim. Bundled desktop and lock-screen wallpapers live directly in the repository:

<table>
  <tr>
    <td align="center" width="50%">
      <img src="wallpaper/wallpaperMain_light.jpg" alt="Main Light Wallpaper" />
      <br />
      <sub><b>Main Light Wallpaper</b> · <code>wallpaper/wallpaperMain_light.jpg</code></sub>
    </td>
    <td align="center" width="50%">
      <img src="wallpaper/wallpaper3_dark.jpg" alt="Dark Wallpaper" />
      <br />
      <sub><b>Dark Desktop Wallpaper</b> · <code>wallpaper/wallpaper3_dark.jpg</code></sub>
    </td>
  </tr>
</table>

<details>
<summary>More visual assets (Login wallpaper & KDE Plasma 6 layout reference)</summary>

<table>
  <tr>
    <td align="center" width="50%">
      <img src="wallpaper/login.jpg" alt="Login Wallpaper" />
      <br />
      <sub><b>Lock / Login Wallpaper</b> · <code>wallpaper/login.jpg</code></sub>
    </td>
    <td align="center" width="50%">
      <img src="dotfiles/kde/wallpapers/ZiYyun_KDE_DesktopShort.png" alt="KDE Layout Reference" />
      <br />
      <sub><b>KDE Plasma 6 Panel & Dock Layout Reference</b> · <code>dotfiles/kde/wallpapers/ZiYyun_KDE_DesktopShort.png</code></sub>
    </td>
  </tr>
</table>

</details>

---

## Host Matrix

[flake.nix](flake.nix) exports **7 NixOS host configurations**, all sharing `configuration.nix`, `modules/system`, `packages/system`, and `ziyun`'s Home Manager profile:

| Flake Output | Hardware / Role | Bootloader & Storage | Desktop Session | Hardware Modules & Services | Host Entry |
| --- | --- | --- | --- | --- | --- |
| **`nec-m720q`** ✨ | **NEC PC-MKL31CZG3** (Lenovo ThinkCentre M720q Tiny OEM, i3-8100T / UHD 630 / 16 GiB) | **UEFI** (`systemd-boot`) · `by-label/boot` + `by-label/nixos` (`mkDefault`) | KDE Plasma 6 + Niri (SDDM scaled for 2560×1440) | `common/cpu/intel/coffee-lake` + `common-pc` + `common-pc-ssd` + incremental `nec-m720q.nix` (Bluetooth, thermald, 8 GiB zram, fwupd) + Flatpak + WinBoat + WayDroid | [NEC-M720q](hosts/Dektop/NEC-M720q/default.nix) |
| `xiaomi-book-air13` | **Xiaomi Book Air 13 (2022)** (Alder Lake 2-in-1, 2880×1800) | **UEFI** (`systemd-boot`) · UUID mounts for `/`, `/boot`, swap | **GNOME + Niri** (`gnome.nix` + `niri.nix`, SDDM HiDPI scaling) | `xiaomi-book-air13.nix` + `xiaomi-book-air13-perf.nix` (`scx_lavd`, zram) + Flatpak + WinBoat + WayDroid + Steam + CLion | [Xiaomi-Book-Air13](hosts/Laptop/Xiaomi-Book-Air13/default.nix) |
| `p14s` | **ThinkPad P14s Gen 5 Intel** | **UEFI** (`systemd-boot`) · UUID mounts (`mkDefault`) | KDE Plasma 6 + Niri | `lenovo-thinkpad-p14s-intel-gen5` + `thinkpad.nix` + `nvidia.nix` (PRIME/RTD3) + `fprintd` + Flatpak + WinBoat + WayDroid | [ThinkPad-P14s](hosts/Laptop/ThinkPad-P14s/default.nix) |
| `x270` | **ThinkPad X270** | **Legacy BIOS** (GRUB `/dev/sda`) · root `/dev/sda2` | KDE Plasma 6 + Niri | `lenovo-thinkpad-x270` + `thinkpad.nix` + `thinkpad-legacy.nix` (`thinkfan`, `acpi_osi=Linux`) + Flatpak | [ThinkPad-x270](hosts/Laptop/ThinkPad-x270/default.nix) |
| `x230` | **ThinkPad X230i** | **Legacy BIOS** (GRUB `/dev/sdb`) · UUID root & swap (keeps `系统` NTFS disk untouched) | KDE Plasma 6 + Niri | `lenovo-thinkpad-x230` + `thinkpad.nix` + `thinkpad-legacy.nix` + Flatpak | [ThinkPad-x230i](hosts/Laptop/ThinkPad-x230i/default.nix) |
| `desktop-default` | **Generic Desktop (UEFI)** | **UEFI** (`systemd-boot`) · root `/dev/nvme0n1p2` | KDE Plasma 6 + Niri | `common-pc` + `common-pc-ssd` + Flatpak | [desktop-default](hosts/Dektop/desktop-default/default.nix) |
| `niri-default` | **Generic Desktop (Legacy)** | **Legacy BIOS** (GRUB `/dev/sda`) · root `/dev/sda1` | KDE Plasma 6 + Niri | No extra hardware profile, Flatpak enabled | [niri-default](hosts/Dektop/niri-default/default.nix) |

> [!NOTE]
> - Except for `xiaomi-book-air13` (which uses GNOME + Niri via [gnome.nix](modules/system/desktop/gnome.nix) + [niri.nix](modules/system/desktop/niri.nix)), all graphical hosts import [workstation.nix](modules/system/desktop/workstation.nix) (KDE Plasma 6 + Niri). `noctalia.nix` is temporarily commented out due to an upstream `dirtyShortRev` flake bug.
> - Disk layouts and hardware quirks stay inside `hosts/` and `modules/system/hardware/`; bootloader choice is explicit via [uefi.nix](hosts/common/boot/uefi.nix) or [legacy.nix](hosts/common/boot/legacy.nix).

---

## Quick Start and Deployment

### Daily Build and Switch

Run from the repository root (replace `<host>` with `nec-m720q` or another target):

```bash
# 1. Build the system closure without activating
nix build .#nixosConfigurations.<host>.config.system.build.toplevel

# 2. Activate temporarily without modifying the boot default
sudo nixos-rebuild test --flake .#<host>

# 3. Switch and make the new generation the boot default
sudo nixos-rebuild switch --flake .#<host>
```

> [!TIP]
> Git-backed flakes ignore untracked `.nix` files. After creating new host or module files, run `git add` first (or test with `path:.#<host>`).

### Fresh UEFI Install Guide for NEC M720q (`nec-m720q`)

Because the original Windows 256 GB NVMe drive (`1e4b:1001`) only has ~10.35 GiB free on `C:` and a 100 MiB ESP, [hosts/Dektop/NEC-M720q/hardware-configuration.nix](hosts/Dektop/NEC-M720q/hardware-configuration.nix) defaults to a **clean single-OS UEFI label layout** (all `lib.mkDefault`):

1. **BIOS Checks**: Keep UEFI boot enabled (Secure Boot disabled allows unsigned modules if needed) and verify `VT-x` / `VT-d` are enabled for WinBoat / KVM.
2. **GPT Partitioning & Labels** (FAT32 volume labels are case-sensitive; `/dev/disk/by-label/boot` requires lowercase `boot`, and ESP ≥ 512 MiB is recommended):

   ```bash
   parted /dev/nvme0n1 -- mklabel gpt
   parted /dev/nvme0n1 -- mkpart ESP fat32 1MiB 512MiB
   parted /dev/nvme0n1 -- set 1 esp on
   parted /dev/nvme0n1 -- mkpart primary ext4 512MiB 100%

   mkfs.fat -F 32 -n boot /dev/nvme0n1p1
   mkfs.ext4 -L nixos /dev/nvme0n1p2
   ```

3. **Mount and Install**:

   ```bash
   mount /dev/disk/by-label/nixos /mnt
   mkdir -p /mnt/boot
   mount -o umask=077 /dev/disk/by-label/boot /mnt/boot

   nixos-install --flake .#nec-m720q
   ```

> If you install via Calamares or keep a custom partition scheme, inspect `lsblk -f` after partitioning and replace the `/` and `/boot` `device` paths in `hosts/Dektop/NEC-M720q/hardware-configuration.nix` with the real UUIDs. No disk `swapDevices` entry is declared (8 GiB `zstd` `zramSwap` is used instead), avoiding boot timeouts when no disk swap partition exists.

---

## Core Technology Stack

| Area | Current Configuration |
| --- | --- |
| **Nix / Flakes** | `nix-command` and `flakes` enabled, **Lix** (`nix.package = pkgs.lix`), pinned to `nixos-26.05` |
| **Binary Caches** | Domestic mirrors first (SJTU → TUNA → USTC), `cache.nixos.org` as fallback |
| **User & Locale** | User `ziyun` (`wheel`, `networkmanager`, `dialout`), `zh_CN.UTF-8`, `Asia/Shanghai`, XKB `cn` |
| **Networking** | NetworkManager, OpenSSH; firewall opens ports for FeiQ (2425 TCP/UDP) and Red Spider (1688 TCP / 1688–1691 UDP) |
| **Audio & Printing** | PipeWire (ALSA, 32-bit ALSA, PulseAudio compat, RTKit), CUPS |
| **Desktop & Login** | Shared SDDM (`pixel_sakura` theme + `oreo_purple_cursors`); Plasma 6 (with QML applet fix overlay) + Niri; GNOME + Niri on `xiaomi-book-air13` |
| **Input Method** | Fcitx5 + Rime + `qt6Packages.fcitx5-chinese-addons`, dual-written `environment.d` for Wayland, plus GNOME `kimpanel` |
| **Typography** | `Nunito` + `MiSans` (custom-packaged) / `Noto CJK SC` + `JetBrainsMono Nerd Font` + `corefonts` + Windows Office fonts (also copied to `~/.local/share/fonts` for Flatpaks) |
| **Browsers** | Firefox + Microsoft Edge (managed extension policy, `edge-export-bookmarks` / `edge-import-bookmarks`, Edge pinned as default `http`/`https` handler) |
| **Terminal & Editor** | **WezTerm** + Starship (Catppuccin Powerline) + fastfetch + btop + Yakuake + **Nixvim** (Catppuccin Mocha, Treesitter, Telescope, Lualine, Which-key, Yazi) |
| **App Stores & Flatpak** | `nix-flatpak` (**USTC** Flathub mirror, split into `daily`/`dev`/`office`) + Linyaps + Warehouse / Discover / GNOME Software / `nix-search-tv` |
| **Dev & AI Tools** | Neovim, VS Code, IntelliJ IDEA, Android Studio, Eclipse Embedded CDT, Code::Blocks, MySQL 8.4 LTS (`127.0.0.1:3306`), Docker & Podman, TRAE CN, CodeBuddy, Qoder, DeepSeek Harness, etc. |
| **Compatibility Layers** | **WinBoat** (Docker + KVM/libvirt on `p14s`, `xiaomi-book-air13`, `nec-m720q`); **WayDroid** (declarative GAPPS + `libndk` + multi-window + Vulkan whiteout); **WinApps** (Wine-wrapped FeiQ, Red Spider, Luatools) |
| **Auto-Update** | `custom-update-rebuild` bumps custom recipes (`update.sh --bump --all --verify`) before `nixos-rebuild switch` evaluates; no commits/pushes. Weekly `system.autoUpgrade` for `nixpkgs` (TUNA git mirror, `allowReboot = false`) |

---

## Flake Inputs

| Input | Purpose & Source |
| --- | --- |
| `nixpkgs` | Main package set, TUNA git mirror `nixos-26.05` (retains git `narHash` semantics; never swap for repacked channel tarballs) |
| `nixpkgs-unstable` | Selected newer desktop packages (e.g. `chatgpt` Linux preview) pinned via `codeload.github.com` tarball |
| `home-manager` | Home Manager `26.05` (`follows = "nixpkgs"`) |
| `nix-flatpak` | Declarative Flatpak remotes and package lists |
| `nixos-hardware` | Official hardware profiles for ThinkPads and generic Intel/PC/SSD hosts |
| `vscode-server` | `nixos-vscode-server` Home Manager module (`enableFHS`) |
| `noctalia` | Noctalia Shell NixOS module (currently commented out in `workstation.nix`) |
| `nixvim` | Flake-based Neovim distribution |
| `nixpkgs-esp` / `nixpkgs-esp-dev` | Pinned `25.11` package set for ESP-IDF (needs `python310` dropped in `26.05`) |
| `flake-parts` / `nixpkgs-lib` / `systems` / `flake-utils` | Shared transitive inputs |

> Network note: Except for `nixpkgs` (TUNA git mirror), GitHub-backed inputs in [flake.nix](flake.nix) are pinned directly to `codeload.github.com` tarballs to avoid unreliable 302 redirects from `github.com`, and are only updated when explicitly running `nix flake update <name>`.

---

## Development and Embedded Toolchains

Heavy compiler toolchains and embedded flashing SDKs stay out of the global system closure and live in Flake `devShells` (integrated with `direnv` + `nix-direnv`):

### Programming Language Shells

```bash
nix develop            # Default C / C++ shell (same as .#c / .#cpp / .#c-cpp; includes clangd, cmake, pthread, libmodbus, paho-mqtt)
nix develop .#rust     # Rust toolchain
nix develop .#python   # Python toolchain
nix develop .#node     # Node.js toolchain
nix develop .#go       # Go toolchain
nix develop .#java     # Java toolchain
nix develop .#dotnet   # .NET toolchain
nix develop .#lua      # Lua + C toolchain (for LuatOS scripts and native modules)
```

### Embedded MCU / SoC Shells

```bash
nix develop .#stm        # STM32 (gcc-arm-none-eabi, openocd, stm32flash, etc.)
nix develop .#esp        # Full ESP-IDF + toolchains + esptool / espflash / platformio (nixpkgs 25.11)
nix develop .#nordic     # Nordic nRF tools (SEGGER J-Link license accepted)
nix develop .#segger     # SEGGER J-Link debugging tools
nix develop .#luatos     # LuatOS (Air101 / Air103 / ESP32C3 / Air32F103)
nix develop .#jieli      # Jieli AC69 / AC79 Bluetooth Audio SoC (requires manual SDK in /opt/jieli)
nix develop .#arm32      # ARM32 Linux SoC / i.MX6ULL cross-compilation
nix develop .#arm64      # ARM64 Linux SoC cross-compilation
nix develop .#allwinner  # Allwinner SoC flashing & cross tools
nix develop .#rockchip   # Rockchip SoC flashing & cross tools
```

> [!TIP]
> Add `use flake <repo-path>#esp` (or `#c`) to a project's `.envrc` so `direnv` feeds environment variables straight to VS Code and `clangd`, or launch `nix develop .#c --command code .`. Keil MDK/C51 is intentionally omitted due to Wine InstallShield incompatibilities; use `sdcc` + `stcflash` for 8051 and `.#arm32` + CMake/Makefile for STM32.

---

## Directory Structure

```text
.
├── flake.nix                   # Flake entrypoint: inputs, host outputs, devShells, customPackages
├── flake.lock                  # Pinned revisions
├── configuration.nix           # Shared base configuration (Nix/Lix, fonts, audio, locale, autoUpgrade)
├── hosts/
│   ├── common/
│   │   ├── boot/{legacy,uefi}.nix        # Explicit GRUB (BIOS) / systemd-boot (UEFI) choice
│   │   └── hardware-configuration.nix    # Shared base kernel modules and boot limits
│   ├── Dektop/
│   │   ├── NEC-M720q/                    # ✨ NEC PC-MKL31CZG3 (M720q) host profile
│   │   ├── desktop-default/              # Generic desktop (UEFI)
│   │   └── niri-default/                 # Generic desktop (Legacy BIOS)
│   └── Laptop/
│       ├── ThinkPad-P14s/                # ThinkPad P14s Gen5 + nvidia.nix
│       ├── ThinkPad-x230i/               # ThinkPad X230i (Legacy + UUID)
│       ├── ThinkPad-x270/                # ThinkPad X270
│       └── Xiaomi-Book-Air13/            # Xiaomi Book Air 13 (GNOME + Niri)
├── modules/
│   ├── system/
│   │   ├── desktop/                      # workstation.nix, kde.nix, gnome.nix, niri.nix, noctalia.nix
│   │   ├── hardware/                     # nec-m720q.nix, xiaomi-book-air13(-perf).nix, thinkpad(-legacy).nix
│   │   └── services/                     # dbus, edge, input-method, linyaps, mysql, sddm, flatpak, winboat, waydroid, fprintd, auto-update
│   └── home/
│       ├── accounts/                     # Git identity
│       ├── programs/                     # nixvim, starship, wezterm/btop/yakuake, fastfetch, edge, thunderbird, vscode-server, antigravity-backend, etc.
│       └── config-files/                 # fcitx5, fonts, kde, libreoffice, niri, noctalia, qtcreator, user-dirs, wezterm
├── packages/
│   ├── system/                           # base.nix, apps.nix, development.nix, flatpak/{daily,dev,office}.nix
│   ├── home/                             # apps.nix (user GUI & custom-packaged apps)
│   └── custom/                           # Custom derivations (dist/, binary/, source/, winapps/, update.sh)
├── dotfiles/                             # edge/, kde/, niri/, noctalia/, wezterm/
├── dev_toolchains/                       # compilers/, embedded/, libs/
├── shells/                               # Helper scripts (waydroid-init.sh, jieli-*.sh, luatos-hook.sh, packet-tracer-fetch.py)
├── wallpaper/                            # Desktop & login wallpapers
├── skills/                               # Repo-local agent skill (nixos-maintenance)
├── wiki/                                 # Topic guides & hardware research notes
└── TODO.md                               # Pending tasks & verification checklist
```

---

## Advanced Reference

<details>
<summary>1. Chinese Input Method (Fcitx5 + Rime) Architecture and Debugging</summary>

Input method configuration is centralized in [modules/system/services/input-method.nix](modules/system/services/input-method.nix), with GNOME panel support in [modules/system/desktop/gnome.nix](modules/system/desktop/gnome.nix) and Windows-style hotkeys in [modules/home/config-files/fcitx5.nix](modules/home/config-files/fcitx5.nix):

- **Framework & Addons**: `i18n.inputMethod` enables `fcitx5` with `fcitx5-rime` and `qt6Packages.fcitx5-chinese-addons` (the Qt6 variant is required on Plasma 6 / GNOME so Pinyin and candidate UIs load properly), plus `fcitx5-gtk`, `qt6Packages.fcitx5-qt`, and `qt6Packages.fcitx5-configtool`.
- **Dual-Written IM Variables**: `GTK_IM_MODULE`, `QT_IM_MODULE`, `XMODIFIERS`, `SDL_IM_MODULE`, and `GLFW_IM_MODULE` are exported via both `environment.sessionVariables` and `/etc/environment.d/90-fcitx5.conf` so apps launched by `systemd --user` on Wayland inherit them.
- **No Custom User Unit**: Leaving autostart to Plasma 6 (`kwinrc`) and GNOME prevents DBus ownership races on `org.fcitx.Fcitx5`.
- **GNOME Candidate Window**: `kimpanel@kde.org` (enabled in both GSettings override and user dconf) + `appindicator` provide the candidate popup and tray icon.
- **Keybindings & Rime Data**: Single `Shift` or `Ctrl+Space` toggles input, `Ctrl+Shift` cycles engines, `Super+V` opens clipboard history. Rime schemas live in `~/.local/share/fcitx5/rime/`; run `fcitx5-remote -r` to reload and `fcitx5-diagnose` to inspect issues.

</details>

<details>
<summary>2. Dotfiles Sync Strategy, Nixvim, and Home Manager Details</summary>

- **Direct Repo Symlinks (`mkOutOfStoreSymlink`)**: `dotfiles/niri/config.kdl` and `dotfiles/wezterm/wezterm.lua` are symlinked directly to `~/.config`, so edits take effect immediately without rebuilding.
- **Activation Copies / Merges (Atomic-Save Safe)**:
  - **KDE** ([kde.nix](modules/home/config-files/kde.nix)) and **btop** ([terminal.nix](modules/home/programs/terminal.nix)) use activation writes so GUI atomic saves don't break store symlinks and trigger `would be clobbered` errors.
  - **Noctalia** ([noctalia.nix](modules/home/config-files/noctalia.nix)) copies `settings.toml` and wallpapers to `~/.local/state/noctalia/` and `~/Pictures/Wallpapers/` so settings remain writable.
  - **LibreOffice / Qt Creator** ([libreoffice.nix](modules/home/config-files/libreoffice.nix), [qtcreator.nix](modules/home/config-files/qtcreator.nix)) perform key-level merges while preserving runtime state.
  - **Edge Bookmarks**: Sync bidirectionally with `edge-export-bookmarks` / `edge-import-bookmarks` after closing Edge/PWAs.
  - **Antigravity Backend**: [antigravity-backend.nix](modules/home/programs/antigravity-backend.nix) deploys a writable, patchelf-patched `agy` binary and wraps IDEs to propagate GNOME proxy settings.
- **Nixvim**: Sets `nvim` as default editor (`vi`/`vim` aliases), `Space` leader, `Catppuccin Mocha`, Treesitter, Telescope (`<leader>ff` files, `<leader>fg` grep), Lualine, Which-key, and Yazi (`<leader>e`).

</details>

<details>
<summary>3. Custom Packages, Edge PWAs, WinBoat, WayDroid, and WinApps</summary>

- **Custom Derivations (`packages/custom/`)**: Split across `dist/` (`trae-code`, `codebuddy`, `qwen`, `qoder`, `flex-movie`, `cc-switch`, `cisco-packet-tracer`, `webapps`), `binary/` (`qoder-cli`, `qoder-wake`), `source/` (`deepseek-harness`, `antigravity-backend`, `misans`, `windows-office-fonts`, `yakuake-skins`, `luatos-tools`, `plasmoid-onlyrics`), and `winapps/` (`feiq`, `redspider-student`, `luatools`).
- **Edge PWA WebApps**: [webapps](packages/custom/dist/webapps/default.nix) wraps Doubao, Qwen, DeepSeek, Douyin, Kuaishou, and Bilibili using Edge `--app` mode with separate window classes and taskbar icons while sharing main Edge login state.
- **WinBoat**: [winboat.nix](modules/system/services/winboat.nix) enables Docker and KVM/libvirt, adds `ziyun` to `docker`/`kvm`/`libvirtd`, and strips leaked Electron env vars via an overlay. Back up `~/.winboat` and Docker volumes as needed.
- **WayDroid (Declarative GAPPS)**: [waydroid.nix](modules/system/services/waydroid.nix) prefetches GAPPS images from Tsinghua `archlinuxcn`, stages them under `/usr/share/waydroid-extra/images/`, and runs `waydroid-init.service` with `libndk` ARM→x86 translation, `multi_windows=true`, and hardware Vulkan whiteouts. Start inside Wayland with:

  ```bash
  waydroid session start &
  waydroid show-full-ui
  ```

- **Flatpak**: [flatpak.nix](modules/system/services/flatpak.nix) configures the **USTC** Flathub remote with `update.onActivation = false`, split into `daily.nix`, `dev.nix`, and `office.nix`.

</details>

<details>
<summary>4. Automated Updates and Mirror Maintenance</summary>

- **Pre-Switch Custom Recipe Update (`custom-update-rebuild`)**: [custom-update-rebuild.nix](modules/system/services/custom-update-rebuild.nix) wraps `nixos-rebuild` and runs `packages/custom/update.sh --bump --all --verify` as the unprivileged user before evaluation (aborts the switch on failure); no timer, no auto-commit/push. Manual commands:

  ```bash
  packages/custom/update.sh                         # Check upstream versions
  packages/custom/update.sh --bump codebuddy        # Bump a single auto-detected package
  packages/custom/update.sh --bump trae-code <ver>  # Bump with explicit version
  sudo nixos-rebuild switch --flake .#<host>                       # Update recipes, then switch
  sudo nixos-rebuild switch --flake .#<host> --skip-custom-updates # Offline: skip the update
  ```

  Disable per host with `programs.custom-update-rebuild.enable = false;` (enabled on Xiaomi only).
- **Weekly System Auto-Upgrade (`system.autoUpgrade`)**: [configuration.nix](configuration.nix) runs `--update-input nixpkgs` + `nixos-rebuild switch` weekly without auto-reboot (`allowReboot = false`).

  ```bash
  sudo systemctl start nixos-upgrade.service
  journalctl -u nixos-upgrade
  ```

- **Manual Single-Input Update**:

  ```bash
  nix flake update nixpkgs        # Direct via TUNA git mirror
  nix flake update home-manager   # Requires access to codeload.github.com
  ```

</details>

---

## Documentation Index

| Document | Summary |
| --- | --- |
| [agent.md](agent.md) | Collaboration conventions, config boundaries, and verification rules |
| [skill.md](skill.md) / [SKILL.md](skills/nixos-maintenance/SKILL.md) | Repo-local NixOS maintenance, packaging, and performance workflow |
| [TODO.md](TODO.md) | Open tasks, pending GUI checks, and auto-update improvements |
| [wiki/Host-Switching.md](wiki/Host-Switching.md) | Host switching, testing, and hardware profile notes |
| [wiki/Package-Updates.md](wiki/Package-Updates.md) | Custom package probing and update guide |
| [wiki/Electron-GL-Runtime.md](wiki/Electron-GL-Runtime.md) | Debugging GL runtime dependencies for Electron packages |
| [wiki/Dev-Programming-Toolchains.md](wiki/Dev-Programming-Toolchains.md) | Programming language devShell usage |
| [wiki/Dev-Embedded-Toolchains.md](wiki/Dev-Embedded-Toolchains.md) | Embedded MCU / SoC devShell & flashing guide |
| [wiki/Xiaomi-Book-Air13-Performance.md](wiki/Xiaomi-Book-Air13-Performance.md) | Xiaomi Book Air 13 zram & `scx_lavd` tuning notes |
| [wiki/xiaomi-book-air13-linux-hardware-research.md](wiki/xiaomi-book-air13-linux-hardware-research.md) | Xiaomi Book Air 13 Linux hardware research |
| [packages/custom/winapps/README.md](packages/custom/winapps/README.md) | Wine-wrapped LAN Windows applications |

<div align="center">
  <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/footers/gray0_ctp_on_line.svg" alt="Catppuccin Footer" />
  <br />
  <sub>Maintained by <a href="https://github.com/ZiYyyun">ZiYyun</a> · NixOS 26.05 + Lix + Catppuccin Mocha</sub>
</div>
