# ZiYyun の NixOS 設定

[中文・詳細ガイド](README.md) · [English](README.en.md)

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
