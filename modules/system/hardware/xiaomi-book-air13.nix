# xiaomi-book-air13.nix：小米 Book Air 13（2022，Alder Lake）本机适配。
# nixos-hardware 无此机型，只补官方缺的细节。
{
  pkgs,
  lib,
  ...
}:
{
  # 固件（AX211/iwlwifi、Intel 微码）；common-cpu-intel 已默认开 updateMicrocode
  hardware.enableRedistributableFirmware = lib.mkDefault true;

  # 蓝牙需显式启用 BlueZ（Wi-Fi 由 iwlwifi 自动加载）
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # 两个 USB-C 支持 Thunderbolt 4，bolt 负责设备授权
  services.hardware.bolt.enable = true;

  # 12 代 Gen12 核显推荐 intel-media-driver 作 VAAPI 后端（硬解 HEVC/AV1）
  hardware.intelgpu.vaapiDriver = lib.mkDefault "intel-media-driver";

  # IPU6 摄像头（HI847）无 HAL 配置：强开只会回退 AR0234 且出不了帧，等上游支持。
  hardware.ipu6.enable = false;

  # Plasma 默认用 power-profiles-daemon，关掉互斥的 TLP 避免 assertion
  services.power-profiles-daemon.enable = true;
  services.tlp.enable = false;
  services.thermald.enable = true;

  # 屏幕亮度调节（/sys/class/backlight）
  environment.systemPackages = with pkgs; [
    brightnessctl
  ];

  # 固件经 redmi_wmi 暴露快捷键但没有键盘背光 LED 设备，不必加 udev 权限规则。

  services.libinput = {
    enable = true;
    touchpad = {
      tapping = true;
      naturalScrolling = true;
      disableWhileTyping = true;
    };
  };

  # HID over I2C / ISH 设为 initrd 可用，仍由 modalias 按需加载
  boot.initrd.availableKernelModules = [
    "i2c_hid_acpi"
    "intel_lpss_pci"
    "intel_ish_ipc"
    "hid-sensor-hub"
  ];
  hardware.sensor.iio.enable = true;
  # iio-niri 只随 niri 会话启动，负责把姿态转成 output transform；GNOME 直接消费 iio-sensor-proxy
  services.iio-niri.enable = true;

  # Goodix 27c6:5812 上游 libfprint 尚不支持，勿开 fprintd
}
