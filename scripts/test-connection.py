#!/usr/bin/env python3
"""
PrismGrid 零依赖连通性、可用模型与响应延迟诊断工具。

仅使用 Python 3 标准库，无需 pip install 任何依赖。

默认行为（不传 --model）仅调用 GET /v1/models 列出当前令牌全部可用模型，不发起付费对话请求。
仅在显式传入 --model 时才发起一次最小对话测试（openai: /v1/chat/completions，anthropic: /v1/messages）。

用法示例:
  PRISMGRID_API_KEY="sk-你的令牌" python3 scripts/test-connection.py
  PRISMGRID_API_KEY="sk-你的令牌" python3 scripts/test-connection.py --model "deepseek-v4.1-flash"
  PRISMGRID_API_KEY="sk-你的Claude令牌" python3 scripts/test-connection.py --protocol anthropic --model "claude-sonnet-5"
"""

from __future__ import annotations

import argparse
from dataclasses import dataclass
import json
import math
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from typing import Any


DEFAULT_BASE_URL = "https://prismgridapi.com"


class CrossOriginRedirectError(urllib.error.URLError):
    """Raised when an HTTP redirect targets a different origin (scheme/host/port)."""

    def __init__(
        self,
        status: int,
        source_url: str,
        target_url: str,
        source_origin: str,
        target_origin: str,
    ) -> None:
        self.status = status
        self.source_url = source_url
        self.target_url = target_url
        self.source_origin = source_origin
        self.target_origin = target_origin
        super().__init__(
            f"拒绝跨源重定向 (HTTP {status}: {source_origin} -> {target_origin})，已阻止凭据泄露。"
        )


@dataclass
class RequestResult:
    status: int | None
    body: dict[str, Any] | str | None
    elapsed_ms: float
    ttfb_ms: float | None = None
    error: str | None = None


def url_origin(url: str) -> tuple[str, str, int]:
    parsed = urllib.parse.urlsplit(url)
    scheme = parsed.scheme.lower()
    host = (parsed.hostname or "").lower()
    if parsed.port is not None:
        port = parsed.port
    elif scheme == "https":
        port = 443
    elif scheme == "http":
        port = 80
    else:
        port = -1
    return scheme, host, port


def format_origin(origin: tuple[str, str, int]) -> str:
    scheme, host, port = origin
    if not scheme or not host:
        return "<invalid-origin>"
    if (scheme == "https" and port == 443) or (scheme == "http" and port == 80) or port < 0:
        return f"{scheme}://{host}"
    return f"{scheme}://{host}:{port}"


def is_same_origin(url_a: str, url_b: str) -> bool:
    orig_a = url_origin(url_a)
    orig_b = url_origin(url_b)
    if orig_a[0] not in ("http", "https") or orig_b[0] not in ("http", "https"):
        return False
    if not orig_a[1] or not orig_b[1]:
        return False
    return orig_a == orig_b


class _SafeRedirectHandler(urllib.request.HTTPRedirectHandler):
    """Allow only same-origin HTTP(S) redirects; block cross-origin redirects to prevent credential leakage."""

    http_error_308 = urllib.request.HTTPRedirectHandler.http_error_302

    def redirect_request(
        self,
        req: urllib.request.Request,
        fp: Any,
        code: int,
        msg: str,
        headers: Any,
        newurl: str,
    ) -> urllib.request.Request | None:
        resolved_url = urllib.parse.urljoin(req.full_url, newurl)
        if not is_same_origin(req.full_url, resolved_url):
            raise CrossOriginRedirectError(
                status=code,
                source_url=req.full_url,
                target_url=resolved_url,
                source_origin=format_origin(url_origin(req.full_url)),
                target_origin=format_origin(url_origin(resolved_url)),
            )

        if code in (307, 308):
            new_headers = {
                k: v
                for k, v in req.headers.items()
                if k.lower() not in ("host",)
            }
            for k, v in req.unredirected_hdrs.items():
                if k.lower() not in ("host",):
                    new_headers.setdefault(k, v)
            return urllib.request.Request(
                resolved_url,
                data=req.data,
                headers=new_headers,
                origin_req_host=req.origin_req_host,
                unverifiable=True,
                method=req.get_method(),
            )

        return super().redirect_request(req, fp, code, msg, headers, resolved_url)


