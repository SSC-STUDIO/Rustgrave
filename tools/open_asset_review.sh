#!/usr/bin/env bash
# Open the local asset-review app (serves the project so images load in any browser).
#   tools/open_asset_review.sh          # start server + open browser
#   tools/open_asset_review.sh --stop   # stop the server
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PORT="${PORT:-8731}"
cd "$ROOT"
if [ "${1:-}" = "--stop" ]; then
  if [ -f review/server.pid ]; then kill "$(cat review/server.pid)" 2>/dev/null || true; rm -f review/server.pid; fi
  echo "stopped"
  exit 0
fi
if [ ! -f review/manifest.js ] || [ ! -d review/thumbs ]; then
  PY="$(command -v python3 || true)"
  if [ -n "$PY" ] && "$PY" -c "import PIL" 2>/dev/null; then
    "$PY" tools/gen_asset_review.py
  else
    echo "need python3 with Pillow to generate review data; or run: tools/gen_asset_review.py" >&2
    exit 1
  fi
fi
if [ -f review/server.pid ] && kill -0 "$(cat review/server.pid)" 2>/dev/null; then
  echo "server already running on $PORT"
else
  python3 -m http.server "$PORT" --bind 127.0.0.1 >/dev/null 2>&1 &
  echo $! > review/server.pid
fi
URL="http://127.0.0.1:${PORT}/review/index.html"
echo "asset review: $URL"
xdg-open "$URL" >/dev/null 2>&1 || echo "open manually: $URL"
