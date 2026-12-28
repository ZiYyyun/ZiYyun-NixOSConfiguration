# KDE Dotfiles

来源：[旧 Arch 备份](https://gitee.com/zhangchibang/ziyun_-arch_-kde_-config.git)。Home Manager 入口 `modules/home/config-files/kde.nix`；不要整份导入旧 Plasma 配置。

| 文件 | 用途 |
| --- | --- |
| config/plasma-org.kde.plasma.desktop-appletsrc | 底部 45px 浮动启动器/图标任务栏；顶部 36px 窗口列表、监控、托盘、时钟 |
| config/kdeglobals | Sakura Neon 配色、candy-icons |
| config/plasmashellrc / plasma-localerc | 面板与中文区域 |
| config/kwinrc | 虚拟桌面、特效、Wayland fcitx5 |
| wallpapers/ | 可选壁纸，布局不强制使用 |

托盘固定网络/显示/蓝牙，其余按需隐藏；不用不存在的 manage-inputmethod，改用 kimpanel。icontasks 的 QML 实际位于 taskmanager；锁定 nixpkgs 缺 applet QML 时由 `modules/system/desktop/kde.nix` overlay 从源码补齐。默认只用锁定 Plasma 组件，避免第三方 QML API 不匹配；Onlyrics 源码保留为可选。

调整后仅复制相关设置回仓库。KDE 保存可能原子替换链接；store 文件只读，不能期望会话直接写回。壁纸预览见 wallpapers/ZiYyun_KDE_DesktopShort.png。
