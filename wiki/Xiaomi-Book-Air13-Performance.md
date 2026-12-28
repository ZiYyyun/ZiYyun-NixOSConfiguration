# 小米 Book Air 13 性能与能耗

硬件适配归 [xiaomi-book-air13.nix](../modules/system/hardware/xiaomi-book-air13.nix)，资源策略归 [perf 模块](../modules/system/hardware/xiaomi-book-air13-perf.nix)。i7-1250U（2P+8E）/16 GiB LPDDR5/Xe/NVMe；优先响应和能耗比，具体生效值以求值及运行状态为准。

| 策略 | 意图 / 限制 |
| --- | --- |
| PPD + thermald | 档位和温控；不叠 TLP/auto-cpufreq |
| zram zstd 50% + 磁盘 swap | 高优先级压缩交换，磁盘兜底/休眠；8 GiB 是逻辑容量，不是预留 RAM 或固定收益 |
| store 去重 + 周期 GC | 保留约两周回滚窗口，控制磁盘占用；-d 会清旧代 |
| journald 500M | 限制历史日志体积 |
| sched-ext scx_lavd | 可试交互调度；与 PPD 联合影响频率/空闲驻留，需同负载比较，不能保证更省电 |
| fstrim / oomd | SSD 维护、内存压力保护；避免重复配置 |

```bash
powerprofilesctl get
systemctl is-active scx power-profiles-daemon thermald
zramctl
swapon --show
vmstat 1 10
cat /proc/pressure/{cpu,memory,io}
sudo turbostat --Summary --interval 5
systemctl list-timers nix-gc.timer fstrim.timer
journalctl --disk-usage
```

切窗卡顿应同步测主缺页、si/so、PSI、GPU/扩展宿主，累计 swap 或历史降频不够归因。测温度/降频增量、CPU 时间及功耗时保持供电、亮度、工作负载一致，一次改一项；电池功率不等于封装功耗。

`sudo systemctl stop scx` 可临时回 EEVDF；改 services.scx.scheduler 后 rebuild，不能把回退机制当无风险保证。日常由 PPD 按任务选 balanced/power-saver/performance。

不默认 powertop --auto-tune（USB/PCIe 休眠需逐设备验证），不盲加 i915/mitigations/sysctl；固件无 charge_control_end_threshold 时无法凭配置加充电阈值。磁盘紧张先查占用，需清理时 `sudo nix-collect-garbage --delete-older-than 14d`。回滚用 `sudo nixos-rebuild switch --rollback` 或撤回 perf 对应项重建。未完成测量归 [TODO](../TODO.md)。
