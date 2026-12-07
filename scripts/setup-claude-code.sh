#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${PRISMGRID_BASE_URL:-https://prismgridapi.com}"
API_KEY="${PRISMGRID_API_KEY:-}"
MODEL=""
SETTINGS_FILE="${HOME}/.claude/settings.json"
DRY_RUN=0

usage() {
  cat <<'EOF'
PrismGrid Claude Code 一键配置脚本 (macOS / Linux)

用法:
  PRISMGRID_API_KEY="sk-你的Claude分档令牌" ./scripts/setup-claude-code.sh [选项]
  ./scripts/setup-claude-code.sh --api-key "sk-你的Claude分档令牌" [选项]

选项:
  --api-key <key>      可选（未传时读取环境变量 PRISMGRID_API_KEY，推荐使用环境变量避免命令历史记录密钥）
  --base-url <url>     可选。PrismGrid 服务地址（默认: PRISMGRID_BASE_URL 或 https://prismgridapi.com）
  --model <model_id>   可选。设置默认模型（如 claude-sonnet-5）；未指定时保留已有 ANTHROPIC_MODEL
  --settings <path>    可选。settings.json 路径（默认: ~/.claude/settings.json）
  --dry-run            仅预览将要写入的配置（所有敏感值均脱敏显示），不修改本地文件
  -h, --help           显示此帮助信息

安全与兼容性说明:
  - 永不向终端输出明文密钥（包括 --dry-run 预览与后续提示命令）
  - 自动保留现有 settings.json 中的其他有效字段与 env 变量
  - 若现有 settings.json 存在语法错误或结构异常（非 JSON 对象 / env 非对象），立即中止且不覆盖原文件

示例:
  export PRISMGRID_API_KEY="sk-xxxxxx"
  ./scripts/setup-claude-code.sh --dry-run
  ./scripts/setup-claude-code.sh --model "claude-sonnet-5"
EOF
}

trim_ws() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

require_value() {
  if [[ $# -lt 2 ]]; then
    echo "错误：参数 $1 缺少取值。" >&2
    usage >&2
    exit 1
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --api-key)
      require_value "$@"
      API_KEY="$2"
      shift 2
      ;;
    --api-key=*)
      API_KEY="${1#*=}"
      shift
      ;;
    --base-url)
      require_value "$@"
      BASE_URL="$2"
      shift 2
      ;;
    --base-url=*)
      BASE_URL="${1#*=}"
      shift
      ;;
    --model)
      require_value "$@"
      MODEL="$2"
      shift 2
      ;;
    --model=*)
      MODEL="${1#*=}"
      shift
      ;;
    --settings)
      require_value "$@"
      SETTINGS_FILE="$2"
      shift 2
      ;;
    --settings=*)
      SETTINGS_FILE="${1#*=}"
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "未知参数: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

API_KEY="$(trim_ws "${API_KEY}")"
BASE_URL="$(trim_ws "${BASE_URL}")"
MODEL="$(trim_ws "${MODEL}")"

if [[ -z "${API_KEY}" ]]; then
  echo "错误：请通过环境变量 PRISMGRID_API_KEY 或 --api-key 提供 PrismGrid Claude 分档令牌。" >&2
  echo "提示：登录 https://prismgridapi.com -> 令牌管理 -> 新建 Claude-轻享版 / 专业版 / 尊享版 令牌。" >&2
  exit 1
fi

# 去除末尾斜杠与多余的 /v1，避免 Claude Code 拼出 /v1/v1/messages
while [[ "${BASE_URL}" == */ ]]; do
  BASE_URL="${BASE_URL%/}"
done
if [[ "${BASE_URL}" == */v1 ]]; then
  BASE_URL="${BASE_URL%/v1}"
fi
while [[ "${BASE_URL}" == */ ]]; do
  BASE_URL="${BASE_URL%/}"
done

