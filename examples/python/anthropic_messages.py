"""
PrismGrid Python Anthropic 原生 SDK 示例（支持 Claude 分档与 Prompt Caching 透传）

依赖安装:
  pip install anthropic

运行方式:
  export PRISMGRID_CLAUDE_API_KEY="sk-你的Claude分档令牌"
  python3 examples/python/anthropic_messages.py
"""

from __future__ import annotations

import os
import sys
import anthropic


def main() -> None:
    api_key = (
        os.environ.get("PRISMGRID_CLAUDE_API_KEY")
        or os.environ.get("PRISMGRID_API_KEY")
    )
    if not api_key:
        print("请先设置环境变量 PRISMGRID_CLAUDE_API_KEY（需使用 Claude 分档令牌）", file=sys.stderr)
        raise SystemExit(1)

    # 注意：Anthropic SDK 的 base_url 不带 /v1
    base_url = os.environ.get("PRISMGRID_ANTHROPIC_BASE_URL", "https://prismgridapi.com")
    model = os.environ.get("PRISMGRID_CLAUDE_MODEL", "claude-sonnet-5")

    client = anthropic.Anthropic(api_key=api_key, base_url=base_url)

    message = client.messages.create(
        model=model,
        max_tokens=512,
        messages=[
            {
                "role": "user",
                "content": "简述在生产环境中实现 API 网关限流的 3 种常见算法及其取舍。",
            }
        ],
    )

    for block in message.content:
        if getattr(block, "type", None) == "text":
            print(block.text)

    if message.usage:
        print(
            f"\n--- Usage: input={message.usage.input_tokens}, "
            f"output={message.usage.output_tokens} ---"
        )


if __name__ == "__main__":
    main()
