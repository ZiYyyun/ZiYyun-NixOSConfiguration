# ZiYyun’s NixOS Configuration

[中文: full reference](README.md) · [日本語](README.ja.md)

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
