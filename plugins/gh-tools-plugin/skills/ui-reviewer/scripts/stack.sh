#!/usr/bin/env bash
# Start, stop or report the throwaway app copy that the /ui-reviewer skill looks at.
# Usage: stack.sh start | stop | status
#
# The copy never touches the user's dev servers or data:
#   - backend on UI_REVIEW_BE_PORT (default 3100), frontend on UI_REVIEW_FE_PORT (default 4300);
#   - a scratch database and copies of output/ and config/tags.json under tmp/ui-review/;
#   - no working Claude CLI, so generating an article fails instead of spending the subscription.
# `stop` only kills what a previous `start` recorded in tmp/ui-review/stack.state.
# Run it from the repository root.

set -u

be_port=${UI_REVIEW_BE_PORT:-3100}
fe_port=${UI_REVIEW_FE_PORT:-4300}
work=tmp/ui-review
state=$work/stack.state
user=reviewer
email=reviewer@example.com
password='Review#2026'

# The process id listening on a port, or nothing.
listener() {
  powershell -NoProfile -Command "(Get-NetTCPConnection -LocalPort $1 -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1).OwningProcess" 2>/dev/null | tr -d '\r'
}

kill_port() {
  local pid
  pid=$(listener "$1")
  [ -n "$pid" ] && powershell -NoProfile -Command "Stop-Process -Id $pid -Force -ErrorAction SilentlyContinue" >/dev/null 2>&1
}

winpath() { cygpath -w "$1"; }

status() {
  local bp fp
  bp=$(listener "$be_port")
  fp=$(listener "$fe_port")
  echo "backend_port=$be_port backend_pid=${bp:-free}"
  echo "frontend_port=$fe_port frontend_pid=${fp:-free}"
  if [ -f "$state" ]; then echo "state=started_by_skill"; else echo "state=none"; fi
}

start() {
  if [ -f "$state" ]; then
    echo "stack=already_started (run stop first)"
    status
    exit 1
  fi
  for p in "$be_port" "$fe_port"; do
    if [ -n "$(listener "$p")" ]; then
      echo "stack=PORT_BUSY port=$p"
      echo "hint=set UI_REVIEW_BE_PORT / UI_REVIEW_FE_PORT to free ports; do not stop the process on $p"
      exit 1
    fi
  done

  mkdir -p "$work"
  rm -rf "$work/out" "$work/cache" "$work/review.db" "$work/review.db-wal" "$work/review.db-shm"
  mkdir -p "$work/cache"
  if [ -d output ]; then cp -r output "$work/out"; else mkdir -p "$work/out"; fi
  cp config/tags.json "$work/tags.json" 2>/dev/null || echo '{"version":1,"tags":[]}' > "$work/tags.json"

  echo "building backend..."
  if ! npm run build -w backend >"$work/build.log" 2>&1; then
    echo "stack=BUILD_FAILED log=$work/build.log"
    tail -15 "$work/build.log"
    exit 1
  fi

  # Both servers run detached: their output, and stdin, must not stay tied to this script's pipes,
  # or a caller that waits for the script's output would never see it finish.
  (
    export PORT=$be_port STARTUP_CHECKS=false CLAUDE_CODE_BIN=definitely-not-installed-claude
    export DB_FILE=$(winpath "$PWD/$work/review.db") OUTPUT_DIR=$(winpath "$PWD/$work/out")
    export CACHE_DIR=$(winpath "$PWD/$work/cache") TAGS_FILE=$(winpath "$PWD/$work/tags.json")
    exec node backend/dist/main
  ) </dev/null >"$work/be.log" 2>&1 &

  echo '{ "/api": { "target": "http://127.0.0.1:'"$be_port"'", "secure": false } }' > "$work/proxy.json"
  proxy=$(winpath "$PWD/$work/proxy.json")
  (
    cd frontend || exit 1
    exec npx ng serve --port "$fe_port" --proxy-config "$proxy"
  ) </dev/null >"$work/fe.log" 2>&1 &

  echo "started=$(date +%s)" > "$state"
  echo "backend_port=$be_port" >> "$state"
  echo "frontend_port=$fe_port" >> "$state"

  local i code
  for i in $(seq 1 30); do
    code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$be_port/api/tags" 2>/dev/null)
    [ "$code" = 200 ] && break
    sleep 1
  done
  if [ "$code" != 200 ]; then
    echo "stack=BACKEND_NOT_READY log=$work/be.log"
    tail -10 "$work/be.log"
    stop
    exit 1
  fi

  for i in $(seq 1 120); do
    code=$(curl -s -o /dev/null -w '%{http_code}' "http://localhost:$fe_port/" 2>/dev/null)
    [ "$code" = 200 ] && break
    sleep 1
  done
  if [ "$code" != 200 ]; then
    echo "stack=FRONTEND_NOT_READY log=$work/fe.log"
    tail -10 "$work/fe.log"
    stop
    exit 1
  fi

  code=$(curl -s -o /dev/null -w '%{http_code}' -X POST "http://127.0.0.1:$be_port/api/auth/register" \
    -H 'content-type: application/json' \
    -d "{\"userName\":\"$user\",\"email\":\"$email\",\"password\":\"$password\"}")
  echo "register=$code"

  echo "stack=ready"
  echo "url=http://localhost:$fe_port"
  echo "user=$user"
  echo "password=$password"
  echo "articles_copied=$(ls "$work/out" 2>/dev/null | wc -l | tr -d ' ') files in $work/out"
}

stop() {
  if [ ! -f "$state" ]; then
    echo "stack=not_started_by_skill (nothing to stop)"
    status
    return 0
  fi
  kill_port "$fe_port"
  kill_port "$be_port"
  sleep 2
  rm -f "$state" "$work/review.db" "$work/review.db-wal" "$work/review.db-shm"
  rm -rf "$work/out" "$work/cache"
  echo "stack=stopped"
  status
}

case "${1:-}" in
  start) start ;;
  stop) stop ;;
  status) status ;;
  *) echo "usage: stack.sh start|stop|status"; exit 2 ;;
esac
