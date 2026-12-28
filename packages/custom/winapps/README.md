# Wine 应用

固定官方安装包与 hash，独立 prefix `~/.local/share/winapps/<pname>` 保留用户数据；也安装桌面入口。

| 包 | 来源 / 模式 |
| --- | --- |
| feiq | feiq18.com/down/feiq.zip，解包运行 |
| redspider-student | 3000soft.net 的 red_spider_v* zip，首次静默 InstallShield 安装 |

```bash
nix run .#feiq
nix run .#redspider-student
```

wrapper 首次 wineboot，注入中文字体/替换映射并修复旧 prefix；红蜘蛛用 setup.exe /s 与响应文件安装。字体选择以 wine-app.nix 为准；前缀含运行期状态，不能视为纯构建产物。

更新 FeiQ 的源/hash；红蜘蛛在 redspider.nix 更新 URL/hash。Wine 版本、位数和显示驱动以 wine-app.nix 配方为准，兼容性修改局限到应用。LAN 广播直接走宿主网络，飞秋需 TCP/UDP 2425；防火墙规则见根 configuration.nix。
