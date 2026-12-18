<div align="center">
  <img src="https://raw.githubusercontent.com/NixOS/nixos-artwork/master/logo/nix-snowflake-colours.svg" alt="NixOS Logo" width="100px" />
  <h1>ZiYyun's NixOS Configuration</h1>
  <a href="https://github.com/catppuccin/catppuccin">
    <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/palette/macchiato.png" alt="Catppuccin Macchiato Palette" width="600px" />
  </a>
</div>

<p align="center">
  Nix Flakes・Lix・Home Manager による再現可能なマルチホスト NixOS デスクトップ＆組み込み開発環境設定
</p>

<p align="center">
  <a href="README.md">简体中文</a> · <a href="README.en.md">English</a> · <strong>日本語</strong>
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
  <a href="#ホスト一覧">ホスト一覧</a> ·
  <a href="#クイックスタートと導入">クイックスタート</a> ·
  <a href="#コア技術スタック">コアスタック</a> ·
  <a href="#開発および組み込みツールチェーン">開発ツールチェーン</a> ·
  <a href="#ディレクトリ構成">ディレクトリ構成</a> ·
  <a href="#詳細リファレンス">詳細リファレンス</a> ·
  <a href="#ドキュメント索引">Wiki 索引</a>
</p>

---

## ビジュアルと壁紙プレビュー

本リポジトリは WezTerm、Starship、btop、Yakuake、Nixvim 全体を **Catppuccin Mocha / Macchiato** で統一し、デスクトップ・ログイン画面用の壁紙アセットもリポジトリ内で管理しています。

<table>
  <tr>
    <td align="center" width="50%">
      <img src="wallpaper/wallpaperMain_light.jpg" alt="Main Light Wallpaper" />
      <br />
      <sub><b>メイン壁紙（ライト）</b> · <code>wallpaper/wallpaperMain_light.jpg</code></sub>
    </td>
    <td align="center" width="50%">
      <img src="wallpaper/wallpaper3_dark.jpg" alt="Dark Wallpaper" />
      <br />
      <sub><b>ダークデスクトップ壁紙</b> · <code>wallpaper/wallpaper3_dark.jpg</code></sub>
    </td>
  </tr>
</table>

<details>
<summary>その他のビジュアル素材（ログイン壁紙・KDE Plasma 6 レイアウト参考図）</summary>

<table>
  <tr>
    <td align="center" width="50%">
      <img src="wallpaper/login.jpg" alt="Login Wallpaper" />
      <br />
      <sub><b>ロック / ログイン壁紙</b> · <code>wallpaper/login.jpg</code></sub>
    </td>
    <td align="center" width="50%">
      <img src="dotfiles/kde/wallpapers/ZiYyun_KDE_DesktopShort.png" alt="KDE Layout Reference" />
      <br />
      <sub><b>KDE Plasma 6 パネル＆ドック配置参考</b> · <code>dotfiles/kde/wallpapers/ZiYyun_KDE_DesktopShort.png</code></sub>
    </td>
  </tr>
</table>

</details>

---

## ホスト一覧

[flake.nix](flake.nix) から **7 台の NixOS ホスト構成** を公開しており、全ホストで `configuration.nix`、`modules/system`、`packages/system`、および `ziyun` の Home Manager 設定を共有しています。

