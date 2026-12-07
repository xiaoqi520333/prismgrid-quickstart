# Claude Code 国内直连配置教程（PrismGrid）

PrismGrid 原生兼容 **Anthropic Messages API (`/v1/messages`)** 并完整透传 **Prompt Caching（提示词缓存）** 与 **Extended Thinking（深度思考）**，可直接作为 Claude Code CLI 及 VS Code / Cursor / JetBrains Claude Code 插件的上游后端，无需代理折腾，按量计费且余额永久有效。

> 在线文档版：[https://prismgridapi.com/docs/claude-code](https://prismgridapi.com/docs/claude-code)

---

## 推荐分档选择

在 [https://prismgridapi.com](https://prismgridapi.com) 控制台 **「令牌管理」** 创建令牌时，从以下 3 个 Claude 物理隔离分档中按需选择：

| 分档名称 | 倍率（相对官方原价） | 覆盖模型数 | 推荐场景 |
| :--- | :--- | :--- | :--- |
| **Claude-轻享版** | `0.15x`（1.5 折） | 7 款主力型号 | 日常开发、中等复杂度重构、高性价比长会话（缓存复用表现优秀） |
| **Claude-专业版** | `0.50x`（5 折） | 14 款全系型号 | 高强度工程开发、复杂架构与代码生成（均衡主力线路） |
| **Claude-尊享版** | `1.00x`（官方原价） | 14 款全系（含 Fable 5.2） | 原生深度思考与思维链完整透传、严苛生产级任务 |

---

## 方式一：使用本仓库一键脚本配置（推荐）

### macOS / Linux

```bash
chmod +x scripts/setup-claude-code.sh
./scripts/setup-claude-code.sh --api-key "sk-替换为你的Claude分档令牌"
```

如需同时指定默认模型（例如 `claude-sonnet-5`）：

```bash
./scripts/setup-claude-code.sh \
  --api-key "sk-替换为你的Claude分档令牌" \
  --model "claude-sonnet-5"
```

### Windows PowerShell

```powershell
.\scripts\setup-claude-code.ps1 -ApiKey "sk-替换为你的Claude分档令牌"
```

如需写入当前用户永久环境变量并同步 `~/.claude/settings.json`：

```powershell
.\scripts\setup-claude-code.ps1 -ApiKey "sk-替换为你的Claude分档令牌" -Persist
```

---

## 方式二：手动配置环境变量或 `settings.json`

### 1. 通过 `~/.claude/settings.json`（推荐，CLI 与 IDE 插件通用）

编辑（或新建）`~/.claude/settings.json`（Windows 为 `%USERPROFILE%\.claude\settings.json`）：

```json
{
  "env": {
    "ANTHROPIC_BASE_URL": "https://prismgridapi.com",
    "ANTHROPIC_AUTH_TOKEN": "sk-替换为你的Claude分档令牌",
    "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1"
  }
}
```

> 注意：`ANTHROPIC_BASE_URL` 填 **`https://prismgridapi.com`**（不要在末尾加 `/v1`），Claude Code 会自动请求 `/v1/messages`。

### 2. 通过终端环境变量临时启动

**macOS / Linux：**

```bash
export ANTHROPIC_BASE_URL="https://prismgridapi.com"
export ANTHROPIC_AUTH_TOKEN="sk-替换为你的Claude分档令牌"
export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
claude
```

**Windows PowerShell：**

```powershell
$env:ANTHROPIC_BASE_URL = "https://prismgridapi.com"
$env:ANTHROPIC_AUTH_TOKEN = "sk-替换为你的Claude分档令牌"
$env:CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = "1"
claude
```

---

## 验证连通性

在启动 Claude Code 前，可先用内置测试脚本确认 Anthropic 原生协议与令牌分档均正常：

```bash
python3 scripts/test-connection.py \
  --api-key "sk-替换为你的Claude分档令牌" \
  --protocol anthropic \
  --model "claude-sonnet-5"
```

---

## 省钱与稳定性实用技巧

1. **善用 Prompt Cache 与 `/compact`**：Claude Code 多轮对话依赖 Anthropic 5 分钟缓存窗口。在同一个任务内保持连续对话可大幅命中缓存（缓存读取成本远低于首次输入）；切换到全新任务时用 `/clear` 清理无关历史上下文。
2. **模型按任务分层切换**：日常阅读代码、写测试和局部修改用 `claude-sonnet-5` / `claude-sonnet-5-5`；遇到棘手的多模块重构或疑难 Bug 再通过 `/model` 切到 `claude-opus-5-5`。
3. **禁止混用跨分档 Key**：如果你的令牌创建在 `GPT-标准版` 或 `国产-全能版`，在 Claude Code 中调用 `claude-*` 模型会直接返回无可用渠道。请确保令牌分档为 `Claude-轻享版` / `Claude-专业版` / `Claude-尊享版`。
4. **查看精确扣费与缓存命中**：在 PrismGrid 控制台左侧 **「日志」** 页面，可以逐条查看每次请求的输入 Token、输出 Token、缓存创建/读取 Token 与精确扣费金额。
