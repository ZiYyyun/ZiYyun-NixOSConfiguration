{
  description = "ZiYyun NixOS configuration";

  inputs = {
    # Keep nixpkgs pinned by Git revision. Fetched from TUNA's git mirror of
    # NixOS/nixpkgs because github.com is unreachable from this network; a git
    # mirror keeps the same commit/narHash semantics as the official repo (do
    # NOT use channel tarball mirrors here — they can be re-packed and then
    # fail narHash verification during installation).
    nixpkgs.url = "git+https://mirrors.tuna.tsinghua.edu.cn/git/nixpkgs.git?ref=nixos-26.05";

    # Unstable channel for packages that haven't been backported to the stable
    # branch yet (e.g. cc-switch). Exposed to modules as the `unstable` argument.
    # Pinned to a specific revision via a GitHub proxy because github.com is
    # unreachable from this network. To bump it, replace the rev below with the
    # current `nixos-unstable` HEAD (see `git ls-remote` on the proxy).
    nixpkgs-unstable.url = "https://ghfast.top/https://github.com/NixOS/nixpkgs/archive/1c89083e451e891152365b799595cf7790a43325.tar.gz";

    # System integration modules. Like nixpkgs-unstable, these are pinned to
    # concrete revisions via the ghfast.top GitHub proxy because github.com is
    # unreachable from this network. To bump one, replace its rev with the
    # upstream HEAD and run `nix flake update <input>`.
    flake-parts.url = "https://ghfast.top/https://github.com/hercules-ci/flake-parts/archive/024633cd702b10285db5cb19b40ad48d2399ba60.tar.gz";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs-lib";
    nixpkgs-lib.url = "https://ghfast.top/https://github.com/nix-community/nixpkgs.lib/archive/bdfc468264d9078f56dcf98d6b4e37f539d37399.tar.gz";
    systems.url = "https://ghfast.top/https://github.com/nix-systems/default/archive/d36eeed142f88b5a636f2e3856a53c61654cf29b.tar.gz";
    nix-flatpak.url = "https://ghfast.top/https://github.com/gmodena/nix-flatpak/archive/f1f045fc8b35ff59f88982c1752d3f3a42ca6a61.tar.gz";
    vscode-server.url = "https://ghfast.top/https://github.com/nix-community/nixos-vscode-server/archive/442c629540ed1e85cd2aed813a65b7eaa7ff27c5.tar.gz";
    vscode-server.inputs.flake-parts.follows = "flake-parts";
    nixos-hardware.url = "https://ghfast.top/https://github.com/NixOS/nixos-hardware/archive/04c6b94fa104bc23650983a4513aea196794d321.tar.gz";
    nixos-hardware.inputs.nixpkgs.follows = "nixpkgs";
    noctalia.url = "https://ghfast.top/https://github.com/noctalia-dev/noctalia/archive/ec13cd01a9c2e2ef215da9d90e6933e1b113b9a6.tar.gz";
    noctalia.inputs.nixpkgs.follows = "nixpkgs";

    # Home Manager.
    home-manager.url = "https://ghfast.top/https://github.com/nix-community/home-manager/archive/24f2190587513b9c2f73db112a17844ae912d965.tar.gz";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    nixvim.url = "https://ghfast.top/https://github.com/nix-community/nixvim/archive/4836e77b1798cd42e2de28593bec4c1788da08f5.tar.gz";
    nixvim.inputs.flake-parts.follows = "flake-parts";
    nixvim.inputs.nixpkgs.follows = "nixpkgs";
    nixvim.inputs.systems.follows = "systems";

    # ESP-IDF development (VSCode + idf.py). github.com is unreachable from
    # this network, so inputs are pinned via the ghfast.top proxy like
    # nixpkgs-unstable. esp-dev is written against nixpkgs 25.11 (needs
    # python310, which 26.05 dropped), so it gets its own nixpkgs-esp input
    # instead of following our 26.05. To bump, replace the revs with current
    # HEADs of:
    #   github:mirrexagon/nixpkgs-esp-dev
    #   github:numtide/flake-utils
    #   NixOS/nixpkgs branch nixos-25.11
    nixpkgs-esp.url = "https://ghfast.top/https://github.com/NixOS/nixpkgs/archive/b6018f87da91d19d0ab4cf979885689b469cdd41.tar.gz";
    nixpkgs-esp-dev.url = "https://ghfast.top/https://github.com/mirrexagon/nixpkgs-esp-dev/archive/5287d6e1ca9e15ebd5113c41b9590c468e1e001b.tar.gz";
    nixpkgs-esp-dev.inputs.nixpkgs.follows = "nixpkgs-esp";
    nixpkgs-esp-dev.inputs.flake-utils.follows = "flake-utils";
    flake-utils.url = "https://ghfast.top/https://github.com/numtide/flake-utils/archive/11707dc2f618dd54ca8739b309ec4fc024de578b.tar.gz";
  };

  outputs =
    { nixpkgs, nixpkgs-unstable, nixpkgs-esp, nixpkgs-esp-dev, home-manager, nix-flatpak, vscode-server, nixos-hardware, ... }@inputs:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      unstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };

      # Independently packaged applications shared by flake outputs and Home
      # Manager. Keep package registration out of the system configuration.
      customPackages = import ./packages/custom { inherit pkgs; };

      homeManagerModule = {
        home-manager.backupFileExtension = "hm-backup";
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.extraSpecialArgs = { inherit unstable customPackages; };
        home-manager.users.ziyun = { ... }: {
          imports = [
            vscode-server.homeModules.default
            inputs.nixvim.homeModules.nixvim
            ./modules/home
            ./packages/home
          ];
        };
      };

      commonModules = [
        /* Modules */
        home-manager.nixosModules.home-manager
        homeManagerModule

        inputs.noctalia.nixosModules.default

        ./configuration.nix

        ./modules/system
        ./packages/system

      ];

      mkSystem = extraModules: nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs unstable; };
        modules = commonModules ++ extraModules;
      };

      mkDevShell = path: import path { inherit pkgs unstable; };

      # ===== ESP32 unified shell =====
      # esp-idf-full (framework + all toolchains, from mirrexagon/nixpkgs-esp-dev)
      # merged with the flashing/serial tools of the old `esp` shell.
      # Built against nixpkgs 25.11 (nixpkgs-esp): esp-dev needs python310,
      # which 26.05 dropped; its own ecdsa 0.19.1 whitelist matches 25.11 too.
      espPkgs = import nixpkgs-esp {
        inherit system;
        overlays = [ inputs.nixpkgs-esp-dev.overlays.default ];
        config.permittedInsecurePackages = [
          "python3.13-ecdsa-0.19.1"
        ];
      };
      # esp 定义在独立文件 dev_toolchains/embedded/esp.nix（与 stm/nordic 同构）。
      # 它需要 espPkgs（25.11 + esp-dev overlay），见该文件头注释。
      espShell = import ./dev_toolchains/embedded/esp.nix {
        pkgs = espPkgs;
        mkEmbeddedMcuShell = import ./dev_toolchains/libs/embedded-mcu-shell.nix;
      };
    in
    {
      # 台式机。
      nixosConfigurations.niri-default = mkSystem [
        ./hosts/Dektop/niri-default
      ];

      nixosConfigurations.desktop-default = mkSystem [
        ./hosts/Dektop/desktop-default
      ];

      # 笔记本。
      nixosConfigurations.x270 = mkSystem [
        ./hosts/Laptop/ThinkPad-x270
      ];

      nixosConfigurations.x230 = mkSystem [
        ./hosts/Laptop/ThinkPad-x230i
      ];

      nixosConfigurations.p14s = mkSystem [
        ./hosts/Laptop/ThinkPad-P14s
      ];

      # 小米翻转本 Xiaomi Book Air 13（2022，Alder Lake）。
      nixosConfigurations.xiaomi-book-air13 = mkSystem [
        ./hosts/Laptop/Xiaomi-Book-Air13
      ];

      devShells.${system} = {
        default = mkDevShell ./dev_toolchains/compilers/c-cpp.nix;

        c = mkDevShell ./dev_toolchains/compilers/c-cpp.nix;
        cpp = mkDevShell ./dev_toolchains/compilers/c-cpp.nix;
        c-cpp = mkDevShell ./dev_toolchains/compilers/c-cpp.nix;
        rust = mkDevShell ./dev_toolchains/compilers/rust.nix;
        python = mkDevShell ./dev_toolchains/compilers/python.nix;
        node = mkDevShell ./dev_toolchains/compilers/node.nix;
        go = mkDevShell ./dev_toolchains/compilers/go.nix;
        java = mkDevShell ./dev_toolchains/compilers/java.nix;
        dotnet = mkDevShell ./dev_toolchains/compilers/dotnet.nix;
        # Lua 语言开发（含 C 工具链；LuatOS 脚本/原生模块）。
        lua = mkDevShell ./dev_toolchains/compilers/lua.nix;

        stm = mkDevShell ./dev_toolchains/embedded/stm.nix;
        # Unified ESP32 shell: ESP-IDF + flashing/serial tools (see let above).
        esp = espShell;
        nordic = mkDevShell ./dev_toolchains/embedded/nordic.nix;
        segger = mkDevShell ./dev_toolchains/embedded/segger.nix;
        # 合宙 LuatOS（Air101/Air103/ESP32C3/Air32F103 等）开发环境。
        luatos = mkDevShell ./dev_toolchains/embedded/luatos.nix;

        # 杰理（Jieli）AC69/AC79 蓝牙音频 SoC 开发环境（工具链需手动装到 /opt/jieli）。
        jieli = mkDevShell ./dev_toolchains/embedded/jieli.nix;

        arm32 = mkDevShell ./dev_toolchains/embedded/arm32.nix;
        arm64 = mkDevShell ./dev_toolchains/embedded/arm64.nix;
        allwinner = mkDevShell ./dev_toolchains/embedded/allwinner.nix;
        rockchip = mkDevShell ./dev_toolchains/embedded/rockchip.nix;
      };

      # Independently packaged applications, also available through `nix run`.
      packages.${system} = customPackages;
    };
}
