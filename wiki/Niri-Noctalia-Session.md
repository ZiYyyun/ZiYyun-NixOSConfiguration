# Niri + Noctalia

SDDM 的 niri-session 导入登录环境到 systemd 用户管理器/D-Bus 并启动 niri.service，Niri 就绪后发布显示环境；勿另套 dbus-run-session 或写死显示号。

共享 niri.nix 导入 noctalia.nix，覆盖 GNOME/KDE + Niri 主机。tarball 输入无 shortRev/dirtyShortRev，直接调用锁定源码 nix/package.nix，传由 narHash 派生的 rev；保留 nixpkgs 的 libqalculate 5.10→5.12 启动崩溃修复。

锁定 Niri 26.04 提供 Type=notify 的 niri.service，无 niri-session.target。Noctalia 的 WantedBy/After/PartOf 绑定 niri.service，随其就绪启动、退出停止；绑定 graphical-session.target 会在其他桌面启动。Niri 自管 satellite、Noctalia 自带通知，不在 KDL 重启 shell/mako/satellite。Mod+D fuzzel、Mod+T WezTerm 可作诊断入口。

Niri KDL 用 store 快照，不依赖固定 Git checkout；修改后需激活。Noctalia settings.toml 只首次复制为可写文件，后续保留界面设置；壁纸由 Home Manager 部署。

```bash
sudo nixos-rebuild switch --flake .#<host>
systemctl --user status niri.service noctalia.service
journalctl --user -b -u niri.service -u noctalia.service -n 50
niri validate
noctalia config validate
```

保存工作后注销，从 SDDM 重登 Niri；检查面板、壁纸、启动器、通知、音量/亮度及退出清理，其他桌面不应自启 Noctalia。构建/求值不替代真实登录验证。

隔离 GUI 冒烟测试（已有 X11/Xwayland 会话）：

```bash
nix-shell --impure tests/niri-noctalia-smoke.nix --run 'bash tests/niri-noctalia-smoke.sh /nix/store/...-noctalia'
```

测试用临时 XDG 目录、无服务自动激活的独立 D-Bus 和嵌套 X11 Niri；验证 IPC/UI、截图、通知总线与 shell 退出。可选插件源关闭，设置冷启动用 20 秒 IPC 等待（原生客户端仅 2 秒）；不覆盖在线插件。X11 动态库只在测试 shell 提供，不改变系统环境；不使用 --session。日志保留在输出目录。真实 SDDM、音量/亮度硬件和 systemd 会话退出仍需目标机验证。