| Flake 出力 | 機種・役割 | ブートローダ・ストレージ | デスクトップセッション | ハードウェア＆サービス | 設定ファイル |
| --- | --- | --- | --- | --- | --- |
| **`nec-m720q`** ✨ | **NEC PC-MKL31CZG3**（Lenovo ThinkCentre M720q Tiny OEM、i3-8100T / UHD 630 / 16 GiB） | **UEFI**（`systemd-boot`）· `by-label/boot` + `by-label/nixos`（`mkDefault`） | KDE Plasma 6 + Niri（SDDM 2560×1440 スケーリング） | `common/cpu/intel/coffee-lake` + `common-pc` + `common-pc-ssd` + 増分 `nec-m720q.nix`（Bluetooth、thermald、8 GiB zram、fwupd）+ Flatpak + WinBoat + WayDroid | [NEC-M720q](hosts/Dektop/NEC-M720q/default.nix) |
| `xiaomi-book-air13` | **Xiaomi Book Air 13 (2022)**（Alder Lake 2-in-1、2880×1800） | **UEFI**（`systemd-boot`）· `/`, `/boot`, swap を UUID 指定 | **GNOME + Niri**（`gnome.nix` + `niri.nix`、SDDM HiDPI スケーリング） | `xiaomi-book-air13.nix` + `xiaomi-book-air13-perf.nix`（`scx_lavd`、zram）+ Flatpak + WinBoat + WayDroid + Steam + CLion | [Xiaomi-Book-Air13](hosts/Laptop/Xiaomi-Book-Air13/default.nix) |
| `p14s` | **ThinkPad P14s Gen 5 Intel** | **UEFI**（`systemd-boot`）· UUID マウント（`mkDefault`） | KDE Plasma 6 + Niri | `lenovo-thinkpad-p14s-intel-gen5` + `thinkpad.nix` + `nvidia.nix`（PRIME/RTD3）+ `fprintd` + Flatpak + WinBoat + WayDroid | [ThinkPad-P14s](hosts/Laptop/ThinkPad-P14s/default.nix) |
| `x270` | **ThinkPad X270** | **Legacy BIOS**（GRUB `/dev/sda`）· `/` = `/dev/sda2` | KDE Plasma 6 + Niri | `lenovo-thinkpad-x270` + `thinkpad.nix` + `thinkpad-legacy.nix`（`thinkfan`、`acpi_osi=Linux`）+ Flatpak | [ThinkPad-x270](hosts/Laptop/ThinkPad-x270/default.nix) |
| `x230` | **ThinkPad X230i** | **Legacy BIOS**（GRUB `/dev/sdb`）· UUID 指定（`系统` NTFS ディスク非干渉） | KDE Plasma 6 + Niri | `lenovo-thinkpad-x230` + `thinkpad.nix` + `thinkpad-legacy.nix` + Flatpak | [ThinkPad-x230i](hosts/Laptop/ThinkPad-x230i/default.nix) |
| `desktop-default` | **汎用デスクトップ (UEFI)** | **UEFI**（`systemd-boot`）· `/` = `/dev/nvme0n1p2` | KDE Plasma 6 + Niri | `common-pc` + `common-pc-ssd` + Flatpak | [desktop-default](hosts/Dektop/desktop-default/default.nix) |
| `niri-default` | **汎用デスクトップ (Legacy)** | **Legacy BIOS**（GRUB `/dev/sda`）· `/` = `/dev/sda1` | KDE Plasma 6 + Niri | 追加ハードウェアプロファイルなし、Flatpak 有効 | [niri-default](hosts/Dektop/niri-default/default.nix) |

> [!NOTE]
> - `xiaomi-book-air13`（[gnome.nix](modules/system/desktop/gnome.nix) + [niri.nix](modules/system/desktop/niri.nix) で GNOME + Niri を使用）を除き、すべてのグラフィカルホストは [workstation.nix](modules/system/desktop/workstation.nix)（KDE Plasma 6 + Niri）を共有します。`noctalia.nix` は上流 flake の `dirtyShortRev` 不具合により一時的に無効化しています。
> - ディスク構成や固有ハードウェア設定は `hosts/` と `modules/system/hardware/` に分離し、ブート方式は [uefi.nix](hosts/common/boot/uefi.nix) または [legacy.nix](hosts/common/boot/legacy.nix) を明示的に読み込みます。

---

## クイックスタートと導入

### ビルドと切り替え

リポジトリルートで実行します（`<host>` を `nec-m720q` などのホスト名に置き換えてください）。

```bash
# 1. 有効化せずにシステムクロージャのみビルド
nix build .#nixosConfigurations.<host>.config.system.build.toplevel

# 2. ブート既定値を変更せず一時的にテスト切り替え
sudo nixos-rebuild test --flake .#<host>

# 3. 正式に切り替え＆ブートメニューへ登録
sudo nixos-rebuild switch --flake .#<host>
```

> [!TIP]
> Git 管理下の Flake では未追跡の `.nix` ファイルが無視されます。新規ファイル追加後は先に `git add` を実行するか、`path:.#<host>` でテストしてください。

