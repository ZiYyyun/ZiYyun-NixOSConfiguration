# Xiaomi Book Air 13 — 性能优化说明

> 2026-10-01 生效。原则：**只加性能/资源管理，不碰任何驱动与硬件适配**——
> [xiaomi-book-air13.nix](../modules/system/hardware/xiaomi-book-air13.nix)
> 是准备提交 nixos-hardware 上游的 PR 文件，本轮改动零触碰。所有优化独立放在
> [xiaomi-book-air13-perf.nix](../modules/system/hardware/xiaomi-book-air13-perf.nix)，
> 不想要哪条直接删对应段落 rebuild 即可。

## 机器画像

| 部件 | 规格 | 性能含义 |
|---|---|---|
| CPU | i7-1250U（2P+8E，Alder Lake） | U 系低压，睿振短促，靠调度器让前台独占 |
| 内存 | 16G LPDDR5-5200 板载 | 不可扩，靠 zram 扩容有效容量 |
| 硬盘 | 铠侠 NVMe PCIe 4.0 + ext4 | 写满 80% 后显著变慢，要控 store/日志体积 |
| GPU | Xe 核显（VAAPI: intel-media-driver） | 已在 PR 文件配置，未动 |

## 已有基础（本轮未改动）

这些**本来就在跑**，只是之前分散在 PR 文件和 NixOS 默认值里，列出来避免重复配置：

| 服务 | 作用 | 验证 |
|---|---|---|
| `power-profiles-daemon` | 性能/均衡/省电三档切换（KDE 电池图标可直接切） | `powerprofilesctl get` |
| `thermald` | Intel 官方过热保护，压不住温度时主动降频 | `systemctl status thermald` |
| `fstrim.timer` | 每周 SSD TRIM，维持写入性能 | `systemctl list-timers fstrim.timer` |
| `systemd-oomd` | 内存/swap 压力过大时杀失控进程，防死机 | `oomctl -d` |

## 本轮新增五件事

### 1. zram 压缩内存交换（收益最大）

**是什么**：创建逻辑容量约 8 GiB（50%）的压缩交换设备（zstd），不是预留
8 GiB 物理内存。换出页压缩后仍占 RAM，实际容量收益取决于压缩率与元数据开销；
应查看 `zramctl` 或 `mm_stat`，不能把逻辑容量直接加到物理内存上。

**与磁盘 swap 的关系**：zram 优先级（默认 5）> 磁盘 swap 的 -2，系统先用
zram，真满了才落盘。原来的 16.9G 磁盘 swap 保留作兜底（休眠仍走磁盘）。

```bash
zramctl                  # 看压缩比和占用
swapon --show            # zram0 (priority 5) + nvme 分区 (priority -2)
```

### 2. nix store 去重 + 每周 GC

ext4 写满会断崖式变慢，nix store 是这台机器最容易膨胀的目录（每次 rebuild
都产生新代）。现在：新文件自动硬链接去重；每周日自动 `nix-collect-garbage
--delete-older-than 14d`，保留两周回滚窗口。

```bash
sudo nix-collect-garbage --delete-older-than 14d   # 手动触发
nix-collect-garbage --dry-run                      # 先看看能删多少
```

> 注意：手动 `sudo nix-collect-garbage -d` 会把回滚菜单全清掉，不建议随手跑。

### 3. journald 日志限额 500M

系统日志默认按磁盘空间比例记账，长年累月能吃几个 GB 的 SSD 和写入带宽。
现在硬顶 500M，超了自动轮转删旧。

```bash
journalctl --disk-usage    # 查当前占用
```

### 4. sched-ext 调度器 scx_lavd（交互流畅度）

**是什么**：内核 6.12+ 的可编程调度器框架（本机 6.18 已支持）。`scx_lavd`
对桌面场景调优：前台/交互任务优先获得 CPU，后台编译、waydroid、虚拟机排队。

**回退与评估**：用户态守护进程加载 BPF 调度逻辑；sched-ext 正常退出或检测到
部分错误后可回退默认 EEVDF 调度器，但这不等于所有故障都无风险。
PPD 管能耗档位，SCX 管调度；调度会影响唤醒、频率和空闲驻留，两者的实际
能耗效果需要联合观测。没有同负载对照数据时，不声称 SCX 一定更快或更省电。

```bash
systemctl status scx                            # 确认在跑
journalctl -u scx | tail -20                    # 看加载日志
systemctl stop scx                              # 临时停用（立即回默认调度器）
```

想换调度器：改 `services.scx.scheduler`（可选 `scx_bpfland` 通用、
`scx_flash` 低延迟），rebuild 即可。

### 5. 性能观测工具四件套

| 工具 | 用途 | 常用命令 |
|---|---|---|
| `btop` | 全资源实时监控（含 zram/IO/每核频率） | `btop` |
| `turbostat` | 频率/C-state/功耗权威数据（内核自带） | `sudo turbostat --Summary --interval 5`（Ctrl-C 退出） |
| `cpupower` | 调频策略与 EPP 状态 | `cpupower frequency-info`、`cpupower idle-info` |
| `powertop` | 功耗大头分析、可调项报告 | `sudo powertop`（交互）；`sudo powertop --html=report.html` 生成报告 |

> **powertop --auto-tune 故意没开机自启**：它会给所有 USB/PCIe 设备开
> 自动休眠，触控笔、外接鼠标、AX211 偶发掉线都是它干的。想要省电收益，
> 手动跑一次看报告，只把没副作用的项做成 udev 规则更稳。

## 日常怎么用

- **打游戏/编译大项目**：KDE 右下角电池图标切「性能」，或
  `powerprofilesctl set performance`
- **出门办公**：切「省电」，配合 60Hz OLED 亮度调低
- **看调度有没有偷懒**：`btop` 看各核频率；`sudo turbostat` 看 C-state 包占比
- **磁盘紧张**：`sudo nix-collect-garbage --delete-older-than 7d` + `flatpak uninstall` 不用的应用

## 验证清单（部署后已跑）

```
systemctl is-active scx power-profiles-daemon thermald   # 全部 active
zramctl                                                   # zram0 zstd 8G
swapon --show                                             # 双 swap 就位
systemctl list-timers | grep -E 'nix-gc|fstrim'           # 定时器注册
journalctl --disk-usage                                   # 500M 限额生效
```

## 明确不做的（原因）

| 项 | 原因 |
|---|---|
| TLP / auto-cpufreq | 与 power-profiles-daemon 互斥（NixOS 有 assertion），PPD + thermald 是 Intel 笔记本官方组合 |
| 充电阈值（BAT0 80% 保护） | 本机固件无 `charge_control_end_threshold` 接口，做了也没用 |
| powertop 开机 autotune | USB 自动休眠副作用大（见上文） |
| 内核参数（i915.*、mitigations 等） | 属于驱动行为，全在 PR 文件辖区，等上游 PR 一起谈 |
| sysctl VM 脏页/swap 参数 | 暂保留默认值；只有结合切换时的 PSI、换页与延迟对照才调整，不宣称默认值必然最优 |

## 回滚

任何一条不满意：

```bash
# 临时回上一代
sudo nixos-rebuild switch --rollback

# 或删掉 perf 模块对应段落后重建
cd ~/Documents/GitHub/ZiYyun-NixOSConfiguration
$EDITOR modules/system/hardware/xiaomi-book-air13-perf.nix
sudo nixos-rebuild switch --flake .#xiaomi-book-air13
```
