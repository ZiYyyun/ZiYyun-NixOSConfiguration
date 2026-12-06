/**
 * File: sddm.nix
 * Author: ziyun
 * Date: 2026-08-04
 * Description: Shared SDDM appearance settings.
 *
 * 缩放：sddm-astronaut 主题在 Themes/<name>.conf 里硬编码了
 * ScreenWidth/ScreenHeight = 1920x1080 与 FontSize = 11。在 2880x1800 这类
 * 高分屏上，整套 greeter 按 1080p 画布绘制，实际只占屏幕的 60%~67%，看起来
 * 就是「太小」。用 services.displayManager.sddm.astronautThemeConfig 按主机
 * 覆盖这些键（值写进主题 conf），其它主机不设则保持主题原样。
 */
{ config, lib, pkgs, ... }:
let
  cfg = config.services.displayManager.sddm;

  # 需要覆盖的主题键，如 { ScreenWidth = "2880"; ScreenHeight = "1800"; FontSize = "22"; }
  themeOverrides = cfg.astronautThemeConfig;

  # 主题实际加载的配置文件（metadata.desktop 的 ConfigFile=Themes/pixel_sakura.conf）。
  themeConf = "Themes/pixel_sakura.conf";

  # 逐键 sed 覆盖主题 conf。
  # 注意：nixpkgs 的 sddm-astronaut 包里 installPhase 没有 runHook postInstall，
  # 所以覆盖必须写进 installPhase（用 postInstall 会被静默丢弃）。
  applyOverrides = ''
    themeDir="$out/share/sddm/themes/sddm-astronaut-theme"
    conf="$themeDir/${themeConf}"
    if [ -f "$conf" ]; then
      # sed -i 会在同目录建临时文件，所以目录本身也必须有写权限。
      chmod u+w "$themeDir/Themes" "$conf"
      ${lib.concatStringsSep "\n" (lib.mapAttrsToList (
        k: v: ''sed -i 's|^${k}=.*|${k}="${v}"|' "$conf"''
      ) themeOverrides)}
      echo "sddm-astronaut: 已覆盖 ${toString (lib.attrNames themeOverrides)}"
    else
      echo "sddm-astronaut: 未找到 $conf，主题配置覆盖失败" >&2
      exit 1
    fi
  '';

  # 字体同步：把主题自带字体暴露到 share/fonts，供 fontconfig 发现。
  syncFonts = ''
    if [ -d "$out/share/sddm/themes/sddm-astronaut-theme/Fonts" ]; then
      mkdir -p "$out/share/fonts"
      cp -r "$out/share/sddm/themes/sddm-astronaut-theme/Fonts/"* "$out/share/fonts/"
    fi
  '';

  # embeddedTheme 可选内置主题；动态壁纸的有：hyprland_kath(mp4)、
  # jake_the_dog(mp4)、pixel_sakura(gif)。
  astronautTheme = (pkgs.sddm-astronaut.override {
    embeddedTheme = "pixel_sakura";
  }).overrideAttrs (oldAttrs: {
    installPhase = (oldAttrs.installPhase or "") + syncFonts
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

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      astronautTheme
      pkgs.kdePackages.qtmultimedia
    ];
    fonts.packages = [ astronautTheme ];

    services.displayManager.sddm = {
      package = lib.mkDefault pkgs.kdePackages.sddm;
      theme = "${astronautTheme}/share/sddm/themes/sddm-astronaut-theme";
      extraPackages = [
        astronautTheme
        pkgs.kdePackages.qtmultimedia
        pkgs.kdePackages.qtsvg
        pkgs.kdePackages.qtvirtualkeyboard
      ];
      settings.Users = {
        RememberLastUser = true;
        RememberLastSession = true;
      };
    };
  };
}
