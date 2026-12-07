#!/usr/bin/env bash
set -eu
# With PRISMGRID_API_KEY set, default to listing models. Other modes use tokens.
base=https://prismgridapi.com
case "${1:-models}" in
  models) curl -fsS "$base/v1/models" -H "Authorization: Bearer ${PRISMGRID_API_KEY:?Set PRISMGRID_API_KEY}" ;;
  openai) curl -fsS "$base/v1/chat/completions" -H "Authorization: Bearer ${PRISMGRID_API_KEY:?Set PRISMGRID_API_KEY}" -H 'Content-Type: application/json' -d '{"model":"gpt-6.2-sol","messages":[{"role":"user","content":"Hello!"}]}' ;;
  anthropic) curl -fsS "$base/v1/messages" -H "x-api-key: ${PRISMGRID_API_KEY:?Set PRISMGRID_API_KEY}" -H 'anthropic-version: 2023-06-01' -H 'Content-Type: application/json' -d '{"model":"claude-sonnet-5","max_tokens":64,"messages":[{"role":"user","content":"Hello!"}]}' ;;
  gemini) curl -fsS "$base/v1beta/models/gemini-4-neon:generateContent" -H "x-goog-api-key: ${PRISMGRID_API_KEY:?Set PRISMGRID_API_KEY}" -H 'Content-Type: application/json' -d '{"contents":[{"parts":[{"text":"Hello!"}]}]}' ;;
  *) echo 'Usage: examples.sh [models|openai|anthropic|gemini]' >&2; exit 2 ;;
esac
printf '\n'
