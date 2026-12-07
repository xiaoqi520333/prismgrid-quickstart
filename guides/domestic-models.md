# 国产大模型全家桶统一接入指南（DeepSeek / Kimi / GLM / Qwen / MiniMax）

通过 PrismGrid 的国产大模型分档，**只需一个 `sk-` 令牌和标准 OpenAI 协议**，即可免去逐家注册充值与多 SDK 适配成本，直接调用 **DeepSeek V4、Kimi K3、智谱 GLM 5.4、通义 Qwen4、MiniMax M4、腾讯混元、小米 MiMo、阶跃星辰** 等 20+ 款国产主流大模型，全站 1 折起，余额永久有效。

> 在线文档版：[https://prismgridapi.com/docs/domestic-models](https://prismgridapi.com/docs/domestic-models)

---

## 5 档国产线路对比与选线建议

| 分档名称 | 倍率（相对官方原价） | 模型数 | 计费与线路特点 | 推荐人群 |
| :--- | :--- | :--- | :--- | :--- |
| **国产-尝鲜版** | `0.10x`（1 折） | 4 款 | 精选 4 款热门主力模型，高缓存直连，DeepSeek 全时段按低谷费率计费 | 预算极度敏感的轻量问答与测试 |
| **国产-标准版** | `0.14x`（1.4 折） | 6 款 | 高缓存日常稳定线路，覆盖 DeepSeek / GLM / Kimi 6 款主力型号，DeepSeek 按官方峰谷计费 | 个人日常开发与对话主力 |
| **国产-增强版** | `0.18x`（1.8 折） | 6 款 | 多路冗余高稳定线路，高峰期更抗波动，DeepSeek 按官方峰谷计费 | 白天高峰期高频调用、稳定性优先 |
| **国产-全能版** | `0.22x`（2.2 折） | **20 款** | **一站式 20 款国产旗舰全覆盖**（含 DeepSeek / Kimi / 智谱 / 通义 / 混元 / MiniMax / 小米 / 阶跃），高稳高缓 | **最推荐**：一个 Key 跑遍几乎所有国产旗舰模型 |
| **国产-直连版** | `0.55x`（5.5 折） | 12 款 | DeepSeek / 智谱 GLM / Kimi 原厂商业接口直连，含搜索/抓取/OCR/高速等工具模型，支持官方峰谷计费 | 生产环境直连与原厂工具型模型 |

---

## 「国产-全能版」20 款可用模型速查

| 厂商 / 家族 | 可用模型 ID | 典型擅长场景 |
| :--- | :--- | :--- |
| **DeepSeek** | `deepseek-v4.1-flash`、`deepseek-v4-pro-0813` | 高性价比推理、代码分析、数学逻辑 |
| **月之暗面 Kimi** | `kimi-k3`、`kimi-k3.1-pro`、`kimi-k2.7-code`、`kimi-k2.6`、`kimi-k2.8-preview` | 长文档理解、代码生成（`kimi-k2.7-code`） |
| **智谱 GLM** | `glm-5.4`、`glm-5.3`、`glm-5.3-flash`、`glm-5.2`、`glm-5.1` | 中文任务、工具调用、Agent 规划 |
| **阿里通义 Qwen** | `qwen4-max` | 综合中文理解、代码与结构化输出 |
| **MiniMax** | `minimax-m4`、`minimax-m3.1-flash`、`minimax-m3` | 高速对话、Agent 编排与内容生成 |
| **腾讯混元** | `hy4std`、`hy4flash` | 中文创作、客服与轻量分类摘要 |
| **小米 MiMo** | `mimo-v2.6-pro` | 轻量高效推理 |
| **阶跃星辰 Step** | `step-5-preview` | 复杂逻辑与中文创意写作 |

> 其他国产分档所含模型清单请参考 [guides/pricing-tiers.md](./pricing-tiers.md) 或实时价格页 [https://prismgridapi.com/pricing](https://prismgridapi.com/pricing)。

---

## Python 统一调用示例

安装官方 `openai` SDK 后，切换模型只需修改 `model` 字段：

```bash
pip install openai
```

```python
import os
from openai import OpenAI

client = OpenAI(
    api_key=os.environ["PRISMGRID_API_KEY"],  # 国产-全能版 sk-... 令牌
    base_url="https://prismgridapi.com/v1",
)

for model in ["deepseek-v4.1-flash", "kimi-k3", "glm-5.4", "qwen4-max"]:
    resp = client.chat.completions.create(
        model=model,
        messages=[{"role": "user", "content": "用一句话介绍你最擅长的能力。"}],
        max_tokens=120,
    )
    print(f"[{model}] {resp.choices[0].message.content}")
```

完整可运行脚本见 [`examples/python/domestic_models.py`](../examples/python/domestic_models.py)。

---

## 快速选型建议

- **只用一两个核心模型、追求最低价**：选 `国产-尝鲜版`（`0.10x`）或 `国产-标准版`（`0.14x`）。
- **做多模型对比、Agent 路由、评测或想一个 Key 覆盖所有国产旗舰**：直接选 **`国产-全能版`（`0.22x`）**。
- **线上生产业务需要原厂商业直连或高速/工具型子模型（如 `kimi-k3.1-pro-highspeed`、`glm-5.3-flashx`）**：选 **`国产-直连版`（`0.55x`）**。
