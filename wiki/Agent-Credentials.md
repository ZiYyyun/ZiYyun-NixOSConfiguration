# 本机 Agent 凭据

Claude 中转入口使用 SOPS 渲染的 `~/.claude/settings.json`。Hermes 私有配置位于 `~/.hermes/config.yaml`、`.env` 和 `auth.json`，不提交这些文件；自定义 provider 用 `key_env` 引用凭据。Claude 中转使用 Anthropic Messages 协议。

GPT 订阅使用 Hermes 原生 `openai-codex` provider，通过上游导入流程使用本机 Codex 登录，不把 OAuth 当 API key。模型切换使用 `hermes model`。

Antigravity 订阅保留在 agy 中；Hermes 的 `local-antigravity` 本地 skill 通过 terminal 调用 `agy --mode plan --print-timeout 120s --print="任务"`。它是工具委托，不是 Hermes 原生 HTTP 模型后端，CLI 登录仍需有效。

CC Switch 数据库可含明文密钥。SOPS 不会自动加密这个运行中 SQLite 数据库；应用目录、数据库及备份应仅允许本人访问。Home Manager 的 private-agent-data activation 移除组及其他用户权限，并保留文件原有执行位。不要直接加密数据库而破坏客户端读取；云同步与备份需另行加密。

新主机应重新登录各订阅，并配置自己的 SOPS recipient；不复制个人 OAuth、私钥或运行数据库到仓库。