def normalize_base_url(url: str) -> str:
    cleaned = url.strip().rstrip("/")
    if cleaned.endswith("/v1"):
        cleaned = cleaned[:-3].rstrip("/")
    parsed = urllib.parse.urlsplit(cleaned)
    if parsed.scheme.lower() not in ("http", "https") or not parsed.hostname:
        raise ValueError(f"无效的 Base URL（需以 http:// 或 https:// 开头且包含主机名）: {url}")
    if parsed.query or parsed.fragment:
        raise ValueError(f"Base URL 不应包含查询参数或锚点: {url}")
    return cleaned


def request_json(
    method: str,
    url: str,
    headers: dict[str, str],
    payload: dict[str, Any] | None = None,
    timeout: float = 30.0,
) -> RequestResult:
    data = None
    req_headers = dict(headers)
    if payload is not None:
        data = json.dumps(payload).encode("utf-8")
        req_headers.setdefault("Content-Type", "application/json")
    req_headers.setdefault("User-Agent", "prismgrid-quickstart/1.1")

    req = urllib.request.Request(url, data=data, headers=req_headers, method=method)
    opener = urllib.request.build_opener(_SafeRedirectHandler)

    start = time.perf_counter()
    try:
        with opener.open(req, timeout=timeout) as resp:
            ttfb_ms = (time.perf_counter() - start) * 1000.0
            raw_body = resp.read()
            elapsed_ms = (time.perf_counter() - start) * 1000.0
            body_text = raw_body.decode("utf-8", errors="replace")
            try:
                parsed: dict[str, Any] | str = json.loads(body_text)
            except json.JSONDecodeError:
                parsed = body_text
            return RequestResult(
                status=resp.status,
                body=parsed,
                elapsed_ms=elapsed_ms,
                ttfb_ms=ttfb_ms,
            )
    except CrossOriginRedirectError as exc:
        elapsed_ms = (time.perf_counter() - start) * 1000.0
        return RequestResult(
            status=exc.status,
            body=None,
            elapsed_ms=elapsed_ms,
            error=str(exc.reason),
        )
    except urllib.error.HTTPError as exc:
        ttfb_ms = (time.perf_counter() - start) * 1000.0
        try:
            raw_body = exc.read()
        finally:
            exc.close()
        elapsed_ms = (time.perf_counter() - start) * 1000.0
        body_text = raw_body.decode("utf-8", errors="replace")
        try:
            parsed = json.loads(body_text)
        except json.JSONDecodeError:
            parsed = body_text
        return RequestResult(
            status=exc.code,
            body=parsed,
            elapsed_ms=elapsed_ms,
            ttfb_ms=ttfb_ms,
        )
    except (urllib.error.URLError, TimeoutError, OSError) as exc:
        elapsed_ms = (time.perf_counter() - start) * 1000.0
        reason = getattr(exc, "reason", exc)
        return RequestResult(
            status=None,
            body=None,
            elapsed_ms=elapsed_ms,
            error=f"网络请求失败: {reason}",
        )


def diagnose_error(status: int, body: Any) -> str:
    msg = ""
    if isinstance(body, dict):
        err = body.get("error")
        if isinstance(err, dict):
            msg = str(err.get("message") or "")
        elif err:
            msg = str(err)
        elif body.get("message"):
            msg = str(body["message"])
    elif isinstance(body, str):
        msg = body[:300]

    hints = []
    if status == 401:
        hints.append("鉴权失败：请检查 API Key 是否完整、是否已启用或过期。")
    elif status == 403:
        hints.append("权限不足或额度耗尽：请检查控制台余额与令牌可用额度。")
    elif status == 404:
        hints.append("路径不存在：请确认 Base URL 未重复拼接 /v1（正确值应为 https://prismgridapi.com）。")
    elif status == 429:
        hints.append("触发限流或上游繁忙：稍后重试或切换高并发分档。")
    elif status in (400, 500, 503):
        if "无可用渠道" in msg or "no available channel" in msg.lower() or "not found" in msg.lower():
            hints.append("该模型不在当前令牌所属分档内：请先运行不带 --model 的命令查看当前令牌可用模型列表。")
    detail = f"HTTP {status}"
    if msg:
        detail += f" — {msg}"
    if hints:
        detail += "\n  排查建议: " + " ".join(hints)
    return detail


