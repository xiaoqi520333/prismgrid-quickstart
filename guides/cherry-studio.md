# Cherry Studio 保姆级接入 PrismGrid 指南

Cherry Studio 是目前最受欢迎的跨平台桌面端 AI 客户端之一。通过 PrismGrid（`https://prismgridapi.com`），只需一次配置即可在 Cherry Studio 中按量调用 **GPT、Claude、Gemini、Grok** 与 **DeepSeek / Kimi / GLM / Qwen / MiniMax** 等 57+ 款主流模型，余额永久有效。

> 在线文档版：[https://prismgridapi.com/docs/cherry-studio](https://prismgridapi.com/docs/cherry-studio)

---

## 第一步：在 PrismGrid 创建对应分档的 API 令牌

PrismGrid 采用 **16 档物理隔离线路**，每个令牌在创建时绑定一个分档（不混池、不误扣高价模型）：

1. 登录 [https://prismgridapi.com](https://prismgridapi.com)（支持 Google / GitHub 一键注册登录）。
2. 进入控制台左侧 **「令牌管理」** → 点击 **「添加令牌」**。
3. 按使用场景选择分档：
   - **日常综合 / 性价比首选**：`GPT-标准版`（`0.10x`）或 `国产-全能版`（`0.22x`，一站覆盖 20 款国产旗舰）
   - **深度写作与代码推理**：`Claude-轻享版`（`0.15x`）或 `Claude-专业版`（`0.50x`）
   - **长上下文与多模态**：`Gemini-旗舰版`（`0.70x`）
   - **xAI 推理**：`Grok-旗舰版`（`0.28x`）
4. 保存后点击复制生成的 `sk-...` 密钥。

> 如果你希望在 Cherry Studio 中同时使用多个家族的模型，建议分别创建对应分档的令牌，并在 Cherry Studio 中添加多个自定义供应商（例如「PrismGrid-GPT」、「PrismGrid-Claude」、「PrismGrid-国产」），互不干扰且成本清晰可控。

---

## 第二步：在 Cherry Studio 中添加自定义供应商

1. 打开 Cherry Studio → 左下角 **「设置」** → **「模型服务」**。
2. 点击列表底部的 **「+ 添加」**，新建一个自定义提供商：
   - **提供商名称**：`PrismGrid`（或按分档命名为 `PrismGrid-国产` / `PrismGrid-Claude`）
   - **提供商类型**：
     - GPT / 国产 / Grok 分档选择 **`OpenAI`**
     - Claude 分档建议选择 **`Anthropic`**（原生支持 Prompt Cache 透传与思考模式；也可选择 `OpenAI` 兼容协议）
     - Gemini 分档可选择 **`OpenAI`** 或 **`Gemini`**
3. 填入连接信息：
   - **API 密钥**：粘贴你刚复制的 `sk-...` 令牌
   - **API 地址（Base URL）**：
     - **OpenAI 类型**：填 `https://prismgridapi.com`（Cherry Studio 会自动拼接 `/v1`；如果看到预览地址未包含 `/v1`，可手动填 `https://prismgridapi.com/v1`，注意避免出现 `/v1/v1`）
     - **Anthropic 类型**：填 `https://prismgridapi.com`
     - **Gemini 类型**：填 `https://prismgridapi.com/v1beta`

---

## 第三步：拉取并勾选模型

1. 在该供应商页面点击 **「管理」**，Cherry Studio 会自动调用 `/v1/models` 拉取当前令牌所属分档下全部可用模型。
2. 勾选常用模型点击 **「+」** 加入列表，例如：
   - **GPT 分档**：`gpt-6.2-sol`、`gpt-6.1-sol`、`gpt-6-astra`
   - **Claude 分档**：`claude-sonnet-5`、`claude-sonnet-5-5`、`claude-opus-5-5`、`claude-haiku-5-5`
   - **国产-全能版**：`deepseek-v4.1-flash`、`deepseek-v4-pro-0813`、`kimi-k3`、`glm-5.4`、`qwen4-max`、`minimax-m4`
   - **Gemini-旗舰版**：`gemini-4-neon`、`gemini-4-carbon`、`gemini-4-hydrogen`
   - **Grok-旗舰版**：`grok-4.7`、`grok-4.6`、`grok-4.5`
3. 点击 **「检查」** 验证连通性，显示「连接成功」即可回到对话界面开始使用。

---

## 常见问题排查

### 1. 点击「管理」拉取模型为空，或提示「当前分组下无可用渠道」

每个 `sk-` 令牌只能调用其绑定分档内的模型。请检查：
- 令牌是否在「令牌管理」中选择了正确的分档；
- 尝试调用的模型 ID 是否属于该分档（可在 [https://prismgridapi.com/pricing](https://prismgridapi.com/pricing) 按分档筛选确认）。

### 2. 报错 `404 Not Found`

通常是 API 地址多拼或少拼了 `/v1`。在 Cherry Studio 中查看输入框下方实时显示的 **完整请求预览地址**：
- OpenAI 协议最终应为 `https://prismgridapi.com/v1/chat/completions`
- Anthropic 协议最终应为 `https://prismgridapi.com/v1/messages`

### 3. 如何快速排查本地网络与 Key 是否正常？

可使用本仓库自带的零依赖测试脚本：

```bash
python3 scripts/test-connection.py --api-key "sk-你的令牌"
```
