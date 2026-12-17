# TODO

- [x] Configure Neovim with nixvim.
- [x] Add yazi plugins.

## Xiaomi Book Air 13：响应与能耗比

- [x] 修复 TRAE 动态加载 `libGL.so.1` 失败后的 SwiftShader 回退；Qoder、CodeBuddy 同类打包补齐依赖。三个包构建通过，TRAE 独立 profile 已验证 Mesa 和 Intel render node。方法见 [Electron GL 运行时依赖](wiki/Electron-GL-Runtime.md)。
- [ ] 将新包部署到 `xiaomi-book-air13`，保存工作后完整退出并重启 TRAE，复测原工作区切换、输入、滚动。当前旧进程不会因构建成功自动更新。Qoder/CodeBuddy 尚未进行 GUI 回归。
- [ ] 若仍切换卡顿，在复现期间关联主缺页、`vmstat si/so`、PSI 与扩展宿主负载。2026-12-16 采样约 7.3 GiB swap（主要 zram），有少量换入和突发换出，但未与卡顿事件同步，不能判定是主因。
- [ ] 如需进一步调能耗，对照 balanced 下 SCX/EEVDF 的切换延迟、CPU 时间与功耗；检查后台 Waydroid/Docker 是否有实际负载，再决定是否改为按需启动。服务 active 不代表它正在显著耗电。
- [ ] 同供电、亮度、负载条件下测量热降频增量与封装功耗。此次 5 秒采样热降频计数未增长；历史计数较大不能直接归因于当前卡顿。电池放电约 11.6 W 是单点整机观测，不能用来宣称优化收益。

## 自打包更新与 switch 集成

- [x] 新增可复用 `nixosModules.custom-update-rebuild`，本机 switch 求值前运行批量更新，移除每日提交推送服务定义。
- [x] 更新器不再自动暂存/提交，失败按原始字节恢复单包，汇总非零退出码，拒绝目标配方已有修改，增加互斥和超时。
- [x] 标准来源 qwen/cc-switch 接入 nix-update；修复 flex-movie 单包路由、CodeBuddy 完整 URL 比较、Qoder 指纹提前提交问题。
- [ ] 首次部署新入口并复测实际 switch；当前系统仍可能运行旧定时器，需要首次 switch 移除。尝试无交互停止定时器时 sudo 要求密码，未停止。
- [x] 六包联网探测路径已检查；Qwen 当前版本的实际 nix-update 显式版本调用通过。TRAE 无候选日志时明确保留版本。
- [ ] 有真实新版本时验证各更新器的完整升级与 GUI 回归；当前没有强制升级/降级来制造测试数据。
- [ ] 扩展 dsh、qoder-cli-cn、qoder-wake 等包的自动更新；当前 `--all` 覆盖六个包，不代表全部自打包。
- [ ] GitHub 推送：先前尝试被远端以凭据无效拒绝，提交尚未确认推送。
