# PrismGrid 16 档物理隔离线路与费率完整说明

PrismGrid 采用 **「令牌绑定分档、线路物理隔离」** 机制：创建 `sk-` 令牌时必须选定一个分档，该令牌发出的所有请求只会路由至对应分档的专属上游通道，**不混池、不偷偷切低价模型、不误触发高价分档**。

> 实时分档费率与 57+ 款模型单价（按每百万 Token 展示）请以在线页面为准：[https://prismgridapi.com/pricing](https://prismgridapi.com/pricing)
> 在线文档版：[https://prismgridapi.com/docs/pricing-tiers](https://prismgridapi.com/docs/pricing-tiers)

---

## 计费公式说明

- **倍率（Group Ratio）** 表示相对模型官方原价（`1.00x`）的折算系数。例如 `0.10x` 即官方原价的 **1 折**，`0.50x` 即 **5 折**。
- **按量计费，余额永久有效**：无月费、不按月清零；所有请求可在控制台 **「日志」** 中核对输入/输出 Token、缓存命中 Token 与精确扣费。
- **安全拦截 0 扣费**：触发内容安全防护的请求不会发往上游模型，也不会扣除任何额度。

---

## 一、GPT 系列（6 档，`0.08x ~ 0.55x`）

| 分档名称 | 倍率 | 模型数 | 线路说明 | 可用模型 |
| :--- | :--- | :--- | :--- | :--- |
| **GPT-尝鲜版** | `0.08x` | 9 | 入门特惠线路，适合日常轻度对话与测试；注：`gpt-6.1-sol` 按 272k 上下文计费，费率可能随负载微调 | `gpt-5.6`, `gpt-5.6-sol`, `gpt-6`, `gpt-6-astra`, `gpt-6-sol`, `gpt-6.1-sol`, `gpt-6.1-terra`, `gpt-6.2-astra`, `gpt-6.2-sol` |
| **GPT-经济版** | `0.09x` | 7 | 高性价比常规线路，日常问答与轻量任务稳定可用，适合预算优先的个人用户 | `gpt-5.6-sol`, `gpt-5.6-terra`, `gpt-6-astra`, `gpt-6-sol`, `gpt-6.1-sol`, `gpt-6.2-astra`, `gpt-6.2-sol` |
| **GPT-标准版** | `0.10x` | 9 | **主力推荐线路**，上下文缓存命中率高、推理质量稳定，常规响应速度（暂不含极速模式） | `gpt-5.6`, `gpt-5.6-sol`, `gpt-6`, `gpt-6-astra`, `gpt-6-sol`, `gpt-6.1-sol`, `gpt-6.1-terra`, `gpt-6.2-astra`, `gpt-6.2-sol` |
| **GPT-高速版** | `0.20x` | 5 | 高并发提速线路，完整推理质量，支持 Fast 与 Ultrafast 极速响应模式 | `gpt-6-astra`, `gpt-6-sol`, `gpt-6.1-sol`, `gpt-6.2-astra`, `gpt-6.2-sol` |
| **GPT-专线版** | `0.35x` | 8 | 独立商业直连线路，响应快、波动小，面向高频编程与生产环境调用 | `gpt-5.6-sol`, `gpt-5.6-terra`, `gpt-6-astra`, `gpt-6-sol`, `gpt-6.1-sol`, `gpt-6.1-terra`, `gpt-6.2-astra`, `gpt-6.2-sol` |
| **GPT-旗舰版** | `0.55x` | 8 | 最高规格官方直连线路，完整支持 Prompt 缓存创建与高命中复用，适合严苛生产业务 | `gpt-5.6-sol`, `gpt-5.6-terra`, `gpt-6-astra`, `gpt-6-sol`, `gpt-6.1-sol`, `gpt-6.1-terra`, `gpt-6.2-astra`, `gpt-6.2-sol` |

---

## 二、Claude 系列（3 档，`0.15x ~ 1.00x`）

| 分档名称 | 倍率 | 模型数 | 线路说明 | 可用模型 |
| :--- | :--- | :--- | :--- | :--- |
| **Claude-轻享版** | `0.15x` | 7 | 高性价比精选线路，缓存复用表现优秀，覆盖主力 Opus / Sonnet / Haiku 7 款常用型号 | `claude-haiku-4-5`, `claude-opus-4-6`, `claude-opus-4-8`, `claude-opus-5`, `claude-opus-5-5`, `claude-sonnet-4-6`, `claude-sonnet-5` |
| **Claude-专业版** | `0.50x` | 14 | 均衡主力线路，逻辑推理与代码生成表现出色，完整覆盖 14 款 Claude 全系型号 | `claude-fable-5`, `claude-fable-5-1`, `claude-haiku-4-5-20251001`, `claude-haiku-5-5`, `claude-opus-4-5-20251101`, `claude-opus-4-6`, `claude-opus-4-7`, `claude-opus-4-8`, `claude-opus-5`, `claude-opus-5-5`, `claude-sonnet-4-5-20250929`, `claude-sonnet-4-6`, `claude-sonnet-5`, `claude-sonnet-5-5` |
| **Claude-尊享版** | `1.00x` | 14 | 顶配完整版线路，原生支持深度思考与思维链输出透传，覆盖含 Fable 5.2 在内的 14 款全系模型 | `claude-fable-5`, `claude-fable-5-1`, `claude-fable-5-2`, `claude-haiku-4-5`, `claude-haiku-4-5-20251001`, `claude-haiku-5-5`, `claude-opus-4-6`, `claude-opus-4-7`, `claude-opus-4-8`, `claude-opus-5`, `claude-opus-5-5`, `claude-sonnet-4-6`, `claude-sonnet-5`, `claude-sonnet-5-5` |

---

## 三、国产大模型系列（5 档，`0.10x ~ 0.55x`）

| 分档名称 | 倍率 | 模型数 | 线路说明 | 可用模型 |
| :--- | :--- | :--- | :--- | :--- |
| **国产-尝鲜版** | `0.10x` | 4 | 精选 4 款热门国产主力模型，高缓存直连，DeepSeek 全时段按低谷费率计费 | `deepseek-v4.1-flash`, `glm-5.3`, `kimi-k3`, `mimo-v2.6-pro` |
| **国产-标准版** | `0.14x` | 6 | 高缓存日常稳定线路，全天候在线，覆盖 DeepSeek / GLM / Kimi 6 款主力型号，DeepSeek 按官方峰谷计费 | `deepseek-v4-pro`, `deepseek-v4.1-flash`, `deepseek-v4.1-flash-1017`, `glm-5.3`, `glm-5.3-flash`, `kimi-k3.1-pro` |
| **国产-增强版** | `0.18x` | 6 | 多路冗余高稳定线路，高峰期更抗波动，覆盖 6 款核心国产模型，DeepSeek 按官方峰谷计费 | `deepseek-v4-pro`, `deepseek-v4.1-flash`, `glm-5.3`, `glm-5.3-flash`, `kimi-k3.1-pro`, `minimax-m3.1-flash` |
| **国产-全能版** | `0.22x` | 20 | 一站式 20 款国产大模型全覆盖（含 DeepSeek / Kimi / 智谱 / 通义 / 混元 / MiniMax / 小米 / 阶跃），高稳高缓 | `deepseek-v4-pro-0813`, `deepseek-v4.1-flash`, `glm-5.1`, `glm-5.2`, `glm-5.3`, `glm-5.3-flash`, `glm-5.4`, `hy4flash`, `hy4std`, `kimi-k2.6`, `kimi-k2.7-code`, `kimi-k2.8-preview`, `kimi-k3`, `kimi-k3.1-pro`, `mimo-v2.6-pro`, `minimax-m3`, `minimax-m3.1-flash`, `minimax-m4`, `qwen4-max`, `step-5-preview` |
| **国产-直连版** | `0.55x` | 12 | DeepSeek / 智谱 GLM / Kimi 原厂商业接口直连，含搜索/抓取/OCR/语音工具模型，支持官方峰谷计费 | `deepseek-flash`, `deepseek-v4-pro`, `deepseek-v4.1-flash`, `glm-5.3`, `glm-5.3-flash`, `glm-5.3-flashx`, `glm-5.4`, `kimi-k2.6`, `kimi-k2.7-code`, `kimi-k3`, `kimi-k3.1-pro`, `kimi-k3.1-pro-highspeed` |

---

## 四、Grok 与 Gemini 专属分档（2 档）

| 分档名称 | 倍率 | 模型数 | 线路说明 | 可用模型 |
| :--- | :--- | :--- | :--- | :--- |
| **Grok-旗舰版** | `0.28x` | 3 | xAI 高配专属线路，完整支持 Grok 4.5 / 4.6 / 4.7 对话与深度推理 | `grok-4.5`, `grok-4.6`, `grok-4.7` |
| **Gemini-旗舰版** | `0.70x` | 3 | 多节点自动调度高可用线路，专注 Gemini 4 全系长上下文与多模态调用 | `gemini-4-carbon`, `gemini-4-hydrogen`, `gemini-4-neon` |

---

## 快速选线决策树

- **个人日常学习 / 编程入门**：`GPT-标准版` (`0.10x`) + `国产-全能版` (`0.22x`)
- **重度 Claude Code / Cline 编程**：日常 `Claude-轻享版` (`0.15x`)，复杂重构切 `Claude-专业版` (`0.50x`)
- **线上生产应用 / SLA 优先**：`GPT-专线版` (`0.35x`) / `GPT-旗舰版` (`0.55x`) / `国产-直连版` (`0.55x`) / `Claude-尊享版` (`1.00x`)
