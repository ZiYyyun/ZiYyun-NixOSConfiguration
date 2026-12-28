# TODO

## Niri + Noctalia

- [x] 共享启用 Noctalia，绕过 tarball 缺 Git rev；服务绑定 niri.service，去重复 shell/mako/satellite；KDL 改 store 快照，设置首次初始化。
- [x] 首版构建、配置校验、隔离嵌套启动及七主机 toplevel drv 求值通过。
- [x] 最终 libqalculate 5.12 包构建成功；七主机 toplevel drv 求值通过；隔离 X11 嵌套会话验证 IPC、启动器/控制中心/设置/切换器、截图、通知与 shell 退出。
- [ ] 在线插件源与首次设置冷启动延时回归：原生 IPC 客户端限 2 秒，隔离测试使用更长设置请求等待；不把嵌套测试延时直接归因于真实会话。
- [ ] 各主机激活、SDDM 重登，验证面板/壁纸/通知/启动器/音量亮度及服务退出；sudo 需密码。FlClash 改动独立保留。

## 小米响应与能耗

- [x] TRAE/Qoder/CodeBuddy 补 GL 依赖并构建；TRAE 独立 profile 确认 Mesa/Intel render node，方法见 [GL](wiki/Electron-GL-Runtime.md)。
- [ ] 激活后完整重启 TRAE，复测工作区切换/输入/滚动；Qoder/CodeBuddy GUI 回归。
- [ ] 仍卡顿时同步测主缺页、vmstat、PSI、GPU/扩展；历史 7.3 GiB swap 未与事件关联。
- [ ] 同供电/亮度/负载比较 SCX/EEVDF、延迟/CPU/功耗及热降频增量；按实际负载评估 WayDroid/Docker。历史 11.6W 电池单点与降频累计不能证明收益。

## 更新与桌面应用

- [x] switch 前更新模块、互斥/超时、dirty 保护、失败精确恢复、无自动提交；六包探测及 Qwen 实际更新调用已验证。
- [x] TRAE 官方 API + 产品元数据验证，deb 2.3.118797 / 应用 3.4.37 构建通过。
- [ ] 首次部署包装入口，验证真实 switch 并移除旧定时器；sudo 需密码。
- [ ] 真实新版本升级与 GUI 回归；扩展 dsh/qoder-cli-cn/qoder-wake 等，--all 尚非全部自打包。
- [ ] 确认提交推送；先前远端凭据无效。
- [x] 小米 VMware host、Workstation 25H2u1 与 6.18.62 模块包构建/获取成功。
- [ ] 激活验证 VMware 服务、vmmon、NAT、USB，sudo 需密码。
- [x] OpenCode desktop ID/StartupWMClass 修正并构建；旧 Dock 入口兼容。
- [ ] 激活复测 OpenCode 图标/窗口分组。
- [ ] Antigravity 暂缓：旧 profile 禁第三方扩展仍有 Preact 循环，干净 profile 未复现；两候选补丁已撤回。另有证书过期，未关闭 TLS。

已完成：Nixvim 配置、Yazi 插件。
