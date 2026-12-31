<div align="center">
  <img src="https://raw.githubusercontent.com/NixOS/nixos-artwork/master/logo/nix-snowflake-colours.svg" alt="NixOS Logo" width="100px" />
  <h1>ZiYyun's NixOS Configuration</h1>
  <a href="https://github.com/catppuccin/catppuccin">
    <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/palette/macchiato.png" alt="Catppuccin Macchiato Palette" width="600px" />
  </a>
</div>

<p align="center">
  Flakes・Lix・Home Manager による複数ホストの NixOS デスクトップ＆開発環境設定
</p>

<p align="center">
  <a href="README.md">中文・詳細ガイド</a> · <a href="README.en.md">English</a> · <strong>日本語</strong>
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

---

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

---

Flakes、Lix、Home Manager による複数ホストのデスクトップ設定。小米は GNOME + Niri、他の GUI ホストは Plasma + Niri。Noctalia は Niri セッションと共に起動・停止します。バージョンと有効な設定は flake.nix、ホストの imports、flake.lock を参照してください。

`<host>` は `xiaomi-book-air13` / `p14s` / `x270` / `x230` / `nec-m720q` / `desktop-default` / `niri-default` に置換します。

```bash
nix build .#nixosConfigurations.<host>.config.system.build.toplevel
sudo nixos-rebuild test --flake .#<host>
sudo nixos-rebuild switch --flake .#<host>
sudo nixos-rebuild switch --rollback
```

インストール前に対象ディスクを確認してください。Git flake は未追跡ファイルを含みません。必要な新規ファイルだけ stage するか、`path:` で検証します。独自 rebuild ラッパーの更新範囲・初回導入・オフライン操作は [更新手順](wiki/Package-Updates.md) を参照。

開発環境は `nix develop`（C/C++）、`nix develop .#rust` 等で利用できます。[言語ツールチェーン](wiki/Dev-Programming-Toolchains.md)・[組み込み](wiki/Dev-Embedded-Toolchains.md)を参照。

ホスト一覧・構成・トピック索引は [中国語 README](README.md) に集約。agent の規約は [agent.md](agent.md) と [skill.md](skill.md)、未解決事項は [TODO.md](TODO.md)。

<div align="center">
  <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/footers/gray0_ctp_on_line.svg" alt="Catppuccin Footer" />
  <br />
  <sub>Maintained by <a href="https://github.com/ZiYyyun">ZiYyun</a> · NixOS 26.05 + Lix + Catppuccin Mocha</sub>
</div>
