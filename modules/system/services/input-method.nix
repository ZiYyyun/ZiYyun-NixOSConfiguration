# input-method.nix：Fcitx5 + Rime 中文输入法。
# KDE Plasma 6 Wayland 下环境变量必须走 environment.d，否则 GUI 应用读不到。
{ pkgs, lib, ... }:

let
  imEnv = {
    GTK_IM_MODULE = "fcitx";
    QT_IM_MODULE = "fcitx";
    XMODIFIERS = "@im=fcitx";
    SDL_IM_MODULE = "fcitx";
    GLFW_IM_MODULE = "fcitx";
  };

in
{
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";

    fcitx5.addons = with pkgs; [
      fcitx5-rime
      qt6Packages.fcitx5-chinese-addons
    ];
  };

  environment.systemPackages = with pkgs; [
    qt6Packages.fcitx5-configtool
    fcitx5-gtk
    qt6Packages.fcitx5-qt
  ];

  environment.sessionVariables = imEnv;

  # 写进 environment.d 供 systemd user manager 继承（EnvironmentFile 在 user.conf 里无效）。
  # 不要给 fcitx5 加 user service：kwin 已自动启动 fcitx5-with-addons，会抢 DBus 名。
  environment.etc."environment.d/90-fcitx5.conf".text =
    lib.concatStringsSep "\n" (lib.mapAttrsToList (k: v: "${k}=${v}") imEnv) + "\n";
}
