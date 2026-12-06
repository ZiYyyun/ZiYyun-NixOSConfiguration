# Edit this configuration file to define what should be installed on
# your system. Help is available in configuration.nix(5) and in the
# NixOS manual, accessible by running nixos-help.

{ pkgs, ... }:

{
  # Prefer domestic university mirrors, with the official cache as fallback.
  nix.settings.substituters = [
    "https://mirror.sjtu.edu.cn/nix-channels/store"
    "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store"
    "https://mirrors.ustc.edu.cn/nix-channels/store"
    "https://cache.nixos.org/"
  ];
  nix.settings.connect-timeout = 30;
  nix.settings.download-attempts = 10;
  nix.settings.http-connections = 4;
  nix.settings.stalled-download-timeout = 60;
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.package = pkgs.lix;

  # eudic 13.5.2 was re-uploaded upstream after the nixpkgs 26.05 pin, so the
  # hash in nixpkgs no longer matches the downloaded deb. Remove this override
  # once nixpkgs carries the updated hash.
  nixpkgs.overlays = [
    (final: prev: {
      eudic = prev.eudic.overrideAttrs (old: {
        src = prev.fetchurl {
          name = "eudic.deb";
          url = old.src.url;
          hash = "sha256-3R+qsBlAy/igGabYE+LvHwtQ32XrrNyWk5pNnwtNKJI=";
        };
        # The re-uploaded deb also bundles libdc1394, which needs libusb.
        buildInputs = (old.buildInputs or [ ]) ++ [ prev.libusb1 ];
      });

      # VSCode 1.144 moved its bundled ripgrep from
      # resources/app/node_modules/@vscode/ripgrep/bin/rg to
      # resources/app/node_modules.asar.unpacked/@vscode/ripgrep-universal/bin/linux-x64/rg,
      # but nixpkgs' postPatch still rm+symlinks the old path and fails.
      # Rewrite the path; remove once nixpkgs fixes it upstream.
      vscode = prev.vscode.overrideAttrs (
        old:
        {
          postPatch = builtins.replaceStrings [
            "resources/app/node_modules/@vscode/ripgrep/bin/rg"
          ] [
            "resources/app/node_modules.asar.unpacked/@vscode/ripgrep-universal/bin/linux-x64/rg"
          ] old.postPatch;
        }
      );
    })
  ];

  networking.hostName = "nixos";
  # networking.wireless.enable = true;

  # Configure network proxy if necessary.
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  networking.networkmanager.enable = true;

  time.timeZone = "Asia/Shanghai";

  i18n.defaultLocale = "zh_CN.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "zh_CN.UTF-8";
    LC_IDENTIFICATION = "zh_CN.UTF-8";
    LC_MEASUREMENT = "zh_CN.UTF-8";
    LC_MONETARY = "zh_CN.UTF-8";
    LC_NAME = "zh_CN.UTF-8";
    LC_NUMERIC = "zh_CN.UTF-8";
    LC_PAPER = "zh_CN.UTF-8";
    LC_TELEPHONE = "zh_CN.UTF-8";
    LC_TIME = "zh_CN.UTF-8";
  };

  # CJK fonts: required for Chinese text in Wine apps (FeiQ, 红蜘蛛) and
  # generally for correct Chinese rendering.
  fonts.packages = with pkgs; [
    wqy_zenhei
    noto-fonts-cjk-sans
    # Mononoki：等宽代码字体（eclipse/codeblocks 编辑器字体美化用）
    mononoki
    # JetBrainsMono Nerd Font：终端美化用（starship 图标 / Ghostty）
    nerd-fonts.jetbrains-mono
    # 全局 UI 字体：Nunito（西文圆润）+ MiSans（中文圆润，小米官方，仓库自打包）
    nunito
    (pkgs.callPackage ./packages/custom/source/misans { })
  ];

  # 系统默认字体（fontconfig 回退链）：西文用 Nunito，中文落到 MiSans，
  # 等宽走 JetBrainsMono Nerd Font，中文回退到 Noto Sans Mono CJK **SC**
  # （不写死 SC 的话会落到 JP 变体，中文字形是日文写法）。
  # 之前只设了 sans/serif，monospace 实际回落到 DejaVu Sans Mono。
  fonts.fontconfig.defaultFonts = {
    sansSerif = [ "Nunito" "MiSans" "Noto Sans CJK SC" ];
    serif = [ "Nunito" "MiSans" "Noto Serif CJK SC" ];
    monospace = [ "JetBrainsMono Nerd Font" "Noto Sans Mono CJK SC" ];
  };

  services.xserver.xkb = {
    layout = "cn";
    variant = "";
  };

  services.printing.enable = true;

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # jack.enable = true;
  };

  # services.xserver.libinput.enable = true;

  users.users."ziyun" = {
    isNormalUser = true;
    description = "ziyun";
    # dialout：访问 USB 串口设备（/dev/ttyUSB*、/dev/ttyACM*），
    # 嵌入式开发（LuatOS/ESP/STM 等）烧录调试需要。
    extraGroups = [ "networkmanager" "wheel" "dialout" ];
  };

  programs.firefox.enable = true;

  nixpkgs.config = {
    allowUnfree = true;
    # Required by winboat (electron-40) and koodo-reader (electron-41)
    # after the 2026-08 / 2026-10 flake updates.
    permittedInsecurePackages = [
      "electron-40.10.5"
      "electron-41.10.7"
    ];
  };

  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  services.openssh.enable = true;

  # FeiQ (飞秋) LAN discovery uses UDP 2425 (IPMSG-compatible protocol) with
  # subnet broadcasts; allow inbound so classmates' replies reach us. TCP 2425
  # is used for file transfer.
  # 红蜘蛛 (Red Spider) 教师端广播：默认频道 1 使用 TCP 1688 + UDP 1688-1691
  # （见 www.3000soft.net/products/redspider-firewall.htm）。
  networking.firewall.allowedUDPPorts = [ 2425 1688 1689 1690 1691 ];
  networking.firewall.allowedTCPPorts = [ 2425 1688 ];

  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # networking.firewall.enable = false;

  # 每周自动更新系统（nix flake update + nixos-rebuild switch，不自动重启）。
  # nixpkgs 输入走 TUNA git 镜像，无需访问 github.com；内核更新后手动
  # 选择合适时机 reboot。日志：journalctl -u nixos-upgrade。
  system.autoUpgrade = {
    enable = true;
    flake = "/home/ziyun/Documents/GitHub/ZiYyun-NixOSConfiguration";
    dates = "weekly";
    # 先更新 flake.lock 里的 nixpkgs 再构建（其余 github 输入保持锁定不动）。
    flags = [ "--update-input" "nixpkgs" ];
    allowReboot = false;  # 内核更新后不自动重启，避免打断工作
  };

  system.stateVersion = "26.05";
}
