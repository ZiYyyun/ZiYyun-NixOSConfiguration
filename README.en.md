<div align="center">
  <img src="https://raw.githubusercontent.com/NixOS/nixos-artwork/master/logo/nix-snowflake-colours.svg" alt="NixOS Logo" width="100px" />
  <h1>ZiYyun's NixOS Configuration</h1>
  <a href="https://github.com/catppuccin/catppuccin">
    <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/palette/macchiato.png" alt="Catppuccin Macchiato Palette" width="600px" />
  </a>
</div>

<p align="center">
  Multi-host NixOS desktops and dev environments powered by Flakes, Lix, and Home Manager
</p>

<p align="center">
  <a href="README.md">中文: full reference</a> · <strong>English</strong> · <a href="README.ja.md">日本語</a>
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
      <sub><b>Main Light Wallpaper</b> · <code>wallpaper/wallpaperMain_light.jpg</code></sub>
    </td>
    <td align="center" width="50%">
      <img src="wallpaper/wallpaper3_dark.jpg" alt="Dark Wallpaper" />
      <br />
      <sub><b>Dark Desktop Wallpaper</b> · <code>wallpaper/wallpaper3_dark.jpg</code></sub>
    </td>
  </tr>
</table>

---

Multi-host NixOS desktops using Flakes, Lix and Home Manager. Xiaomi uses GNOME + Niri; other graphical hosts use Plasma + Niri. Noctalia follows the Niri session. Versions and enabled modules are defined by flake.nix, host imports and flake.lock.

Replace `<host>` with `xiaomi-book-air13`, `p14s`, `x270`, `x230`, `nec-m720q`, `desktop-default` or `niri-default`:

```bash
nix build .#nixosConfigurations.<host>.config.system.build.toplevel
sudo nixos-rebuild test --flake .#<host>
sudo nixos-rebuild switch --flake .#<host>
sudo nixos-rebuild switch --rollback
```

Verify target disks before installing. Git flakes ignore untracked files; stage only intended new files or test with `path:`. The custom rebuild wrapper updates supported recipes before local switch; initial deployment and offline bypass are covered in [Package Updates](wiki/Package-Updates.md).

Development: `nix develop` for C/C++; `nix develop .#rust` (also python/node/go/java/dotnet/lua). Embedded shells: stm/esp/nordic/segger/luatos/jieli/arm32/arm64/allwinner/rockchip. See [programming](wiki/Dev-Programming-Toolchains.md) and [embedded](wiki/Dev-Embedded-Toolchains.md).

The [Chinese README](README.md) owns the host matrix, directory map and topic index to avoid duplicated maintenance. Agent rules: [agent.md](agent.md), [skill.md](skill.md); open issues: [TODO.md](TODO.md).

<div align="center">
  <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/footers/gray0_ctp_on_line.svg" alt="Catppuccin Footer" />
  <br />
  <sub>Maintained by <a href="https://github.com/ZiYyyun">ZiYyun</a> · NixOS 26.05 + Lix + Catppuccin Mocha</sub>
</div>