### NEC M720q（`nec-m720q`）新規 UEFI インストール手順

元の 256 GB NVMe SSD（Maxio `1e4b:1001`）は Windows の `C:` 残容量が約 10.35 GiB・ESP が 100 MiB のため、[hosts/Dektop/NEC-M720q/hardware-configuration.nix](hosts/Dektop/NEC-M720q/hardware-configuration.nix) は**単一 OS 向け標準 UEFI ラベルマウント**（すべて `lib.mkDefault`）を採用しています。

1. **BIOS 設定の確認**：UEFI 起動を有効にし（未署名カーネルモジュール向けに Secure Boot は無効推奨）、WinBoat / KVM 用に `VT-x` と `VT-d` が有効になっているか確認します。
2. **GPT パーティション作成とフォーマット**（FAT32 ラベルは大文字・小文字を区別するため `/dev/disk/by-label/boot` には小文字の `boot` を指定、ESP は 512 MiB 以上推奨）：

   ```bash
   parted /dev/nvme0n1 -- mklabel gpt
   parted /dev/nvme0n1 -- mkpart ESP fat32 1MiB 512MiB
   parted /dev/nvme0n1 -- set 1 esp on
   parted /dev/nvme0n1 -- mkpart primary ext4 512MiB 100%

   mkfs.fat -F 32 -n boot /dev/nvme0n1p1
   mkfs.ext4 -L nixos /dev/nvme0n1p2
   ```

3. **マウントとインストール**：

   ```bash
   mount /dev/disk/by-label/nixos /mnt
   mkdir -p /mnt/boot
   mount -o umask=077 /dev/disk/by-label/boot /mnt/boot

   nixos-install --flake .#nec-m720q
   ```

> Calamares 等で別レイアウトを作成した場合は、`lsblk -f` で実 UUID を確認し、`hosts/Dektop/NEC-M720q/hardware-configuration.nix` の `/` と `/boot` の `device` を書き換えてください。スワップパーティション不在時の起動タイムアウトを防ぐため、ディスク `swapDevices` は宣言せず 8 GiB の `zstd` `zramSwap` を利用しています。

---

## コア技術スタック

| 項目 | 現在の構成 |
| --- | --- |
| **Nix / Flakes** | `nix-command`・`flakes` 有効、nixpkgs 提供の **Lix**（`nix.package = pkgs.lix`）、`nixos-26.05` ブランチ固定 |
| **バイナリキャッシュ** | 中国国内ミラー優先（SJTU → TUNA → USTC）、フォールバックに `cache.nixos.org` |
| **ユーザー・ロケール** | 一般ユーザー `ziyun`（`wheel`、`networkmanager`、`dialout`）、ロケール `zh_CN.UTF-8`、`Asia/Shanghai`、XKB `cn` |
| **ネットワーク** | NetworkManager、OpenSSH、FeiQ（2425 TCP/UDP）・Red Spider（1688 TCP / 1688–1691 UDP）用ファイアウォール開放 |
| **オーディオ・印刷** | PipeWire（ALSA / 32-bit ALSA / PulseAudio 互換 / RTKit）、CUPS |
| **デスクトップ** | 共通 SDDM（`pixel_sakura` テーマ + `oreo_purple_cursors`）、Plasma 6（QML applet 補完 overlay 付）+ Niri、`xiaomi-book-air13` は GNOME + Niri |
| **日本語・中国語入力** | Fcitx5 + Rime + `qt6Packages.fcitx5-chinese-addons`（Wayland 用 `environment.d` 二重設定、GNOME 用 `kimpanel`） |
| **フォント** | `Nunito` + `MiSans`（独自パッケージ）/ `Noto CJK SC` + `JetBrainsMono Nerd Font` + `corefonts` + Windows Office フォント（Flatpak 用に `~/.local/share/fonts` にもコピー） |
| **ブラウザ** | Firefox + Microsoft Edge（拡張機能の宣言的ポリシー管理、`edge-export-bookmarks` / `edge-import-bookmarks`、`http`/`https` 既定ハンドラ固定） |
| **端末・エディタ** | **WezTerm** + Starship（Catppuccin Powerline）+ fastfetch + btop + Yakuake + **Nixvim**（Catppuccin Mocha / Treesitter / Telescope / Lualine / Which-key / Yazi） |
| **アプリストア・Flatpak** | `nix-flatpak`（**USTC** Flathub ミラー、`daily`/`dev`/`office` 分割）+ Linyaps + Warehouse / Discover / GNOME Software / `nix-search-tv` |
| **開発・AI ツール** | Neovim、VS Code、IntelliJ IDEA、Android Studio、Eclipse Embedded CDT、Code::Blocks、MySQL 8.4 LTS（`127.0.0.1:3306`）、Docker & Podman、TRAE CN、CodeBuddy、Qoder、DeepSeek Harness 等 |
| **互換レイヤー** | **WinBoat**（Docker + KVM/libvirt：`p14s`・`xiaomi-book-air13`・`nec-m720q`）、**WayDroid**（宣言的 GAPPS + `libndk` + マルチウィンドウ + Vulkan whiteout）、**WinApps**（Wine 版 FeiQ・Red Spider・Luatools） |
| **自動更新** | `custom-update-rebuild` が `nixos-rebuild switch` の評価前にカスタムパッケージ定義を更新（失敗時は switch 中止、自動コミットなし）、`system.autoUpgrade` による週次 `nixpkgs` 更新（自動再起動なし） |

