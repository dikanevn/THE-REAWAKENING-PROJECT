#!/usr/bin/env bash
set -u

DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR" || exit 1

PORT="${PORT:-5175}"
INTERVAL="${INTERVAL:-3}"

read_token() {
  if [ -f "$DIR/.env" ]; then
    local raw
    raw="$(grep -vE '^\s*(#|$)' "$DIR/.env" | head -n 1 | tr -d '\r\n')"
    case "$raw" in
      GITHUB_TOKEN=*) printf '%s' "${raw#GITHUB_TOKEN=}" ;;
      *=*)            printf '' ;;
      *)              printf '%s' "$raw" ;;
    esac
  fi
}

sync_loop() {
  while true; do
    if [ -z "$(git status --porcelain 2>/dev/null)" ]; then
      TOKEN="$(read_token)"
      if [ -n "$TOKEN" ]; then
        GIT_TERMINAL_PROMPT=0 git -c "url.https://x-access-token:${TOKEN}@github.com/.insteadOf=https://github.com/" pull --ff-only --quiet origin main 2>/dev/null || true
      else
        GIT_TERMINAL_PROMPT=0 git pull --ff-only --quiet origin main 2>/dev/null || true
      fi
    fi
    sleep "$INTERVAL"
  done
}

sync_loop &
SYNC_PID=$!

python3 -m http.server "$PORT" --bind 0.0.0.0 &
SERVER_PID=$!

cleanup() {
  kill "$SYNC_PID" "$SERVER_PID" 2>/dev/null || true
  exit 0
}
trap cleanup INT TERM EXIT

wait "$SERVER_PID"
