# fprintd.nix：指纹登录。ThinkPad P14s 的 Synaptics 06cb:00f9 由 libfprint 支持。
# 开启后 PAM 自动接管 login/sddm/kde-fingerprint/swaylock/sudo，识别失败回落密码。
{ ... }:
{
  services.fprintd.enable = true;
  # 06cb:00f9 用开源驱动即可，TOD 保持关闭
  # services.fprintd.tod.enable = false;
}
