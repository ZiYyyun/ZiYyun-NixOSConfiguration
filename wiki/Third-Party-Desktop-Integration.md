# 第三方版本与桌面集成

## TRAE

官方 API：`https://api.trae.com.cn/icube/api/v1/native/version/trae/cn/latest`。选 manifest.linux.download 中 region=cn 的 x64.deb，与 versions 同区域/架构 URL 交叉核对。URL 给构建号，营销 appVersion 仅展示；deb control.Version 是 VSCode 版本加时间戳，不能校验 TRAE 构建。

下载后验证 `usr/share/trae-cn/resources/app/product.json` 的 tronBuildVersion、平台、架构，再写 hash 并构建。客户端 check_update 有机器/渠道灰度，本机日志可能只有目录 URL；不要用它们判断公开安装器最新。API 失败、回退或元数据冲突应失败，不当作最新。

## Dock

窗口 ID、desktop 文件名和 StartupWMClass 需匹配，图标存在不等于归属正确。OpenCode ID 为 ai.opencode.desktop，入口 ai.opencode.desktop.desktop，图标 opencode-desktop。用 symlinkJoin 修 desktop 元数据，无需重编译 Electron；旧入口 NoDisplay=true 兼容固定项，激活后检查实际窗口分组。

## VMware

目标主机启用 `virtualisation.vmware.host.enable`，由模块配 Workstation、对应 boot.kernelPackages 的 vmmon/vmnet、特权 wrapper、网络/USB 服务；只装 GUI 包不足。先构建 GUI 和 kernelPackages.vmware，再验证系统。激活后查服务与 /dev/vmmon；运行内核不同需重启匹配。THP 性能策略按实测决定。
