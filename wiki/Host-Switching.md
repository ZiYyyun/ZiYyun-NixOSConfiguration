# Host Switching

This repository exposes multiple NixOS host entries from `flake.nix`.

## Available Hosts

| Host | Host File | Purpose |
|---|---|---|
| `niri-default` | `hosts/Dektop/niri-default/default.nix` | Generic desktop using the shared KDE/Niri stack |
| `desktop-default` | `hosts/Dektop/desktop-default/default.nix` | Generic desktop using the shared KDE/Niri stack |
| `nec-m720q` | `hosts/Dektop/NEC-M720q/default.nix` | NEC PC-MKL31CZG3 (ThinkCentre M720q Tiny), KDE/Niri + WinBoat + WayDroid |
| `x270` | `hosts/Laptop/ThinkPad-x270/default.nix` | Lenovo ThinkPad X270 |
| `x230` | `hosts/Laptop/ThinkPad-x230i/default.nix` | Lenovo ThinkPad X230i, using the official X230 profile |
| `p14s` | `hosts/Laptop/ThinkPad-P14s/default.nix` | Lenovo ThinkPad P14s Gen 5 Intel |
| `xiaomi-book-air13` | `hosts/Laptop/Xiaomi-Book-Air13/default.nix` | Xiaomi Book Air 13 (2022) |

## Test A Host

Use `test` before switching the real system:

```bash
sudo nixos-rebuild test --flake .#xiaomi-book-air13
```

## Switch A Host

After the test build succeeds:

```bash
sudo nixos-rebuild switch --flake .#xiaomi-book-air13
```

## Build Without Activating

Build a host's complete system closure without activating it:

```bash
nix build .#nixosConfigurations.xiaomi-book-air13.config.system.build.toplevel
```

> Note: When adding or editing Nix files inside a Git-backed flake, stage new files with `git add` first (or evaluate via `path:.#...`), otherwise Nix ignores untracked files.

## Hardware Profiles

The ThinkPad host files import profiles from `nixos-hardware`:

```nix
inputs.nixos-hardware.nixosModules.lenovo-thinkpad-x270
inputs.nixos-hardware.nixosModules.lenovo-thinkpad-x230
inputs.nixos-hardware.nixosModules.lenovo-thinkpad-p14s-intel-gen5
```

`x230` intentionally uses `lenovo-thinkpad-x230`, because `nixos-hardware` does not provide a separate X230i profile.

There is no upstream Xiaomi Book Air profile. That host composes the generic
Intel CPU, laptop, and SSD profiles, then applies device-specific settings from
`modules/system/hardware/xiaomi-book-air13.nix`.

Similarly, `nec-m720q` (NEC PC-MKL31CZG3, rebranded Lenovo ThinkCentre M720q Tiny)
follows the official `nixos-hardware` modules (`"${inputs.nixos-hardware}/common/cpu/intel/coffee-lake"`,
`common-pc`, and `common-pc-ssd`), plus incremental additions in
`modules/system/hardware/nec-m720q.nix` (firmware/Bluetooth, `thermald`, `zramSwap`, `fwupd`),
UEFI `systemd-boot` (`hosts/common/boot/uefi.nix`), and `mkDefault` label-based mounts
(`/dev/disk/by-label/nixos` and `/dev/disk/by-label/boot`).
For a fresh single-OS UEFI install on the NVMe disk, format `/boot` with a lowercase label
`boot` (`mkfs.fat -F 32 -n boot ...`, recommended ESP ≥ 512 MiB) and `/` with `nixos`
(`mkfs.ext4 -L nixos ...`), or replace the `device` lines in
`hosts/Dektop/NEC-M720q/hardware-configuration.nix` with the real UUIDs from `lsblk -f`.

Except for `xiaomi-book-air13` (which uses GNOME + Niri via `gnome.nix` + `niri.nix`),
all graphical hosts (including `nec-m720q`) import `modules/system/desktop/workstation.nix`
so KDE Plasma 6, Niri, SDDM, and their Home Manager configuration stay consistent
(Noctalia is currently commented out in `workstation.nix` due to an upstream `dirtyShortRev` bug).

For the current X230i disk layout, the NTFS disk labeled `系统` is not part of
the NixOS installation. The `x230` profile mounts root and swap by
UUID and installs legacy GRUB to `/dev/sdb`.