---

## Flake 入力一覧

| Input | 用途と取得元 |
| --- | --- |
| `nixpkgs` | メインパッケージ群。TUNA Git ミラーの `nixos-26.05` ブランチ（`narHash` 一貫性のため channel tarball は不使用） |
| `nixpkgs-unstable` | 一部最新アプリ（`chatgpt` Linux プレビュー等）向け、`codeload.github.com` 固定 tarball |
| `home-manager` | Home Manager `26.05`（`follows = "nixpkgs"`） |
| `nix-flatpak` | Flatpak リモート・パッケージの宣言的管理 |
| `nixos-hardware` | ThinkPad・汎用 Intel/PC/SSD 用公式プロファイル |
| `vscode-server` | Home Manager 用 `nixos-vscode-server`（`enableFHS`） |
| `noctalia` | Noctalia Shell NixOS モジュール（現在は `workstation.nix` でコメントアウト中） |
| `nixvim` | Flake ベースの Neovim 環境 |
| `nixpkgs-esp` / `nixpkgs-esp-dev` | ESP-IDF 用に `python310` を保持した `25.11` 系統ソース |
| `flake-parts` / `nixpkgs-lib` / `systems` / `flake-utils` | 間接依存入力の固定 |

> ネットワーク設計：`nixpkgs` は TUNA Git ミラー経由、その他の GitHub 入力は [flake.nix](flake.nix) で `codeload.github.com` の特定コミット tarball に固定しており、明示的に `nix flake update <name>` を実行するまでロック値が維持されます。

---

## 開発および組み込みツールチェーン

重量級の開発ツールチェーンや組み込み向け SDK はグローバル環境に含めず、Flake の `devShells` に分離しています（`direnv` + `nix-direnv` 連携済み）。

### プログラミング言語用シェル

```bash
nix develop            # 既定の C / C++ 環境（.#c / .#cpp / .#c-cpp と同一、clangd / cmake / pthread / libmodbus / paho-mqtt 入り）
nix develop .#rust     # Rust ツールチェーン
nix develop .#python   # Python ツールチェーン
nix develop .#node     # Node.js ツールチェーン
nix develop .#go       # Go ツールチェーン
nix develop .#java     # Java ツールチェーン
nix develop .#dotnet   # .NET ツールチェーン
nix develop .#lua      # Lua + C ツールチェーン（LuatOS スクリプト・ネイティブ拡張向け）
```

### 組み込み MCU / SoC 用シェル

```bash
nix develop .#stm        # STM32（gcc-arm-none-eabi / openocd / stm32flash 等）
nix develop .#esp        # ESP-IDF + 書き込みツール一式（esptool / espflash / platformio、25.11 ベース）
nix develop .#nordic     # Nordic nRF ツールチェーン（SEGGER J-Link ライセンス同意済み）
nix develop .#segger     # SEGGER J-Link デバッグツール
nix develop .#luatos     # LuatOS（Air101 / Air103 / ESP32C3 / Air32F103）
nix develop .#jieli      # Jieli AC69 / AC79 Bluetooth Audio SoC（/opt/jieli に SDK 配置が必要）
nix develop .#arm32      # ARM32 Linux SoC / i.MX6ULL クロスコンパイル
nix develop .#arm64      # ARM64 Linux SoC クロスコンパイル
nix develop .#allwinner  # Allwinner SoC 書き込み・クロス環境
nix develop .#rockchip   # Rockchip SoC 書き込み・クロス環境
```

