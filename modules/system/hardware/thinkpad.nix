# thinkpad.nix：ThinkPad 通用优化（三台共用）；FnLock 由 BIOS/EC 控制，软件层无法切换。
{ pkgs, ... }:
{
  # brightnessctl 调键盘背光；tpacpi-bat/hdapsd 负责充电阈值与硬盘坠落保护
  environment.systemPackages = with pkgs; [
    brightnessctl
    tpacpi-bat
    hdapsd
  ];

  # 授予登录用户读写键盘背光 sysfs，无需 sudo
  services.udev.extraRules = ''
    SUBSYSTEM=="leds", KERNEL=="tpacpi::kbd_backlight", TAG+="uaccess"
  '';

  # 仅 Xorg 会话生效，Wayland 下由 KDE/Niri 各自接管
  services.libinput = {
    enable = true;
    touchpad = {
      tapping = true;
      naturalScrolling = true;
      disableWhileTyping = true;
    };
  };

  # Intel DPTF 自适应热管理
  services.thermald.enable = true;
}
