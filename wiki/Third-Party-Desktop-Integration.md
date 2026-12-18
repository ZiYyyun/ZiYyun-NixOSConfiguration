# 第三方桌面应用的版本与入口验证

## TRAE 官方版本发现

官网公开清单 `https://api.trae.com.cn/icube/api/v1/native/version/trae/cn/latest` 的 `manifest.linux.download` 给出各区域和架构的实际下载 URL。选择 `region=cn` 的 `x64.deb`，并与 `versions` 中同区域、同架构的 URL 交叉核对。

TRAE 有三套版本：营销版本 `appVersion`、构建号 `tronBuildVersion`、底层 VS Code `version`。配方使用 CDN 路径中的构建号；deb control.Version 采用 VS Code 版本加时间戳，不能拿它验证 TRAE 构建。下载后读取包内 `usr/share/trae-cn/resources/app/product.json`，验证构建号、平台和架构，再写 hash 并构建。

客户端 check_update 接口可能按机器/渠道灰度返回不同版本，本机日志也可能只含目录 URL。公共下载清单适合安装器更新，不需要机器标识或登录凭据。清单失败、版本回退、元数据冲突都应报失败，避免把“没找到”解释为“已最新”。

## Electron 桌面标识

GNOME Dock 把窗口与 desktop 文件对应时，文件名、应用 ID、StartupWMClass 必须与实际窗口一致。图标文件存在并不能证明匹配正确。OpenCode 的 Linux ID 为 `ai.opencode.desktop`；入口应为 `ai.opencode.desktop.desktop`，图标仍可使用 `opencode-desktop`。

修复已有包的 desktop 元数据可用 symlinkJoin，避免重编译 Electron。旧入口可以保留 `NoDisplay=true` 以兼容已固定的 Dock 项；最终仍需激活并检查真实窗口分组。

## VMware 宿主集成

在目标主机启用 `virtualisation.vmware.host.enable`，由 nixpkgs 模块一起配置 Workstation、与 boot.kernelPackages 对应的 vmmon/vmnet、特权 wrapper 和网络/USB 服务。只添加 environment.systemPackages 不足以完成安装。

先分别构建 Workstation 与当前 kernelPackages.vmware，再构建系统；激活后检查模块设备与服务。若运行内核与新系统内核不同，需要重启进入匹配内核。不要仅因模块说明中的性能提示就全局禁用 THP，应在实际虚拟机负载下测量。
