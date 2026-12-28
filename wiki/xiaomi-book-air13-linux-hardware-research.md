# 小米 Linux 硬件调研

2026-09-15 资料快照；后续支持可能变化，实验前复查源码并采集本机拓扑。

| 设备 | 公开依据 | 实验条件 |
| --- | --- | --- |
| HI847 / IPU6EP | [主线 HI847](https://github.com/torvalds/linux/blob/master/drivers/media/i2c/hi847.c)、[Intel ipu6-drivers](https://github.com/intel/ipu6-drivers) 有内核支持；所查 HAL/bins 缺匹配 profile/tuning | media-ctl -p、ACPI/I2C/dmesg 确认 module ID/lane/频率/时钟；实验 kernel patch 后仍需匹配 AIQ/tuning/graph 与连续帧验证 |
| Goodix 27c6:5812 | [libfprint 支持表](https://fprint.freedesktop.org/supported-devices.html)、[源码](https://gitlab.freedesktop.org/libfprint/libfprint)及所查 AUR 分支未覆盖该 ID | 先找厂商 TOD/固件及协议支持；仅追加 USB ID 不解决芯片协议匹配 |
| 键盘背光 | [redmi-wmi.c](https://github.com/torvalds/linux/blob/master/drivers/platform/x86/redmi-wmi.c) 仅映射 KEY_KBDILLUMTOGGLE，无 LED class/设置方法 | 用 libinput debug-events、evtest 和 /sys/class/leds 核对事件/实体硬件；无控制节点需调查 ACPI/WMI/EC，udev 不能凭空生成能力 |

AUR 的 ipu6 DKMS/HAL/bins/icamerasrc 分属不同层，并不补 HI847 tuning；传感器内核驱动能加载不代表能出帧。未满足条件前不要启用不工作的 IPU6/fprintd 或伪造摄像头。当前状态与待办写 TODO.md。