def format_latency(result: RequestResult) -> str:
    if result.ttfb_ms is not None:
        return f"总耗时: {result.elapsed_ms:.1f} ms (TTFB: {result.ttfb_ms:.1f} ms)"
    return f"总耗时: {result.elapsed_ms:.1f} ms"


def list_models(base_url: str, api_key: str, timeout: float) -> tuple[bool, list[str]]:
    url = f"{base_url}/v1/models"
    result = request_json(
        "GET",
        url,
        headers={"Authorization": f"Bearer {api_key}"},
        timeout=timeout,
    )
    if result.error is not None:
        print(f"[FAIL] 拉取模型列表失败 ({format_latency(result)}): {result.error}")
        return False, []
    if result.status != 200 or not isinstance(result.body, dict) or not isinstance(result.body.get("data"), list):
        if result.status == 200:
            print(f"[FAIL] 拉取模型列表失败 ({format_latency(result)}): 响应格式异常（缺少 data 数组）")
        else:
            print(
                f"[FAIL] 拉取模型列表失败 ({format_latency(result)}): "
                f"{diagnose_error(result.status or 0, result.body)}"
            )
        return False, []

    models = sorted(
        {
            str(item.get("id"))
            for item in result.body.get("data", [])
            if isinstance(item, dict) and item.get("id")
        }
    )
    print(f"[OK] 模型列表拉取成功 | {format_latency(result)} | 当前令牌可用模型共 {len(models)} 款：")
    for model_id in models:
        print(f"  - {model_id}")
    return True, models


def test_openai_chat(base_url: str, api_key: str, model: str, timeout: float) -> bool:
    url = f"{base_url}/v1/chat/completions"
    payload = {
        "model": model,
        "messages": [{"role": "user", "content": "Reply with exactly: OK"}],
        "max_tokens": 32,
        "temperature": 0,
    }
    result = request_json(
        "POST",
        url,
        headers={"Authorization": f"Bearer {api_key}"},
        payload=payload,
        timeout=timeout,
    )
    if result.error is not None:
        print(f"[FAIL] OpenAI Chat 请求失败 ({format_latency(result)}): {result.error}")
        return False
    if result.status != 200 or not isinstance(result.body, dict):
        print(
            f"[FAIL] OpenAI Chat 请求失败 ({format_latency(result)}): "
            f"{diagnose_error(result.status or 0, result.body)}"
        )
        return False

    choices = result.body.get("choices") or []
    content = ""
    if choices and isinstance(choices[0], dict):
        message = choices[0].get("message") or {}
        content = str(message.get("content") or "").strip()
    usage = result.body.get("usage") or {}
    print(f"[OK] OpenAI Chat 响应成功 | 模型: {model} | {format_latency(result)}")
    print(f"     回复内容: {content!r}")
    if usage:
        print(
            f"     Token 用量: prompt={usage.get('prompt_tokens', '-')}, "
            f"completion={usage.get('completion_tokens', '-')}, "
            f"total={usage.get('total_tokens', '-')}"
        )
    return True


def test_anthropic_messages(base_url: str, api_key: str, model: str, timeout: float) -> bool:
    url = f"{base_url}/v1/messages"
    payload = {
        "model": model,
        "max_tokens": 32,
        "messages": [{"role": "user", "content": "Reply with exactly: OK"}],
    }
    result = request_json(
        "POST",
        url,
        headers={
            "x-api-key": api_key,
            "anthropic-version": "2023-06-01",
        },
        payload=payload,
        timeout=timeout,
    )
    if result.error is not None:
        print(f"[FAIL] Anthropic Messages 请求失败 ({format_latency(result)}): {result.error}")
        return False
    if result.status != 200 or not isinstance(result.body, dict):
        print(
            f"[FAIL] Anthropic Messages 请求失败 ({format_latency(result)}): "
            f"{diagnose_error(result.status or 0, result.body)}"
        )
        return False

    blocks = result.body.get("content") or []
    texts = [
        str(b.get("text", "")).strip()
        for b in blocks
        if isinstance(b, dict) and b.get("type") == "text"
    ]
    reply = " ".join(t for t in texts if t)
    usage = result.body.get("usage") or {}
    print(f"[OK] Anthropic Messages 响应成功 | 模型: {model} | {format_latency(result)}")
    print(f"     回复内容: {reply!r}")
    if usage:
        print(
            f"     Token 用量: input={usage.get('input_tokens', '-')}, "
            f"output={usage.get('output_tokens', '-')}"
        )
    return True