> [!TIP]
> プロジェクトの `.envrc` に `use flake <リポジトリパス>#esp`（または `#c`）を書くと、`direnv` 経由で VS Code や `clangd` へ環境変数が自動注入されます。単発起動には `nix develop .#c --command code .` も使えます。なお Keil MDK/C51 は Wine 上のインストーラ不具合により意図的に収録せず、8051 は `sdcc` + `stcflash`、STM32 は `.#arm32` + CMake/Makefile の利用を推奨しています。

---

## ディレクトリ構成

```text
.
├── flake.nix                   # Flake エントリポイント（入力、ホスト出力、devShells、customPackages）
├── flake.lock                  # バージョンロックファイル
├── configuration.nix           # 全ホスト共通の基本設定（Nix/Lix、フォント、オーディオ、ロケール、autoUpgrade）
├── hosts/
│   ├── common/
│   │   ├── boot/{legacy,uefi}.nix        # GRUB (BIOS) / systemd-boot (UEFI) の明示選択
│   │   └── hardware-configuration.nix    # 共通カーネルモジュールと世代保持数
│   ├── Dektop/
│   │   ├── NEC-M720q/                    # ✨ NEC PC-MKL31CZG3 (M720q) ホスト設定
│   │   ├── desktop-default/              # 汎用デスクトップ (UEFI)
│   │   └── niri-default/                 # 汎用デスクトップ (Legacy BIOS)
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
│       ├── accounts/                     # Git アカウント設定
│       ├── programs/                     # nixvim, starship, wezterm/btop/yakuake, fastfetch, edge, thunderbird, vscode-server, antigravity-backend 等
│       └── config-files/                 # fcitx5, fonts, kde, libreoffice, niri, noctalia, qtcreator, user-dirs, wezterm
├── packages/
│   ├── system/                           # base.nix, apps.nix, development.nix, flatpak/{daily,dev,office}.nix
│   ├── home/                             # apps.nix（ユーザー向け GUI・独自パッケージ）
│   └── custom/                           # 独自パッケージ定義（dist/, binary/, source/, winapps/, update.sh）
├── dotfiles/                             # edge/, kde/, niri/, noctalia/, wezterm/
├── dev_toolchains/                       # compilers/, embedded/, libs/
├── shells/                               # 補助スクリプト（waydroid-init.sh, jieli-*.sh, luatos-hook.sh, packet-tracer-fetch.py）
├── wallpaper/                            # デスクトップ＆ログイン壁紙
├── skills/                               # リポジトリ内メンテナンススキル（nixos-maintenance）
├── wiki/                                 # トピック別ガイド・ハードウェア調査記録
└── TODO.md                               # 未解決タスク・検証待ちリスト
```

---

## 詳細リファレンス

<details>
<summary>1. 入力メソッド（Fcitx5 + Rime）構成とデバッグ</summary>

入力メソッド設定は [modules/system/services/input-method.nix](modules/system/services/input-method.nix)、GNOME 用拡張は [modules/system/desktop/gnome.nix](modules/system/desktop/gnome.nix)、ショートカット設定は [modules/home/config-files/fcitx5.nix](modules/home/config-files/fcitx5.nix) に集約しています。

