# Cline / Roo Code / Cursor 接入 PrismGrid 指南

Cline、Roo Code 与 Cursor 等 AI 编程工具在执行多步 Agent 循环时会高频发起代码读取、搜索与补丁编辑请求。搭配 PrismGrid 的 **高缓存物理隔离线路**，可以显著降低多轮编码的 Token 成本，同时自由切换 GPT、Claude 与国产旗舰模型。

> 在线文档版：[https://prismgridapi.com/docs/cline](https://prismgridapi.com/docs/cline)

---

## 一、Cline / Roo Code 配置步骤

Cline 与 Roo Code 支持 **OpenAI Compatible** 与 **Anthropic** 两种模式。

### 方案 A：OpenAI Compatible 模式（通用 GPT / 国产 / Gemini / Grok / Claude）

1. 在 VS Code 中打开 Cline 或 Roo Code 侧边栏 → 点击右上角齿轮进入 **Settings（设置）**。
2. 按下表填写配置：

| 配置项 | 填写内容 |
| :--- | :--- |
| **API Provider** | `OpenAI Compatible` |
| **Base URL** | `https://prismgridapi.com/v1` |
| **API Key** | 对应分档的 `sk-...` 令牌 |
| **Model ID** | 从所选分档的可用模型中填写（见下方推荐表） |

3. 如果你的分档支持 Prompt Cache（如 `GPT-旗舰版`、`Claude-专业版`、`国产-全能版`），建议在 Roo Code / Cline 中勾选 **Use Prompt Caching**（如插件版本支持）。

### 方案 B：Anthropic 原生模式（推荐给 Claude 分档用户）

使用 `Claude-轻享版` / `Claude-专业版` / `Claude-尊享版` 令牌时，优先走 Anthropic 原生协议以获得完整的缓存透传与思考模式支持：

| 配置项 | 填写内容 |
| :--- | :--- |
| **API Provider** | `Anthropic` |
| **Use custom base URL** | 勾选并填写 `https://prismgridapi.com`（不带 `/v1`） |
| **Anthropic API Key** | 你的 Claude 分档 `sk-...` 令牌 |
| **Model** | `claude-sonnet-5`、`claude-sonnet-5-5` 或 `claude-opus-5-5` |

---

## 二、Cursor 自定义 API 配置步骤

1. 打开 Cursor → **Settings (`Ctrl+,` / `Cmd+,`)** → **Models**。
2. 展开 **OpenAI API Key**：
   - 打开 **Override OpenAI Base URL**，填写：`https://prismgridapi.com/v1`
   - 在 **OpenAI API Key** 中填入对应分档的 `sk-...` 令牌
3. 点击 **+ Add model** 添加你所选分档内支持的模型名称（如 `gpt-6.2-sol`、`deepseek-v4.1-flash`、`glm-5.4` 等），并点击 **Verify** 验证通过。

> 提示：Cursor 官方部分内置功能（如 Tab 自动补全）仍依赖 Cursor 自身订阅；自定义 API Key 主要用于 Chat / Agent 对话调用。

---

## 三、不同预算与场景的推荐分档组合

| 编码场景 | 推荐分档 | 倍率 | 推荐模型 ID |
| :--- | :--- | :--- | :--- |
| **极致低成本日常编码 / Agent 跑批** | `国产-全能版` 或 `国产-标准版` | `0.22x` / `0.14x` | `deepseek-v4.1-flash`、`kimi-k2.7-code`、`glm-5.4`、`qwen4-max` |
| **GPT 高性价比主力开发** | `GPT-标准版` | `0.10x` | `gpt-6.2-sol`、`gpt-6.1-sol`、`gpt-6-astra` |
| **高频极速补全与并发重构** | `GPT-高速版` / `GPT-专线版` | `0.20x` / `0.35x` | `gpt-6.2-sol`、`gpt-6.2-astra` |
| **复杂多文件架构与高难 Bug** | `Claude-轻享版` / `Claude-专业版` | `0.15x` / `0.50x` | `claude-sonnet-5`、`claude-sonnet-5-5`、`claude-opus-5-5` |

### 搭配 Roo Code 多模式（Modes）省钱技巧

Roo Code 支持给不同角色（Architect / Code / Ask / Debug）绑定不同的 API Configuration Profile：
- **Architect / Debug 模式**：绑定 `Claude-专业版`（`claude-opus-5-5` 或 `claude-sonnet-5-5`）负责规划与定位疑难根因；
- **Code / Ask 模式**：绑定 `国产-全能版`（`kimi-k2.7-code` / `deepseek-v4.1-flash`）或 `GPT-标准版`（`gpt-6.1-sol`）执行批量编码与问答。

---

## 四、常见问题

- **提示 `model not found` 或「当前分组下无可用渠道」**：请确认 Model ID 拼写与令牌所属分档匹配，可用 `python3 scripts/test-connection.py --api-key "sk-..."` 列出当前令牌全部可用模型 ID。
- **报 `404`**：检查 OpenAI Compatible 模式下 Base URL 是否为 `https://prismgridapi.com/v1`，Anthropic 模式下是否为 `https://prismgridapi.com`。
