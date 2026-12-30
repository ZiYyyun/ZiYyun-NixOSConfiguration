# 软件更新

| 范围 | 入口 |
| --- | --- |
| nixpkgs / Home Manager 等输入 | `nix flake update <input>` |
| 已支持的自打包 | `bash packages/custom/update.sh` |
| Flatpak | `flatpak update` |
| 系统激活 | `sudo nixos-rebuild switch --flake .#<host>` |

## switch 前批量更新

小米启用 `programs.custom-update-rebuild` 后，匹配本地仓库的显式 `switch --flake` 在求值前以仓库用户运行更新器，再转交原生 rebuild；首次部署包装入口不触发新钩子，需先手动批量更新。其他主机按需启用。不会自动更新 flake.lock、git add/commit/push。

```bash
bash packages/custom/update.sh --check
bash packages/custom/update.sh --bump --all --verify
bash packages/custom/update.sh --bump trae-code <build-version> --verify
sudo nixos-rebuild switch --flake .#xiaomi-book-air13
# 离线恢复
sudo nixos-rebuild switch --flake .#xiaomi-book-air13 --skip-custom-updates
```

所有写入均构建验证，`--verify` 保留兼容；缺工具时使用锁定 nixpkgs 的临时 shell。build/test/boot、rollback、store-path、远端/其他 flake、未显式 --flake、直接调用原生命令或 nh 不触发更新。

| 包 | 版本来源 |
| --- | --- |
| qwen / cc-switch | GitHub latest；核对官方 Release Asset API 附件后由宿主下载，再 prefetch-file 算 hash |
| flex-movie | 官方 Tauri JSON |
| trae-code | 官方 Linux stable 中国区 x64 deb 清单，可指定构建号 |
| codebuddy | 上游 Makefile 的 base URL、version/build/hash、suffix（兼容 WorkBuddyCode 改名） |
| qoder-cn（别名 qoder） | 下载移动 deb URL，读 control.Version 与实际 hash；不凭 HEAD 判断最新 |

`--all` 仅指已支持集合；其他包保持声明版本并列为未自动化，依赖锁/npm hash/厂商 CLI/Wine 资源需专门策略。TRAE URL 构建号、营销版本与底层 VSCode 版本不可混淆，产品元数据验证见 [桌面集成](Third-Party-Desktop-Integration.md)。清单失败或冲突不能视作“已最新”。

失败语义：先探测，已最新的配方即使未提交也可保留；与 HEAD 的差异仅限 version、源 URL、源 hash 时允许连续更新，其他未提交改动拒绝覆盖；单包失败恢复精确原文，继续其他包，汇总非零退出阻止 switch。成功包修改保留供处理后重试或显式跳过更新。更新与 switch 各有锁；期间勿用其他入口改同一配方。探测/预取/构建有超时，构建限 2 作业×2 核。GitHub 附件优先通过代理访问官方 Asset API，境内 CDN 先直连；均失败即报错，不再进入额外的 Nix 联网兜底。Ctrl-C 会清理本次下载子进程。本机代理未监听会明确提示开启 FlClash，不能把探测失败视为已最新。构建不代表 GUI 回归。模块接口见 [设计与复用](Rebuild-Before-Switch-Updates.md)。

## 输入与其他应用

```bash
nix flake update nixpkgs
nix flake update home-manager
flatpak update
flatpak remote-info flathub <app-id>
journalctl -u nixos-upgrade -n 30
```

nixpkgs 用 TUNA Git 镜像；网络异常可 `timeout 15 git ls-remote https://mirrors.tuna.tsinghua.edu.cn/git/nixpkgs.git HEAD`，不要替换成重打包的 channel tarball。固定 commit tarball 输入要改 flake.nix 中 rev，再只重锁该输入。system.autoUpgrade 每周仅更新 nixpkgs 并 switch，不自动重启。

Flatpak 清单只声明应用，activation 不更新版本；托管 oneshot 下载阻塞时查看服务日志，可手动 flatpak update。Steam 包归 nixpkgs，客户端仍自行更新；启动无界面时看 `~/.local/share/Steam/logs/bootstrap_log.txt` 的下载进度，不凭进程存在判断成功。

新模块报不存在时检查未跟踪文件；GUI 未变化需检查新配置是否激活、应用是否完整重启。清理可 `sudo nix-collect-garbage --delete-older-than 14d`；`-d` 会删除旧代及回滚入口。
