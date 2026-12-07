/**
 * File: gnome.nix
 * Description: GNOME desktop stack for hosts that do not use the shared
 *   KDE/Niri stack, but keep the repository's SDDM login theme.
 *
 * 与 kde.nix / niri.nix 互斥的部分只是 Plasma6 本身：一个 host 只能有一个
 * 桌面会话管理器，所以本模块不放进 workstation.nix，由需要的 host 单独 import。
 *
 * 显示管理器仍用 SDDM（不是 GDM），这样登录界面保持 sddm-astronaut 主题，
 * 与其它机器一致；SDDM 能正常列出 GNOME / Niri 的 wayland 会话。
 */
{ config, pkgs, ... }:

let
  # 壁纸（桌面 + 登录页共用同一张，换壁纸只改这一行）。
  # 现在放的是 Catppuccin Mocha 官方壁纸，与仓库的 Catppuccin 配色统一；
  # 换成自己的图时，把这里的路径替换成新文件（放 dotfiles/wallpapers/ 下即可）。
  wallpaper = pkgs.nixos-artwork.wallpapers.catppuccin-mocha.gnomeFilePath;
in
{
  services.xserver.enable = true;

  # 沿用仓库统一的 SDDM（主题由 modules/system/services/sddm.nix 提供）。
  # 不用 GDM：GNOME 只是会话之一，登录界面不该跟着换。
  services.displayManager.sddm.enable = true;
  services.desktopManager.gnome.enable = true;

  # 注意：SDDM 的登录主题不在这里改（保持各机统一，只由 sddm.nix 的缩放
  # 覆盖负责）。GNOME 侧「登录样式」的界面是锁屏，壁纸见下方
  # org/gnome/desktop/screensaver。

  # GNOME Wayland 会话需要图形加速（等价于 niri.nix 里的设置）。
  hardware.graphics.enable = true;

  # GNOME 默认不显示传统托盘图标，fcitx5 的输入法状态图标需要 appindicator；
  # dash-to-dock 提供常驻 dock（扩展设置见下方 dconf）。
  services.desktopManager.gnome.extraGSettingsOverrides = ''
    [org.gnome.shell]
    enabled-extensions=['appindicatorsupport@rgcjonas.gmail.com', 'dash-to-dock@micxgx.gmail.com']
  '';

  # 小米翻转本的自动旋转：GNOME 直接消费 iio-sensor-proxy
  # （hardware.sensor.iio.enable，见 modules/system/hardware/xiaomi-book-air13.nix）。

  environment.systemPackages = with pkgs; [
    gnome-tweaks
    gnomeExtensions.appindicator
    gnomeExtensions.dash-to-dock
    # 把壁纸包本身加入闭包，防止 nix-collect-garbage 把它的 store 路径回收
    # （dconf / SDDM 配置里只记录了绝对路径字符串，不会被 GC 视为引用）。
    nixos-artwork.wallpapers.catppuccin-mocha
  ];

  # ── GNOME 会话级设置（只作用于本 host，写进 ~/.config/dconf/user）──
  # 1) Ctrl+Alt+T 打开 GNOME Console（kgx，GNOME 50 的默认终端）：
  #    GNOME 没有内置该项，media-keys 的 custom-keybindings 需要先登记路径，
  #    再给该路径写 name/command/binding。
  # 2) 等宽字体：默认值 'Hack 10' 在本机没装 Hack，fontconfig 会回退到
  #    MiSans（比例字体），终端里每个拉丁字母被塞进等宽格 → 出现
  #    "A p p l i c a t i o n s" 那样的空隙。改成已安装的
  #    JetBrainsMono Nerd Font **Mono**（Mono 变体保证所有字形同宽，
  #    图标也不会撑宽单元格）；中文由 fontconfig 的 monospace 链回退到
  #    Noto Sans Mono CJK SC（见 configuration.nix）。
  # 3) 桌面壁纸：与锁屏共用同一张图。
  # 4) dash-to-dock：常驻显示（dock-fixed）+ 延伸至屏幕边缘（extend-height），
  #    即不自动隐藏的完整 dock。
  home-manager.users.ziyun.dconf.settings = {
    "org/gnome/settings-daemon/plugins/media-keys" = {
      custom-keybindings = [
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/terminal/"
      ];
    };
    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/terminal" = {
      name = "Terminal";
      # GNOME Console（kgx）是 GNOME 50 的默认终端。
      command = "${pkgs.gnome-console}/bin/kgx";
      binding = "<Control><Alt>t";
    };
    "org/gnome/desktop/interface" = {
      # 用 Mono 变体：所有字形（含 Nerd Font 图标）宽度一致，
      # 终端列对齐才不会错位。
      monospace-font-name = "JetBrainsMono Nerd Font Mono 12";
    };
    "org/gnome/desktop/background" = {
      picture-uri = "file://${wallpaper}";
      picture-uri-dark = "file://${wallpaper}";
      picture-options = "zoom";
    };
    # 锁屏壁纸（Super+L / 合盖唤醒后的界面）。GNOME 50 的 lockscreen
    # 直接复用这里的 picture-uri；不写的话会回退到 Adwaita 默认壁纸。
    "org/gnome/desktop/screensaver" = {
      picture-uri = "file://${wallpaper}";
      picture-uri-dark = "file://${wallpaper}";
      picture-options = "zoom";
    };
    # 扩展启用状态也写进用户 dconf：上面的 extraGSettingsOverrides 只是
    # 系统级「默认值」，一旦 dconf 里存在同名键（例如在 GNOME Tweaks 里
    # 手动改过），用户值会覆盖系统默认，导致扩展时有时无。这里显式固化。
    "org/gnome/shell" = {
      enabled-extensions = [
        "appindicatorsupport@rgcjonas.gmail.com"
        "dash-to-dock@micxgx.gmail.com"
      ];
      disabled-extensions = [ ];
    };
    "org/gnome/shell/extensions/dash-to-dock" = {
      dock-position = "BOTTOM";
      # 常驻：不自动隐藏、不固定也不隐藏，始终显示。
      dock-fixed = true;
      autohide = false;
      # 延伸至屏幕边缘：dock 撑满整条底边（而非居中一小段）。
      extend-height = true;
      height-fraction = 1.0;
      # 视觉：贴合仓库的深色 Catppuccin 风格，半透明底。
      background-opacity = 0.85;
      transparency-mode = "FIXED";
      show-show-apps-button = true;
      running-indicator-style = "DOTS";
    };
  };
}