def main() -> int:
    parser = argparse.ArgumentParser(
        description=(
            "PrismGrid API 连通性、分档可用模型与延迟测试工具（零第三方依赖）。"
            "默认仅列出全部可用模型（不发起付费对话）；仅在显式提供 --model 时执行对话测试。"
        )
    )
    parser.add_argument(
        "--api-key",
        default=None,
        help="PrismGrid API 令牌（未传时仅读取环境变量 PRISMGRID_API_KEY，不回退到通用 OPENAI/ANTHROPIC 密钥）",
    )
    parser.add_argument(
        "--base-url",
        default=None,
        help=f"PrismGrid 服务地址（默认: PRISMGRID_BASE_URL 或 {DEFAULT_BASE_URL}）",
    )
    parser.add_argument(
        "--protocol",
        choices=["openai", "anthropic"],
        default="openai",
        help="对话测试协议（需配合 --model 使用）：openai (/v1/chat/completions) 或 anthropic (/v1/messages)",
    )
    parser.add_argument(
        "--model",
        default=None,
        help="显式指定要进行对话测试的模型 ID（不传则仅列出全部可用模型，不发起付费对话调用）",
    )
    parser.add_argument(
        "--list-only",
        action="store_true",
        help="仅列出当前令牌全部可用模型，即使传入了 --model 也不发起对话请求",
    )
    parser.add_argument(
        "--timeout",
        type=float,
        default=30.0,
        help="单次 HTTP 请求超时秒数（默认: 30）",
    )
    args = parser.parse_args()

    if not math.isfinite(args.timeout) or args.timeout <= 0:
        print("错误：--timeout 必须是大于 0 的有限数值。", file=sys.stderr)
        return 2

    raw_api_key = args.api_key if args.api_key is not None else os.environ.get("PRISMGRID_API_KEY", "")
    api_key = raw_api_key.strip()
    if not api_key:
        print(
            "错误：请通过 --api-key 或环境变量 PRISMGRID_API_KEY 提供 PrismGrid 令牌"
            "（为避免误传第三方密钥，本工具不会回退读取 OPENAI_API_KEY / ANTHROPIC_AUTH_TOKEN）。",
            file=sys.stderr,
        )
        return 2

    raw_base_url = args.base_url if args.base_url is not None else os.environ.get("PRISMGRID_BASE_URL", DEFAULT_BASE_URL)
    try:
        base_url = normalize_base_url(raw_base_url)
    except ValueError as exc:
        print(f"错误：{exc}", file=sys.stderr)
        return 2

    if args.model is not None and not args.model.strip():
        print("错误：--model 不能为空，请显式传入有效的模型 ID。", file=sys.stderr)
        return 2

    target_model = args.model.strip() if args.model is not None else ""

    print("=== PrismGrid 连通性检测 ===")
    print(f"目标地址: {base_url}")
    if target_model and not args.list_only:
        print(f"检测模式: 模型列表 + 显式对话测试 ({args.protocol}, model={target_model})")
    else:
        print("检测模式: 仅拉取全部可用模型（默认不产生对话计费）")

    models_ok, models = list_models(base_url, api_key, args.timeout)

    if args.list_only or not target_model:
        if not models_ok:
            return 1
        if not models:
            print("[WARN] 当前令牌未返回任何可用模型，请检查控制台令牌分档配置。")
            return 1
        print(
            f"[INFO] 已列出全部 {len(models)} 款可用模型，未发起付费对话调用。"
            f"如需测试 {args.protocol} 对话，请显式传入 --model <模型ID>。"
        )
        return 0

    if args.protocol == "anthropic":
        ok = test_anthropic_messages(base_url, api_key, target_model, args.timeout)
    else:
        ok = test_openai_chat(base_url, api_key, target_model, args.timeout)

    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