- **フレームワーク**：`i18n.inputMethod` で `fcitx5` を有効化し、`fcitx5-rime` と `qt6Packages.fcitx5-chinese-addons`（Plasma 6 / GNOME では Qt6 版が必須）に加えて `fcitx5-gtk`、`qt6Packages.fcitx5-qt`、`qt6Packages.fcitx5-configtool` を導入。
- **環境変数の二重書き込み**：`GTK_IM_MODULE`、`QT_IM_MODULE`、`XMODIFIERS`、`SDL_IM_MODULE`、`GLFW_IM_MODULE` を `environment.sessionVariables` と `/etc/environment.d/90-fcitx5.conf` の両方に書き出し、Wayland の `systemd --user` 起動アプリにも対応。
- **自動起動**：Plasma 6（`kwinrc`）と GNOME の自動起動に任せ、DBus 名 `org.fcitx.Fcitx5` の競合を防止。
- **GNOME 候補ウィンドウ**：`kimpanel@kde.org`（GSettings + ユーザー dconf で固定）と `appindicator` を有効化。
- **キー割り当て**：`Shift` 単押し／`Ctrl+Space` で切り替え、`Ctrl+Shift` でエンジン巡回、`Super+V` でクリップボード履歴。Rime データは `~/.local/share/fcitx5/rime/` に配置し、`fcitx5-remote -r` で再読み込み、`fcitx5-diagnose` で診断できます。

</details>

<details>
<summary>2. Dotfiles 同期方式・Nixvim・Home Manager 運用メモ</summary>

- **リポジトリ直リンク（`mkOutOfStoreSymlink`）**：`dotfiles/niri/config.kdl` と `dotfiles/wezterm/wezterm.lua` は `~/.config` へ直接シンボリックリンクされ、リビルド不要で即時反映されます。
- **Activation コピー／マージ（アトミック保存対策）**：
  - **KDE**（[kde.nix](modules/home/config-files/kde.nix)）・**btop**（[terminal.nix](modules/home/programs/terminal.nix)）：アプリのアトミック書き換えでリンク切れが起きないよう activation 時に書き込みます。
  - **Noctalia**（[noctalia.nix](modules/home/config-files/noctalia.nix)）：書き込み権限を確保するため `~/.local/state/noctalia/` と `~/Pictures/Wallpapers/` へコピーします。
  - **LibreOffice / Qt Creator**（[libreoffice.nix](modules/home/config-files/libreoffice.nix)、[qtcreator.nix](modules/home/config-files/qtcreator.nix)）：実行時履歴を保持したままキー単位でマージします。
  - **Edge ブックマーク**：Edge/PWA 終了後に `edge-export-bookmarks` / `edge-import-bookmarks` で双方向同期します。
  - **Antigravity バックエンド**：[antigravity-backend.nix](modules/home/programs/antigravity-backend.nix) が書き込み可能な patchelf 済み `agy` を配置し、GNOME プロキシを引き継ぐラッパーを提供します。
- **Nixvim**：`nvim` を既定エディタ化（`vi`/`vim` エイリアス付）、Leader キーは `Space`、Catppuccin Mocha・Treesitter・Telescope（`<leader>ff`, `<leader>fg`）・Lualine・Which-key・Yazi（`<leader>e`）を搭載。

</details>

<details>
<summary>3. 独自パッケージ・Edge PWA・WinBoat・WayDroid・WinApps</summary>

- **独自パッケージ（`packages/custom/`）**：`dist/`（`trae-code`、`codebuddy`、`qwen`、`qoder`、`flex-movie`、`cc-switch`、`cisco-packet-tracer`、`webapps`）、`binary/`（`qoder-cli`、`qoder-wake`）、`source/`（`deepseek-harness`、`antigravity-backend`、`misans`、`windows-office-fonts`、`yakuake-skins`、`luatos-tools`、`plasmoid-onlyrics`）、`winapps/`（Wine 版 `feiq`、`redspider-student`、`luatools`）に分類。
- **Edge PWA**：[webapps](packages/custom/dist/webapps/default.nix) により、Doubao・Qwen・DeepSeek・Douyin・Kuaishou・Bilibili を独立ウィンドウクラスとして分離しつつ Edge 本体とログイン状態を共有。
- **WinBoat**：[winboat.nix](modules/system/services/winboat.nix) が Docker と KVM/libvirt を有効化し、Electron 系端末からの環境変数リークを除去。Windows ディスクとコンテナ状態は `~/.winboat` 等をバックアップ推奨。
- **WayDroid（宣言的 GAPPS）**：[waydroid.nix](modules/system/services/waydroid.nix) が清華大学 `archlinuxcn` ミラーから GAPPS イメージを取得し、`waydroid-init.service` で `libndk`（ARM→x86 変換）・`multi_windows=true`・ハードウェア Vulkan whiteout を自動適用します。Wayland 上で以下を実行して起動します：

  ```bash
  waydroid session start &
  waydroid show-full-ui
  ```

