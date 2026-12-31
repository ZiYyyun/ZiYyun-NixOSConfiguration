# 协作约定

- 中文沟通；以响应、稳定性和能耗比为目标。本机 `xiaomi-book-air13`，用户 `ziyun`。
- 以 flake imports、锁文件及求值为准；区分配置、构建、激活、运行中的旧进程。
- 开始/结束检查 Git 状态；保留用户及并发改动，不重置、不提交无关内容。
- 按任务检索：先 `rg --files` / `rg -n`，再读相关片段；README 翻译和 wiki 按需读，不全量加载、不重复读。命令输出限量，长日志落临时文件后提取错误与必要上下文；不输出密钥、环境或用户内容。
- 已安装 RTK 时，概览优先 `rtk git status`、`rtk git diff --stat`；日志可用 `rtk err <命令>`，但失败必须核对退出码与原始输出。精确审查/脚本输入用原生命令，不以压缩结果代替完整证据。
- 验证与风险匹配：文档/注释改动检查差异、链接、语法；代码做局部验证，通过后不重复大构建。无明确要求不启用子 agent。
- 文档精简或重构时保留 `README*.md` 顶部的 Logo、调色板、徽章、语言切换、壁纸预览及底部装饰区，不删减视觉装饰元素。

配置边界：`configuration.nix` 全机共享；`hosts/` 选择模块/引导/磁盘；`modules/system/{hardware,desktop,services}` 放系统配置，`modules/home` 放用户配置；软件列表在 `packages/{system,home}`。自打包归 `packages/custom/{dist,source,binary,winapps}`，在 `default.nix` 注册；开发依赖归 `dev_toolchains`。小米硬件与资源策略分别归 `xiaomi-book-air13.nix`、`xiaomi-book-air13-perf.nix`。

保留锁定输入、镜像和 `stateVersion`，不改生成的磁盘 UUID；上游兼容补丁注明原因及移除条件。先取证再最小修复，不凭累计 swap/CPU/热降频归因；不默认禁用 GPU、强开 performance、关闭热管理/安全缓解或套 sysctl/i915 参数。部署、重启及活动服务按已有授权处理，保留工作会话。交付说明改动、实际验证层次、局限和生效方式。

`agent.md`、`skill.md`、`SKILL.md` 只存长期约定；bug/进度/待验证项归 [TODO.md](TODO.md)，解决后的结论与方法归独立 `wiki/*.md`，不写诊断流水账。维护流程见 [skill.md](skill.md)。
