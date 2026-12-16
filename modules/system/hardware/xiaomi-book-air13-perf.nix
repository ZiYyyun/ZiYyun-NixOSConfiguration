# xiaomi-book-air13-perf.nix：本机性能与资源调优，独立于硬件适配文件。
# PPD/thermald/fstrim/oomd 已由默认值或硬件文件覆盖，此处不重复。
{
  pkgs,
  lib,
  ...
}:
{
  # zram 逻辑容量约 8 GiB，按实际写入压缩占用 RAM；压缩率随负载变化。
  # 默认优先级高于磁盘 swap，先用它。
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };

  # store 去重 + 每周 GC 保留 14 天，留够回滚窗口
  nix.settings.auto-optimise-store = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  # 显式压到 500M，默认配额太宽松
  services.journald.extraConfig = "SystemMaxUse=500M";

  # scx_lavd 用于交互延迟调优，收益与能耗需按实际负载对照测量。
  # sched-ext 退出后回退默认公平调度器（现代内核为 EEVDF），不代表没有风险。
  services.scx = {
    enable = true;
    scheduler = "scx_lavd";
  };

  # 用法见 wiki/Xiaomi-Book-Air13-Performance.md
  environment.systemPackages = with pkgs; [
    powertop
    btop
    linuxPackages.cpupower
    linuxPackages.turbostat
  ];
}