- **Flatpak**：[flatpak.nix](modules/system/services/flatpak.nix) で **USTC** Flathub ミラーを利用し、`update.onActivation = false` に設定。パッケージは `daily.nix`・`dev.nix`・`office.nix` に整理。

</details>

<details>
<summary>4. 自動更新とミラー運用</summary>

- **switch 前のカスタム定義更新（`custom-update-rebuild`）**：[custom-update-rebuild.nix](modules/system/services/custom-update-rebuild.nix) が `nixos-rebuild` をラップし、評価前に一般ユーザーで `packages/custom/update.sh --bump --all --verify` を実行します（失敗時は switch を中止、タイマーや自動コミットはありません）。

  ```bash
  packages/custom/update.sh                         # 更新確認のみ
  packages/custom/update.sh --bump codebuddy        # 自動検出対応パッケージを個別更新
  packages/custom/update.sh --bump trae-code <ver>  # バージョン指定で更新
  sudo nixos-rebuild switch --flake .#<host>                       # 更新後に switch
  sudo nixos-rebuild switch --flake .#<host> --skip-custom-updates # オフライン時はスキップ
  ```

  ホスト単位で無効化する場合は `programs.custom-update-rebuild.enable = false;`（現在 Xiaomi のみ有効）。
- **週次システム自動更新（`system.autoUpgrade`）**：[configuration.nix](configuration.nix) により毎週 `nixpkgs`（TUNA Git ミラー）のみ更新し自動ビルド＆スイッチします（`allowReboot = false`）。

  ```bash
  sudo systemctl start nixos-upgrade.service
  journalctl -u nixos-upgrade
  ```

- **個別入力の手動更新**：

  ```bash
  nix flake update nixpkgs        # TUNA Git ミラー直結
  nix flake update home-manager   # codeload.github.com への接続が必要
  ```

</details>

---

## ドキュメント索引

| ドキュメント | 内容 |
| --- | --- |
| [agent.md](agent.md) | 開発・メンテナンス規約、設定境界と検証ルール |
| [skill.md](skill.md) / [SKILL.md](skills/nixos-maintenance/SKILL.md) | リポジトリ内 NixOS 保守・パッケージングワークフロー |
| [TODO.md](TODO.md) | 未完了タスク、GUI 検証待ち項目、自動更新改善予定 |
| [wiki/Host-Switching.md](wiki/Host-Switching.md) | マルチホスト切り替え・テスト・ハードウェアプロファイル手順 |
| [wiki/Package-Updates.md](wiki/Package-Updates.md) | 独自パッケージのバージョン確認・更新ガイド |
| [wiki/Electron-GL-Runtime.md](wiki/Electron-GL-Runtime.md) | 独自パッケージ版 Electron アプリの GL 依存トラブルシュート |
| [wiki/Dev-Programming-Toolchains.md](wiki/Dev-Programming-Toolchains.md) | プログラミング言語 devShell の使い方 |
| [wiki/Dev-Embedded-Toolchains.md](wiki/Dev-Embedded-Toolchains.md) | 組み込み MCU / SoC devShell・書き込みガイド |
| [wiki/Xiaomi-Book-Air13-Performance.md](wiki/Xiaomi-Book-Air13-Performance.md) | Xiaomi Book Air 13 の zram・`scx_lavd` チューニング記録 |
| [wiki/xiaomi-book-air13-linux-hardware-research.md](wiki/xiaomi-book-air13-linux-hardware-research.md) | Xiaomi Book Air 13 Linux ハードウェア調査記録 |
| [packages/custom/winapps/README.md](packages/custom/winapps/README.md) | Wine でパッケージ化した LAN 向け Windows アプリ説明 |

<div align="center">
  <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/footers/gray0_ctp_on_line.svg" alt="Catppuccin Footer" />
  <br />
  <sub>Maintained by <a href="https://github.com/ZiYyyun">ZiYyun</a> · NixOS 26.05 + Lix + Catppuccin Mocha</sub>
</div>
