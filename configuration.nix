# 全机共享的系统配置，所有 host 都会 import。

{ pkgs, ... }:

{
  # 国内镜像优先，自建 Cachix 补充，官方 cache 兜底。
  nix.settings.substituters = [
    "https://mirror.sjtu.edu.cn/nix-channels/store"
    "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store"
    "https://mirrors.ustc.edu.cn/nix-channels/store"
    "https://ziyun-nixos.cachix.org"
    "https://cache.nixos.org/"
  ];
  # 追加 Cachix 公钥，保留 NixOS 官方信任的签名密钥。
  nix.settings.extra-trusted-public-keys = [
    "ziyun-nixos.cachix.org-1:HxJ1sNdcIchsKuyKZManps3HlSmT86q6H9nEtVNx4nc="
  ];
  nix.settings.connect-timeout = 30;
  nix.settings.download-attempts = 10;
  nix.settings.http-connections = 4;
  nix.settings.stalled-download-timeout = 60;
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.package = pkgs.lix;

  # eudic 上游重发过 deb，nixpkgs 固定 hash 已失效，待其更新后删除本覆盖。
  nixpkgs.overlays = [
    (final: prev: {
      eudic = prev.eudic.overrideAttrs (old: {
        src = prev.fetchurl {
          name = "eudic.deb";
          url = old.src.url;
          hash = "sha256-3R+qsBlAy/igGabYE+LvHwtQ32XrrNyWk5pNnwtNKJI=";
        };
        # 重发的 deb 还带 libdc1394，需补 libusb。
        buildInputs = (old.buildInputs or [ ]) ++ [ prev.libusb1 ];
      });

      # VSCode 1.144 把自带 ripgrep 移到 node_modules.asar.unpacked 下，
      # 而 nixpkgs 的 postPatch 仍按旧路径处理会失败，这里改写路径。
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

  # 中文字体：Wine 应用（飞秋、红蜘蛛）与整体中文渲染都需要。
  fonts.packages = with pkgs; [
    wqy_zenhei
    noto-fonts-cjk-sans
    # Mononoki：等宽代码字体（eclipse/codeblocks 用）。
    mononoki
    # JetBrainsMono Nerd Font：终端图标（starship / WezTerm）。
    nerd-fonts.jetbrains-mono
    # Nunito（西文）+ MiSans（中文，小米官方，仓库自打包）。
    nunito
    (pkgs.callPackage ./packages/custom/source/misans { })
    # MS 核心字体：学校 Word 文档普遍用 Times New Roman，微软允许免费分发。
    corefonts
    # Windows 中文办公字体（宋体/雅黑等，有版权）：仓库只存下载地址与 sha256，
    # 构建时按哈希下载，重装系统可复现。
    (pkgs.callPackage ./packages/custom/source/windows-office-fonts { })
  ];

  # 回退链：西文 Nunito、中文 MiSans/Noto，等宽 JetBrainsMono；
  # 中文务必写 SC，否则会落到日文字形。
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
  };

  users.users."ziyun" = {
    isNormalUser = true;
    description = "ziyun";
    # dialout：USB 串口烧录（ESP/STM/LuatOS）需要。
    extraGroups = [ "networkmanager" "wheel" "dialout" ];
  };

  programs.firefox.enable = true;

  nixpkgs.config = {
    allowUnfree = true;
    # winboat（electron-40）与 koodo-reader（electron-41）需要放行。
    permittedInsecurePackages = [
      "electron-40.10.5"
      "electron-41.10.7"
      # EIDE 只认 .NET 6（已 EOL），仅用于其自身的运行时探测与内置工具。
      "dotnet-runtime-6.0.36"
    ];
  };

  services.openssh.enable = true;

  # 飞秋走 UDP/TCP 2425；红蜘蛛教师端 TCP 1688 + UDP 1688-1691，需放行入站。
  networking.firewall.allowedUDPPorts = [ 2425 1688 1689 1690 1691 ];
  networking.firewall.allowedTCPPorts = [ 2425 1688 ];

  # 每周自动更新（只 update-input nixpkgs 再 switch），不自动重启；
  # 日志 journalctl -u nixos-upgrade，内核更新后手动选时机 reboot。
  system.autoUpgrade = {
    enable = true;
    flake = "/home/ziyun/Documents/GitHub/ZiYyun-NixOSConfiguration";
    dates = "weekly";
    # 只更新 nixpkgs，其余 github 输入保持锁定。
    flags = [ "--update-input" "nixpkgs" ];
    allowReboot = false;
  };

  system.stateVersion = "26.05";
}
