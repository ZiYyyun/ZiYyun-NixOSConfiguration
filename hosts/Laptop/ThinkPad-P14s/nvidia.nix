# 在 nixos-hardware 的 PRIME offload 之上补：modesetting（Wayland 必需）、
# RTD3 省电与 nvidia-settings；finegrained 属实验性，挂起唤醒异常可去掉。
{ ... }:
{
  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = true;
    powerManagement.finegrained = true;
    nvidiaSettings = true;
  };
}
