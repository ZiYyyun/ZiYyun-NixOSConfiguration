{
  description = "ZiYyun NixOS configuration";

  inputs = {
    # github 不可达，故走 TUNA 的 nixpkgs git 镜像并钉死 rev；channel tarball
    # 可能被重打包导致 narHash 校验失败，不能用镜像 tarball。
    nixpkgs.url = "git+https://mirrors.tuna.tsinghua.edu.cn/git/nixpkgs.git?ref=nixos-26.05";

    # nixos-unstable：只补 cc-switch 等在稳定分支还没有的包，经 ghfast.top 钉死 rev。
    nixpkgs-unstable.url = "https://ghfast.top/https://github.com/NixOS/nixpkgs/archive/1c89083e451e891152365b799595cf7790a43325.tar.gz";

    # 以下输入同样因 github 不可达，经 ghfast.top 代理钉死 rev。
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

    # Home Manager 与 nixvim。
    home-manager.url = "https://ghfast.top/https://github.com/nix-community/home-manager/archive/24f2190587513b9c2f73db112a17844ae912d965.tar.gz";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    nixvim.url = "https://ghfast.top/https://github.com/nix-community/nixvim/archive/4836e77b1798cd42e2de28593bec4c1788da08f5.tar.gz";
    nixvim.inputs.flake-parts.follows = "flake-parts";
    nixvim.inputs.nixpkgs.follows = "nixpkgs";
    nixvim.inputs.systems.follows = "systems";

    # ESP-IDF/esp-dev 需要 python310（26.05 已移除），故单独用 nixpkgs 25.11，
    # 不跟随上面的 26.05；同样经 ghfast.top 钉死 rev。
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
        config = {
          allowUnfree = true;
          # EIDE 等厂商工具仍需 .NET 6（已 EOL），系统配置已放行同版本。
          permittedInsecurePackages = [ "dotnet-runtime-6.0.36" ];
          # nrfutil 依赖 SEGGER J-Link，需显式接受许可。
          segger-jlink.acceptLicense = true;
        };
      };
      unstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };

      # 独立打包的应用，flake 输出与 Home Manager 共用。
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

      # ESP32 统一 shell：esp-dev 叠加旧的烧录/串口工具；ecdsa 0.19.1 在 25.11 需放行。
      espPkgs = import nixpkgs-esp {
        inherit system;
        overlays = [ inputs.nixpkgs-esp-dev.overlays.default ];
        config.permittedInsecurePackages = [
          "python3.13-ecdsa-0.19.1"
        ];
      };
      # esp shell 定义在 dev_toolchains/embedded/esp.nix，由这里传入 25.11 的 espPkgs。
      espShell = import ./dev_toolchains/embedded/esp.nix {
        pkgs = espPkgs;
        mkEmbeddedMcuShell = import ./dev_toolchains/libs/embedded-mcu-shell.nix;
      };
    in
    {
      nixosConfigurations.niri-default = mkSystem [
        ./hosts/Dektop/niri-default
      ];

      nixosConfigurations.desktop-default = mkSystem [
        ./hosts/Dektop/desktop-default
      ];

      nixosConfigurations.x270 = mkSystem [
        ./hosts/Laptop/ThinkPad-x270
      ];

      nixosConfigurations.x230 = mkSystem [
        ./hosts/Laptop/ThinkPad-x230i
      ];

      nixosConfigurations.p14s = mkSystem [
        ./hosts/Laptop/ThinkPad-P14s
      ];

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
        # Lua（含 C 工具链，供 LuatOS 脚本/原生模块）。
        lua = mkDevShell ./dev_toolchains/compilers/lua.nix;

        stm = mkDevShell ./dev_toolchains/embedded/stm.nix;
        esp = espShell;
        nordic = mkDevShell ./dev_toolchains/embedded/nordic.nix;
        segger = mkDevShell ./dev_toolchains/embedded/segger.nix;
        # 合宙 LuatOS（Air101/Air103/ESP32C3/Air32F103 等）。
        luatos = mkDevShell ./dev_toolchains/embedded/luatos.nix;

        # 杰理 AC69/AC79 蓝牙音频 SoC，工具链需手动装到 /opt/jieli。
        jieli = mkDevShell ./dev_toolchains/embedded/jieli.nix;

        arm32 = mkDevShell ./dev_toolchains/embedded/arm32.nix;
        arm64 = mkDevShell ./dev_toolchains/embedded/arm64.nix;
        allwinner = mkDevShell ./dev_toolchains/embedded/allwinner.nix;
        rockchip = mkDevShell ./dev_toolchains/embedded/rockchip.nix;
      };

      # 独立打包的应用，也可 nix run。
      packages.${system} = customPackages;
    };
}
