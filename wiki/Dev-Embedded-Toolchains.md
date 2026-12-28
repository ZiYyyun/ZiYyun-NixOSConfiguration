# 嵌入式工具链

工具链按平台族提供 devShell，不放全局；板级 OpenOCD/CMake/linker/kernel/U-Boot/SDK 配置归项目仓库。GUI IDE 单独安装。参考 [交叉编译](https://nixos-and-flakes.thiscute.world/zh/development/cross-platform-compilation)。

```bash
nix develop .#stm   # 将 stm 换成下表名称
```

| shell | 用途 / 特殊约束 |
| --- | --- |
| stm | STM32：ARM embedded GCC、openocd、stlink、stm32flash |
| esp | ESP32/S3/C3：ESP-IDF、esptool、espflash、platformio、probe-rs；esp-dev 依赖已从 26.05 移除的 python310，故独立用 nixpkgs 25.11 |
| nordic | nRF52/53/91：nrfutil、probe-rs、openocd；不引入会拉旧 Qt4/J-Link 的 nrf-command-line-tools |
| segger | steam-run 与手动安装 J-Link 的 jlink-exe launcher |
| luatos | Air101/103 RISC-V64、ESP32C3 RISC-V32、Air32F103 ARM 工具链，luatool/luatos-utils/mkscriptbin/esptool；含 riscv64-unknown-elf 兼容别名 |
| jieli | AC69/AC79，需厂商 SDK，见 shells/jieli-*.sh |
| arm32 / arm64 | ARMv7 / ARM64 Linux 交叉编译、dtc/uboot/镜像工具；arm32 含 NXP uuu（i.MX6ULL） |
| allwinner | ARMv7 + sunxi-tools |
| rockchip | ARM64 + rkdeveloptool/rkflashtool/rkbin/rkboot（RK3568/3588） |

包组归 `dev_toolchains/libs/embedded-packages.nix`；shell 归 `embedded/<target>.nix`；共享构造器在 libs，输出注册在 flake.nix。源文件按层加前缀，如 `Inf_uart.c`、`Drv_gpio.c`、`App_main.c`，便于单文件识别归属。

ESP-IDF 来源 [nixpkgs-esp-dev](https://github.com/mirrexagon/nixpkgs-esp-dev)；[NixOS ESP-IDF](https://wiki.nixos.org/wiki/ESP-IDF)。厂商 VSCode 插件主要支持 Debian/Ubuntu，NixOS 在 shell/direnv 中运行 idf.py。

## SEGGER

nixpkgs 的完整 segger-jlink 带旧 Qt4，headless 又缺 JLinkExe；默认不引入。`nix develop .#segger` 后运行 `jlink-exe`，依次查找 `$SEGGER_JLINK_HOME/{JLinkExe,bin/JLinkExe}`、`~/SEGGER/JLink/JLinkExe`、`/opt/SEGGER/JLink/JLinkExe`。Embedded Studio 下载受许可/安装器限制，不作为 devShell 工具。

## 合宙

[工具文档](https://docs.openluat.com/) · [LuatOS Wiki](https://wiki.luatos.com/)。LuaTools 可用 Wine；Linux 用 luatool/esptool、luatos-utils 量产脚本。PC 模拟器按 openLuat/luatos-soc-pc 构建；串口用 picocom/minicom/screen；MQTTX 在 home 软件列表，GPS 转换用 gpsbabel。网络测试服务器及 LuatIO/USB 摄像头/GPS/JSON 等在线工具见官方工具页。