if [[ ! "${BASE_URL}" =~ ^https?://[^[:space:]/]+ ]]; then
  echo "错误：--base-url 无效（需以 http:// 或 https:// 开头）: ${BASE_URL}" >&2
  exit 1
fi

if [[ "${API_KEY}" != sk-* ]]; then
  echo "警告：令牌未以 sk- 开头，请确认是否复制完整。" >&2
fi

if [[ -d "${SETTINGS_FILE}" ]]; then
  echo "错误：目标配置路径是目录而非文件: ${SETTINGS_FILE}" >&2
  exit 1
fi

detect_python() {
  if command -v python3 >/dev/null 2>&1; then
    printf '%s' "python3"
    return 0
  fi
  if command -v python >/dev/null 2>&1; then
    if python -c 'import sys; raise SystemExit(0 if sys.version_info[0] >= 3 else 1)' >/dev/null 2>&1; then
      printf '%s' "python"
      return 0
    fi
  fi
  return 1
}

render_with_python() {
  local py_bin="$1"
  local redact_mode="$2"
  PG_SETTINGS_FILE="${SETTINGS_FILE}" \
  PG_BASE_URL="${BASE_URL}" \
  PG_API_KEY="${API_KEY}" \
  PG_MODEL="${MODEL}" \
  PG_REDACT="${redact_mode}" \
  "${py_bin}" - <<'PY'
import copy
import json
import os
import re
import sys

path = os.environ["PG_SETTINGS_FILE"]
base_url = os.environ["PG_BASE_URL"]
api_key = os.environ["PG_API_KEY"]
model = os.environ["PG_MODEL"]
redact = os.environ.get("PG_REDACT") == "1"

SECRET_KEY_RE = re.compile(r"(token|key|secret|password|passwd|credential|auth)", re.IGNORECASE)

data = {}
if os.path.exists(path):
    if os.path.isdir(path):
        print(f"错误：目标路径是目录而非文件: {path}", file=sys.stderr)
        sys.exit(1)
    try:
        with open(path, "r", encoding="utf-8-sig") as f:
            raw = f.read()
    except OSError as exc:
        print(f"错误：无法读取现有配置文件 ({path}): {exc.strerror or exc}", file=sys.stderr)
        sys.exit(1)

    if not raw.strip():
        print(f"错误：现有配置文件为空，不是有效的 JSON 对象，已中止写入: {path}", file=sys.stderr)
        sys.exit(1)

    try:
        loaded = json.loads(raw)
    except json.JSONDecodeError as exc:
        print(
            f"错误：现有配置文件不是合法 JSON（第 {exc.lineno} 行第 {exc.colno} 列: {exc.msg}），"
            f"已中止写入以避免覆盖原配置: {path}",
            file=sys.stderr,
        )
        sys.exit(1)

    if not isinstance(loaded, dict):
        print(f"错误：现有配置文件根节点必须是 JSON 对象 ({{...}})，已中止写入: {path}", file=sys.stderr)
        sys.exit(1)

    data = loaded

if "env" in data:
    if not isinstance(data["env"], dict):
        print(f"错误：现有配置文件中的 env 字段必须是 JSON 对象，已中止写入: {path}", file=sys.stderr)
        sys.exit(1)
    env = dict(data["env"])
else:
    env = {}

env["ANTHROPIC_BASE_URL"] = base_url
env["ANTHROPIC_AUTH_TOKEN"] = api_key
env["CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC"] = "1"
if model:
    env["ANTHROPIC_MODEL"] = model

data["env"] = env


def redact_value(val, key_name=None, in_env=False):
    if isinstance(val, dict):
        return {
            k: redact_value(v, key_name=k, in_env=(in_env or k == "env"))
            for k, v in val.items()
        }
    if isinstance(val, list):
        return [redact_value(item, key_name=key_name, in_env=in_env) for item in val]
    if isinstance(val, str):
        if in_env and key_name == "ANTHROPIC_AUTH_TOKEN":
            return "<REDACTED>"
        if in_env and key_name and SECRET_KEY_RE.search(key_name):
            return "<REDACTED>"
        if api_key and (val == api_key or (len(api_key) >= 4 and api_key in val)):
            return "<REDACTED>"
    return val


output = redact_value(copy.deepcopy(data)) if redact else data
print(json.dumps(output, ensure_ascii=False, indent=2))
PY
}

render_with_jq() {
  local redact_mode="$1"
  local input_file="/dev/null"
  if [[ -e "${SETTINGS_FILE}" ]]; then
    if [[ ! -s "${SETTINGS_FILE}" ]]; then
      echo "错误：现有配置文件为空，不是有效的 JSON 对象，已中止写入: ${SETTINGS_FILE}" >&2
      return 1
    fi
    input_file="${SETTINGS_FILE}"
  fi

  local jq_filter='
    def is_secret_key: test("(token|key|secret|password|passwd|credential|auth)"; "i");
    def redact_tree($secret; $in_env):
      if type == "object" then
        with_entries(
          .key as $k
          | if ($in_env and ($k == "ANTHROPIC_AUTH_TOKEN" or ($k | is_secret_key)) and (.value | type == "string")) then
              .value = "<REDACTED>"
            else
              .value = (.value | redact_tree($secret; ($in_env or $k == "env")))
            end
        )
      elif type == "array" then
        map(redact_tree($secret; $in_env))
      elif type == "string" then
        if ($secret != "" and (. == $secret or (($secret | length) >= 4 and contains($secret)))) then
          "<REDACTED>"
        else
          .
        end
      else
        .
      end;

    (if env.PG_HAS_FILE == "1" then . else {} end)
    | if type != "object" then error("ROOT_NOT_OBJECT") else . end
    | if (has("env") and (.env | type != "object")) then error("ENV_NOT_OBJECT") else . end
    | .env = (
        (.env // {})
        + {
            ANTHROPIC_BASE_URL: env.PG_BASE_URL,
            ANTHROPIC_AUTH_TOKEN: env.PG_API_KEY,
            CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC: "1"
          }
        + (if env.PG_MODEL != "" then {ANTHROPIC_MODEL: env.PG_MODEL} else {} end)
      )
    | if env.PG_REDACT == "1" then redact_tree(env.PG_API_KEY; false) else . end
  '

  local has_file="0"
  if [[ -e "${SETTINGS_FILE}" ]]; then
    has_file="1"
  fi

  local err_file
  err_file="$(mktemp)"
  local rendered=""
  local rc=0
  if [[ "${has_file}" == "1" ]]; then
    rendered="$(
      PG_HAS_FILE="1" \
      PG_BASE_URL="${BASE_URL}" \
      PG_API_KEY="${API_KEY}" \
      PG_MODEL="${MODEL}" \
      PG_REDACT="${redact_mode}" \
      jq -e "${jq_filter}" "${input_file}" 2>"${err_file}"
    )" || rc=$?
  else
    rendered="$(
      PG_HAS_FILE="0" \
      PG_BASE_URL="${BASE_URL}" \
      PG_API_KEY="${API_KEY}" \
      PG_MODEL="${MODEL}" \
      PG_REDACT="${redact_mode}" \
      jq -n -e "${jq_filter}" 2>"${err_file}"
    )" || rc=$?
  fi

  if [[ "${rc}" -ne 0 ]]; then
    local err_msg
    err_msg="$(cat "${err_file}")"
    rm -f "${err_file}"
    if [[ "${err_msg}" == *"ROOT_NOT_OBJECT"* ]]; then
      echo "错误：现有配置文件根节点必须是 JSON 对象 ({...})，已中止写入: ${SETTINGS_FILE}" >&2
    elif [[ "${err_msg}" == *"ENV_NOT_OBJECT"* ]]; then
      echo "错误：现有配置文件中的 env 字段必须是 JSON 对象，已中止写入: ${SETTINGS_FILE}" >&2
    else
      echo "错误：现有配置文件不是合法 JSON，已中止写入以避免覆盖原配置: ${SETTINGS_FILE}" >&2
    fi
    return 1
  fi

  rm -f "${err_file}"
  printf '%s\n' "${rendered}"
}

render_json() {
  local redact_mode="$1"
  local py_bin=""
  if py_bin="$(detect_python)"; then
    render_with_python "${py_bin}" "${redact_mode}"
  elif command -v jq >/dev/null 2>&1; then
    render_with_jq "${redact_mode}"
  else
    echo "错误：需要 python3 或 jq 以安全校验并合并 JSON 配置文件，已中止。" >&2
    return 1
  fi
}

if [[ "${DRY_RUN}" -eq 1 ]]; then
  PREVIEW_JSON="$(render_json 1)"
  echo "[Dry Run] 目标文件: ${SETTINGS_FILE}"
  echo "[Dry Run] 注意：敏感字段已脱敏显示为 <REDACTED>，未修改本地文件。"
  printf '%s\n' "${PREVIEW_JSON}"
  exit 0
fi

NEW_JSON="$(render_json 0)"

SETTINGS_DIR="$(dirname "${SETTINGS_FILE}")"
mkdir -p "${SETTINGS_DIR}"

if [[ -f "${SETTINGS_FILE}" ]]; then
  BACKUP_FILE="${SETTINGS_FILE}.bak.$(date +%Y%m%d%H%M%S)"
  (
    umask 077
    cp "${SETTINGS_FILE}" "${BACKUP_FILE}"
  )
  chmod 600 "${BACKUP_FILE}" 2>/dev/null || true
  echo "已备份原有配置至: ${BACKUP_FILE}"
fi

TMP_FILE=""
cleanup_tmp() {
  if [[ -n "${TMP_FILE}" && -e "${TMP_FILE}" ]]; then
    rm -f "${TMP_FILE}"
  fi
}
trap cleanup_tmp EXIT

TMP_FILE="$(umask 077 && mktemp "${SETTINGS_DIR}/.settings.json.tmp.XXXXXX")"
printf '%s\n' "${NEW_JSON}" > "${TMP_FILE}"
chmod 600 "${TMP_FILE}" 2>/dev/null || true
mv -f "${TMP_FILE}" "${SETTINGS_FILE}"
TMP_FILE=""

echo ""
echo "Claude Code 已成功配置为 PrismGrid 后端！"
echo "  配置文件: ${SETTINGS_FILE}"
echo "  服务地址: ${BASE_URL}"
if [[ -n "${MODEL}" ]]; then
  echo "  默认模型: ${MODEL}"
fi
echo ""
echo "下一步："
echo "  1. 验证连通性并列出当前令牌全部可用模型（不产生对话计费）："
echo "     PRISMGRID_API_KEY=\"<你的令牌>\" python3 scripts/test-connection.py"
echo "  2. 如需实测对话响应（显式指定 --model，将产生少量 Token 费用）："
echo "     PRISMGRID_API_KEY=\"<你的令牌>\" python3 scripts/test-connection.py --protocol anthropic --model \"${MODEL:-claude-sonnet-5}\""
echo "  3. 直接运行 claude 启动会话。"
