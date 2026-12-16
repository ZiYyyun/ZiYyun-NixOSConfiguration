# TODO

- [x] Configure Neovim with nixvim.
- [x] Add yazi plugins.

## Xiaomi Book Air 13：响应与能耗比

- [x] 修复 TRAE 动态加载 `libGL.so.1` 失败后的 SwiftShader 回退；Qoder、CodeBuddy 同类打包补齐依赖。三个包构建通过，TRAE 独立 profile 已验证 Mesa 和 Intel render node。方法见 [Electron GL 运行时依赖](wiki/Electron-GL-Runtime.md)。
- [ ] 将新包部署到 `xiaomi-book-air13`，保存工作后完整退出并重启 TRAE，复测原工作区切换、输入、滚动。当前旧进程不会因构建成功自动更新。Qoder/CodeBuddy 尚未进行 GUI 回归。
- [ ] 若仍切换卡顿，在复现期间关联主缺页、`vmstat si/so`、PSI 与扩展宿主负载。2026-12-16 采样约 7.3 GiB swap（主要 zram），有少量换入和突发换出，但未与卡顿事件同步，不能判定是主因。
- [ ] 如需进一步调能耗，对照 balanced 下 SCX/EEVDF 的切换延迟、CPU 时间与功耗；检查后台 Waydroid/Docker 是否有实际负载，再决定是否改为按需启动。服务 active 不代表它正在显著耗电。
- [ ] 同供电、亮度、负载条件下测量热降频增量与封装功耗。此次 5 秒采样热降频计数未增长；历史计数较大不能直接归因于当前卡顿。电池放电约 11.6 W 是单点整机观测，不能用来宣称优化收益。

## 自打包批量更新可靠性

- [ ] 修复 `flake-auto-update` 失败状态传播：2026-12-12、15、16 日日志显示脚本失败，但服务退出码为 0。脚本单包验证失败的计数也应体现在总退出码中。
- [ ] 自动更新使用隔离工作区或精确备份/恢复，避免 `git add packages/custom`、`git checkout --` 和按整个目录提交混入或覆盖用户修改；增加并发互斥。
- [ ] 上游探测失败应明确报告并允许继续检查其他包；校验版本格式、HTTP 状态和超时。修正单包 flex-movie 的探测函数名（目前组合为 `up_flex-movie`，实际为 `up_flex_movie`）。
- [ ] Qoder 的 HEAD 指纹只在验证成功后保存，避免失败版本因指纹提前更新被跳过；CodeBuddy 比较完整 build 标识，避免短版本与完整版本比较产生重复更新。
- [ ] 扩展自动包覆盖范围：当前只有 flex-movie、qwen、trae-code、codebuddy、qoder；cc-switch、qoder-cli-cn、qoder-wake、dsh 等需分别接入可靠的上游探测，不能把 `--all` 理解为仓库所有包。
