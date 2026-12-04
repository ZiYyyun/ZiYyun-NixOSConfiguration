/**
 * File: xiaomi-book-air13-perf.nix
 * Author: ziyun
 * Date: 2026-10-01
 * Description: Xiaomi Book Air 13（2022，i7-1250U + 16G LPDDR5 + NVMe）性能与
 *              资源管理优化。独立于 xiaomi-book-air13.nix——后者是对齐
 *              nixos-hardware 上游的 PR 文件，本文件只做性能调优，改动互不影响。
 *
 * 已由 xiaomi-book-air13.nix / NixOS 默认值覆盖、此处不再重复的：
 *   - power-profiles-daemon（性能模式切换）、thermald（Intel 过热保护）
 *   - fstrim.timer（SSD 周期 TRIM）、systemd-oomd（内存不足保护）均为默认开启
 *
 * 本文件新增：
 *   1. zram 压缩内存交换（zstd）：内存页压缩后放 RAM，优先级高于磁盘 swap，
 *      减少对 NVMe 的写入放大；16.9G 磁盘 swap 降级为兜底。
 *   2. nix store 自动去重 + 每周 GC：ext4 盘写满会显著变慢，控制 store 体积。
 *   3. journald 磁盘限额：日志不设限会慢慢吃掉数 GB SSD。
 *   4. sched-ext 用户态调度器 scx_lavd：内核 6.12+ 支持，交互/前台负载优先，
 *      加载失败时内核自动回退默认 CFS/EEVDF，无风险。
 *   5. 性能观测工具：powertop / turbostat / cpupower / btop（用法见
 *      wiki/Xiaomi-Book-Air13-Performance.md）。
 */
{
  pkgs,
  lib,
  ...
}:
{
  # ---- zram 压缩交换 ----
  # 50% of 16G = 8G zram。zstd 压缩比 ~3:1，页误伤率低；CPU 占用可忽略
  #（i7-1250U 12 核）。默认 priority 5 > 磁盘 swap 的 -2，系统先用 zram。
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };

  # ---- nix store 磁盘健康 ----
  # auto-optimise-store：新入 store 的相同内容文件硬链接去重。
  # GC 保留 14 天旧代：保留足够回滚窗口（约两周），又不会无限膨胀。
  nix.settings.auto-optimise-store = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  # ---- journald 限额 ----
  # 默认按磁盘剩余空间比例记账，上限宽松；显式压到 500M 控制写入量。
  services.journald.extraConfig = "SystemMaxUse=500M";

  # ---- sched-ext 调度器（内核 6.12+）----
  # scx_lavd：面向交互式桌面延迟优化（前台任务优先、避免卡顿）。
  # 与 power-profiles-daemon 正交：PPD 管 EPP/能耗档位，scx 管调度放置。
  services.scx = {
    enable = true;
    scheduler = "scx_lavd";
  };

  # ---- 性能观测工具 ----
  environment.systemPackages = with pkgs; [
    powertop                      # 功耗分析与可调项报告
    btop                          # 全资源监控（CPU/内存/zram/IO/网络）
    linuxPackages.cpupower        # 查看/临时调频、EPP 状态
    linuxPackages.turbostat       # 频率、C-state、功耗实时统计
  ];
}
