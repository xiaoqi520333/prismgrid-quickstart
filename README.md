# PrismGrid Quickstart

通过 [PrismGrid](https://prismgridapi.com) 接入 OpenAI 兼容接口或 Anthropic Messages。先确认令牌能用哪些模型，再运行客户端或 SDK 示例。

## 第一次连接

1. 在[控制台](https://prismgridapi.com/keys)创建令牌。分档决定可用模型，价格和覆盖范围以[实时模型广场](https://prismgridapi.com/pricing)为准。
2. 克隆仓库并进入目录：

   ```sh
   git clone https://github.com/xiaoqi520333/prismgrid-quickstart.git
   cd prismgrid-quickstart
   ```

3. 将令牌放入当前终端的 `PRISMGRID_API_KEY`。推荐从密码管理器注入，或使用隐藏输入，避免把真实密钥写入命令历史。例如在 Bash 中运行 `read -rs -p 'PrismGrid API key: ' PRISMGRID_API_KEY; export PRISMGRID_API_KEY; echo`。在 PowerShell 7 中运行 `$env:PRISMGRID_API_KEY = Read-Host 'PrismGrid API key' -MaskInput`。
4. 使用 Python 3 运行 `python scripts/test-connection.py`（macOS / Linux 可用 `python3`）。默认只列出模型，不发送推理请求。需要测试生成时，运行 `python scripts/test-connection.py --model 模型ID`；测试 Claude 原生接口时再加 `--protocol anthropic`。生成请求可能计费。

## 配置客户端

- [Cherry Studio](guides/cherry-studio.md)：添加提供商、检查最终请求地址并拉取模型。
- [Claude Code](guides/claude-code.md)：使用 Claude 分档令牌，Base URL 为 `https://prismgridapi.com`（不加 `/v1`）。[Bash 脚本](scripts/setup-claude-code.sh)和 [PowerShell 脚本](scripts/setup-claude-code.ps1)都可读取 `PRISMGRID_API_KEY`。先用 `--dry-run` 或 `-DryRun` 预览；正式运行会更新本机 `~/.claude/settings.json`。该文件及备份可能包含明文令牌，请勿分享。
- [Cline / Roo Code / Cursor](guides/cline-roo-code.md)：OpenAI Compatible 的 Base URL 为 `https://prismgridapi.com/v1`。
- [国产模型调用](guides/domestic-models.md)与[分档对照](guides/pricing-tiers.md)：仓库中的型号和倍率为 2026-12-07 快照，使用前请核对当前令牌的模型列表。

## 代码示例

| 示例 | 安装与运行 |
| --- | --- |
| [Python：OpenAI 流式输出](examples/python/openai_chat.py) | `python -m pip install openai`，然后 `python examples/python/openai_chat.py`。可用 `PRISMGRID_MODEL` 指定模型。 |
| [Python：Anthropic Messages](examples/python/anthropic_messages.py) | `python -m pip install anthropic`，然后 `python examples/python/anthropic_messages.py`。使用 Claude 分档令牌。 |
| [Python：国产模型对比](examples/python/domestic_models.py) | 安装 `openai` 后运行 `python examples/python/domestic_models.py`。会依次请求 5 个模型，请先核对分档和预算。 |
| [Node.js：OpenAI 对话](examples/node/openai_chat.mjs) | `npm install openai`，然后 `node examples/node/openai_chat.mjs`。可用 `PRISMGRID_MODEL` 指定模型。 |
| [cURL：三种生成协议](examples/curl/examples.sh) | `bash examples/curl/examples.sh` 只列模型。加 `openai`、`anthropic` 或 `gemini` 参数会发送一次对应协议的生成请求。 |

## Agent 技能（Claude Code / Codex / Cursor / Cline）

开源技能仓库 [prismgrid-skill](https://github.com/xiaoqi520333/prismgrid-skill)：装进 Agent 的 skills 目录后，Agent 可以用实时数据帮你选模型/分档、对比价格、验证令牌（`doctor` 真实最小请求）、生成客户端配置、排查 401/403/404/429 与「无可用渠道」。仅依赖 Python 3.8+ 标准库，含中英文 README。

以 Claude Code 为例（macOS / Linux）：

```sh
git clone https://github.com/xiaoqi520333/prismgrid-skill.git ~/.claude/skills/prismgrid-skill
```

Windows PowerShell 克隆到 `$env:USERPROFILE\.claude\skills\prismgrid-skill`；Codex / Cursor / Cline 分别对应 `~/.codex/skills`、`~/.cursor/skills`、`~/.cline/skills`。

[官网文档](https://prismgridapi.com/docs) · [Agent 入口](https://prismgridapi.com/agents.md) · [连通性诊断脚本](scripts/test-connection.py) · [MIT License](LICENSE)
