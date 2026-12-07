"""
PrismGrid 国产大模型全家桶统一切换调用示例（推荐绑定「国产-全能版」令牌）

依赖安装:
  pip install openai

运行方式:
  export PRISMGRID_DOMESTIC_API_KEY="sk-你的国产全能版令牌"
  python3 examples/python/domestic_models.py
"""

from __future__ import annotations

import os
import sys
from openai import OpenAI

MODELS = [
    "deepseek-v4.1-flash",
    "kimi-k3",
    "glm-5.4",
    "qwen4-max",
    "minimax-m4",
]


def main() -> None:
    api_key = os.environ.get("PRISMGRID_DOMESTIC_API_KEY") or os.environ.get("PRISMGRID_API_KEY")
    if not api_key:
        print("请先设置环境变量 PRISMGRID_DOMESTIC_API_KEY（推荐使用「国产-全能版」令牌）", file=sys.stderr)
        raise SystemExit(1)

    client = OpenAI(
        api_key=api_key,
        base_url=os.environ.get("PRISMGRID_BASE_URL", "https://prismgridapi.com/v1"),
    )

    prompt = "用不超过 60 字总结你在代码开发中最擅长的场景。"
    for model in MODELS:
        print(f"\n=== {model} ===")
        try:
            resp = client.chat.completions.create(
                model=model,
                messages=[{"role": "user", "content": prompt}],
                max_tokens=150,
            )
            print(resp.choices[0].message.content)
        except Exception as exc:
            print(f"调用失败: {exc}")


if __name__ == "__main__":
    main()
