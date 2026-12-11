# sddm.nix：共享 SDDM 外观。astronaut 主题硬编码 1920x1080/FontSize 11，高分屏需按主机覆盖；
# 指针尺寸只认 sddm.conf 的 CursorTheme/CursorSize，主题 conf 里没有该键。
{ config, lib, pkgs, ... }:
let
  cfg = config.services.displayManager.sddm;

  themeOverrides = cfg.astronautThemeConfig;

  # metadata.desktop 的 ConfigFile 指向这里
  themeConf = "Themes/pixel_sakura.conf";

  # 与 Home Manager 侧一致的指针主题
  cursorTheme = "oreo_purple_cursors";
  cursorPackage = pkgs.oreo-cursors-plus;

  # greeter 的指针尺寸实际读 X 资源库的 Xcursor.size/theme，sddm.conf 里的 CursorSize 不生效。
  cursorXresources = pkgs.writeText "sddm-xcursor.xresources" ''
    Xcursor.theme: ${cursorTheme}
    Xcursor.size: ${toString cfg.cursorSize}
  '';

  # 逐键 sed 覆盖；键不存在时 sed 无副作用。
  applyOverrides = ''
    conf="$out/share/sddm/themes/sddm-astronaut-theme/${themeConf}"
    if [ -f "$conf" ]; then
      # sed -i 会在同目录建临时文件，目录要可写
      chmod u+w "$(dirname "$conf")" "$conf"
      ${lib.concatStringsSep "\n" (lib.mapAttrsToList (
        k: v: ''sed -i 's|^${k}=.*|${k}="${v}"|' "$conf"''
      ) themeOverrides)}
      echo "sddm-astronaut: 已覆盖 ${toString (lib.attrNames themeOverrides)}"
    else
      echo "sddm-astronaut: 未找到 $conf，跳过缩放覆盖" >&2
      exit 1
    fi
  '';

  # 动态壁纸内置主题只有 hyprland_kath / jake_the_dog / pixel_sakura。
  astronautTheme = (pkgs.sddm-astronaut.override {
    embeddedTheme = "pixel_sakura";
  }).overrideAttrs (oldAttrs: {
    # 必须挂 installPhase：上游写死了 installPhase 且无 runHook postInstall，postInstall 会被静默丢弃。
    installPhase = (oldAttrs.installPhase or "") + ''
      if [ -d "$out/share/sddm/themes/sddm-astronaut-theme/Fonts" ]; then
        mkdir -p "$out/share/fonts"
        cp -r "$out/share/sddm/themes/sddm-astronaut-theme/Fonts/"* "$out/share/fonts/"
      fi
    ''
    + lib.optionalString (themeOverrides != { }) applyOverrides;
  });
in
{
  options.services.displayManager.sddm.astronautThemeConfig = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = { };
    example = lib.literalExpression ''
      {
        ScreenWidth = "2880";
        ScreenHeight = "1800";
        FontSize = "22";
      }
    '';
    description = ''
      Overrides written into the sddm-astronaut theme config
      (`Themes/<embeddedTheme>.conf`). The theme ships 1920x1080 / FontSize=11,
      which renders too small on high-DPI panels. Keys are sed-replaced
      verbatim, so values must be quoted strings (numbers are fine).
    '';
  };

  options.services.displayManager.sddm.cursorSize = lib.mkOption {
    type = lib.types.int;
    default = 24;
    description = ''
      Xcursor size (px) for the SDDM greeter, written as `Theme.CursorSize` in
      sddm.conf and exported as `XCURSOR_SIZE`. High-DPI panels need ~2x
      (e.g. 48 on a 2880x1800 / 200% screen); the default 24 looks tiny.
    '';
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      astronautTheme
      pkgs.kdePackages.qtmultimedia
      # greeter 以 sddm 用户运行，读不到用户 profile 里的图标
      cursorPackage
    ];
    fonts.packages = [ astronautTheme ];

    # 显式给搜索路径，否则 libXcursor 找不到主题、指针回退成很小的默认值
    systemd.services.sddm.environment = {
      XCURSOR_THEME = cursorTheme;
      XCURSOR_SIZE = toString cfg.cursorSize;
      XCURSOR_PATH = "${cursorPackage}/share/icons:/run/current-system/sw/share/icons";
    };

    # 兜底：libXcursor 还会查 ~/.icons/<theme>
    systemd.tmpfiles.rules = [
      "L+ /var/lib/sddm/.icons/${cursorTheme} - - - - ${cursorPackage}/share/icons/${cursorTheme}"
    ];

    # Xsetup 不保证导出 DISPLAY，退回 greeter 默认的 :0
    services.xserver.displayManager.setupCommands = ''
      DISPLAY="''${DISPLAY:-:0}" ${pkgs.xrdb}/bin/xrdb -nocpp -merge ${cursorXresources} || true
    '';

    services.displayManager.sddm = {
      package = lib.mkDefault pkgs.kdePackages.sddm;
      theme = "${astronautTheme}/share/sddm/themes/sddm-astronaut-theme";
      extraPackages = [
        astronautTheme
        pkgs.kdePackages.qtmultimedia
        pkgs.kdePackages.qtsvg
        pkgs.kdePackages.qtvirtualkeyboard
      ];
      settings = {
        Theme = {
          CursorTheme = cursorTheme;
          CursorSize = cfg.cursorSize;
        };
        Users = {
          RememberLastUser = true;
          RememberLastSession = true;
        };
      };
    };
  };
}
