"""
PrismGrid Python OpenAI SDK 示例（支持普通与流式输出）

依赖安装:
  pip install openai

运行方式:
  export PRISMGRID_API_KEY="sk-你的GPT或国产分档令牌"
  python3 examples/python/openai_chat.py
"""

from __future__ import annotations

import os
import sys
from openai import OpenAI


def main() -> None:
    api_key = os.environ.get("PRISMGRID_API_KEY")
    if not api_key:
        print("请先设置环境变量 PRISMGRID_API_KEY", file=sys.stderr)
        raise SystemExit(1)

    base_url = os.environ.get("PRISMGRID_BASE_URL", "https://prismgridapi.com/v1")
    model = os.environ.get("PRISMGRID_MODEL", "gpt-6.2-sol")

    client = OpenAI(api_key=api_key, base_url=base_url)

    print(f"=== 流式对话测试 ({model}) ===")
    stream = client.chat.completions.create(
        model=model,
        messages=[
            {"role": "system", "content": "你是一名简洁高效的资深软件工程师。"},
            {"role": "user", "content": "用 Python 写一个支持重试与指数退避的 HTTP GET 封装。"},
        ],
        stream=True,
    )
    for chunk in stream:
        if chunk.choices and chunk.choices[0].delta.content:
            print(chunk.choices[0].delta.content, end="", flush=True)
    print()


if __name__ == "__main__":
    main()
