# thinkpad-legacy.nix：X230/X270 专用。老机型 EC 控温保守，用 thinkfan 接管风扇。
{ ... }:
{
  # 启用后自动加载 thinkpad_acpi experimental=1 fan_control=1
  services.thinkfan.enable = true;

  # 修复老机型 Fn 组合键 / 亮度 / 电池事件异常
  boot.kernelParams = [
    "acpi_osi=Linux"
  ];
}
