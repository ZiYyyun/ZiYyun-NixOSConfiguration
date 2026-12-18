# gnome.nix：GNOME 桌面栈（与 kde/niri 互斥，按 host 单独 import）。
{ config, pkgs, unstable, ... }:

let
  # 壁纸拷进 store，dconf 只存不可变路径，仓库改名也不会失效。
  # cp 第二参数必须写全文件名，否则会变成 <hash>-xxx.jpg，GNOME 回落成纯色背景。
  wallpapers = pkgs.runCommand "ziyun-wallpapers" { } ''
    mkdir -p $out/share/wallpapers
    cp ${../../../wallpaper/wallpaperMain_light.jpg} $out/share/wallpapers/wallpaperMain_light.jpg
    cp ${../../../wallpaper/login.jpg} $out/share/wallpapers/login.jpg
  '';

  desktopWallpaper = "${wallpapers}/share/wallpapers/wallpaperMain_light.jpg";
  lockWallpaper = "${wallpapers}/share/wallpapers/login.jpg";
in
{
  services.xserver.enable = true;

  # 不用 GDM：GNOME 只是可选会话，登录界面不该跟着换。
  services.displayManager.sddm.enable = true;
  services.desktopManager.gnome.enable = true;

  # GNOME Wayland 会话需要图形加速（等价于 niri.nix 里的设置）。
  hardware.graphics.enable = true;

  # kimpanel 接管 fcitx5 在 Wayland 的候选框，不装则无候选窗（uuid 必须为 kimpanel@kde.org）；
  # appindicator 给 fcitx5 托盘图标；eye-on-cursor 替代已停更的 Eye and Mouse Extended。
  services.desktopManager.gnome.extraGSettingsOverrides = ''
    [org.gnome.shell]
    enabled-extensions=['appindicatorsupport@rgcjonas.gmail.com', 'dash-to-dock@micxgx.gmail.com', 'kimpanel@kde.org', 'eye-on-cursor@djinnalexio.github.io', 'Vitals@CoreCoding.com', 'yakuake-extension@kde.org']
  '';

  # 小米翻转本的自动旋转：GNOME 直接消费 iio-sensor-proxy（见 xiaomi-book-air13.nix）。

  environment.systemPackages = with pkgs; [
    gnome-tweaks
    gnomeExtensions.appindicator
    gnomeExtensions.dash-to-dock
    # fcitx5 的 Wayland 输入法面板（候选框），uuid kimpanel@kde.org
    gnomeExtensions.kimpanel
    # 眼睛跟随鼠标 + 指针指示器，uuid eye-on-cursor@djinnalexio.github.io
    gnomeExtensions.eye-on-cursor
    # 顶栏 CPU / 内存 / 网速，uuid Vitals@CoreCoding.com
    gnomeExtensions.vitals
    # 下拉式终端（Yakuake 风格），uuid yakuake-extension@kde.org
    gnomeExtensions.yakuake
    # 多输出包，必须选具体 output，默认 out 是空的
    catppuccin-cursors.mochaMauve
    # 加入闭包，否则 dconf 里记的路径会被 GC 回收
    wallpapers
  ];

  # GNOME 会话级 dconf：快捷键、字体、壁纸、dock。
  home-manager.users.ziyun.dconf.settings = {
    "org/gnome/settings-daemon/plugins/media-keys" = {
      custom-keybindings = [
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/terminal/"
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/files/"
      ];
    };
    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/terminal" = {
      name = "Terminal";
      command = "${pkgs.wezterm}/bin/wezterm";
      binding = "<Control><Alt>t";
    };
    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/files" = {
      name = "Files";
      command = "${pkgs.nautilus}/bin/nautilus";
      binding = "<Super>e";
    };
    "org/gnome/desktop/interface" = {
      # 用 Mono 变体保证字形同宽，否则终端列对不齐
      monospace-font-name = "JetBrainsMono Nerd Font Mono 12";
      cursor-theme = "catppuccin-mocha-mauve-cursors";
      # Plasma 会话把这里写成 breeze，而 GNOME host 没装 breeze 图标包，
      # 缺失后回落 hicolor → 自带应用在 dash 里大面积为空图标。
      icon-theme = "Adwaita";
    };
    "org/gnome/desktop/background" = {
      picture-uri = "file://${desktopWallpaper}";
      picture-uri-dark = "file://${desktopWallpaper}";
      picture-options = "zoom";
    };
    # 锁屏壁纸，不写会回落 Adwaita 默认壁纸
    "org/gnome/desktop/screensaver" = {
      picture-uri = "file://${lockWallpaper}";
      picture-uri-dark = "file://${lockWallpaper}";
      picture-options = "zoom";
    };
    # 用户 dconf 会覆盖上面的系统默认值（如手动改过），这里固化避免扩展时有时无
    "org/gnome/shell" = {
      enabled-extensions = [
        "appindicatorsupport@rgcjonas.gmail.com"
        "dash-to-dock@micxgx.gmail.com"
        "kimpanel@kde.org"
        "eye-on-cursor@djinnalexio.github.io"
        "Vitals@CoreCoding.com"
        "yakuake-extension@kde.org"
      ];
      disabled-extensions = [ ];
      # 固定应用写入 dconf 固化，避免每次升级/会话切换后 dock 清空或被排序打乱。
      # 其中 obsidian / desktop-plus 来自 Flatpak 导出目录，其余在用户 profile。
      favorite-apps = [
        "ticktick.desktop"
        "org.desktop_plus.desktop-plus.desktop"
        "md.obsidian.Obsidian.desktop"
        "trae-code.desktop"
        "code.desktop"
        "microsoft-edge.desktop"
      ];
    };
    # 与扩展面板实测值一致，含未改动的默认项，防升级后外观漂移
    "org/gnome/shell/extensions/dash-to-dock" = {
      dock-position = "BOTTOM";
      autohide = false;
      dock-fixed = false;
      extend-height = false;
      height-fraction = 0.9;
      always-center-icons = true;
      dash-max-icon-size = 40;
      # 动态透明：窗口靠近时才变实
      transparency-mode = "DYNAMIC";
      background-opacity = 0.5;
      max-alpha = 0.8;
      running-indicator-style = "BINARY";
      click-action = "focus-minimize-or-previews";
      scroll-action = "cycle-windows";
      # 固定项/运行项始终显示，插 U 盘和回收站不被扩展自动隐藏
      show-favorites = true;
      show-running = true;
      show-trash = true;
      show-mounts = true;
      show-mounts-network = false;
      show-mounts-only-mounted = true;
      middle-click-action = "launch";
      activate-single-window = true;
      show-show-apps-button = true;
      # 只在主屏 eDP-1 显示 dock（-2 = 主显示器）
      multi-monitor = true;
      preferred-monitor = -2;
      preferred-monitor-by-connector = "eDP-1";
      # 以下为未改动的默认值，一并固化
      apply-custom-theme = false;
      apply-glossy-effect = false;
      custom-background-color = false;
      custom-theme-customize-running-dots = false;
      custom-theme-running-dots-border-color = "rgb(255,255,255)";
      custom-theme-running-dots-color = "rgb(255,255,255)";
      custom-theme-shrink = true;
      customize-alphas = false;
      preview-size-scale = 0.0;
      running-indicator-dominant-color = false;
      unity-backlit-items = false;
    };
    # 取自当前会话实测，含默认项，防升级后漂移
    "org/gnome/shell/extensions/eye-on-cursor" = {
      eye-active = true;
      eye-position = "left";
      eye-index = 1;
      eye-count = 2;
      eye-width = 35;
      eye-reactive = true;
      eye-shape = "comic";
      eye-line-mode = false;
      eye-line-width = 20;
      eye-color-iris-enabled = false;
      eye-color-iris = "rgb(0,255,255)";
      eye-refresh-rate = 60;
      eye-color-eyelid = "rgb(0,0,0)";
      eye-blink-mode = "unsynced";
      eye-blink-keybinding = [ "" ];
      eye-blink-interval = 6.0;
      eye-blink-interval-range = [ 2.0 10.0 ];
      tracker-shape = "Circle";
      tracker-size = 256;
      tracker-color-main-enabled = false;
      tracker-color-main = "rgb(255,255,0)";
      tracker-color-left = "rgb(255,0,0)";
      tracker-color-middle = "rgb(0,255,0)";
      tracker-color-right = "rgb(0,0,255)";
      tracker-opacity = 40;
      tracker-refresh-rate = 60;
      tracker-keybinding = [ "" ];
    };
    # 输入法候选窗：等宽字体，候选词垂直排列
    "org/gnome/shell/extensions/kimpanel" = {
      font = "Noto Sans Mono CJK SC Bold 11";
      vertical = true;
    };
    # 只留 CPU/内存/网速四项；关掉公共 IP 查询（会把出口 IP 发出去，默认开启）
    "org/gnome/shell/extensions/vitals" = {
      hot-sensors = [
        "_processor_usage_"
        "_memory_usage_"
        "__network-rx_max__"
        "__network-tx_max__"
      ];
      # include-public-ip 才是实际发请求的开关，只关 show-flag 仍会每小时查一次
      include-public-ip = false;
      network-public-ip-show-flag = false;
      # 默认 true 会把每个 sensor 的标签撑到"史上最宽数值"的宽度，四个指标就很占地方
      fixed-widths = false;
      # 其余键按当前实际状态固化
      hide-icons = false;
      icon-style = 1;
      menu-centered = false;
      show-battery = false;
      show-fan = false;
      show-gpu = true;
      show-voltage = false;
      update-time = 3;
      use-higher-precision = false;
    };  };
}
