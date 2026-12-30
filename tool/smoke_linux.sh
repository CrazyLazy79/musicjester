#!/usr/bin/env bash
# Starts the Linux app under a virtual display and checks that it comes up
# and starts the local audio stream server. Usage:
#   bash tool/smoke_linux.sh [path/to/music-jester]
# The default path is the Flutter release bundle. No window is shown.
set -euo pipefail

APP="${1:-build/linux/x64/release/bundle/music-jester}"
if [ ! -x "$APP" ]; then
  echo "App binary not found: $APP" >&2
  echo "Build it first: flutter build linux --release" >&2
  exit 1
fi

LOG="$(mktemp /tmp/music-jester-smoke.XXXXXX.log)"
APP_PID=""
XVFB_PID=""
cleanup() {
  [ -n "$APP_PID" ] && kill "$APP_PID" 2>/dev/null || true
  [ -n "$XVFB_PID" ] && kill "$XVFB_PID" 2>/dev/null || true
  rm -f "$LOG"
}
trap cleanup EXIT

Xvfb :98 -screen 0 1280x800x24 >/dev/null 2>&1 &
XVFB_PID=$!
sleep 2

DISPLAY=:98 "$APP" >"$LOG" 2>&1 &
APP_PID=$!

for _ in $(seq 1 40); do
  if ! kill -0 "$APP_PID" 2>/dev/null; then
    echo "Smoke check failed: the app exited before the stream server started." >&2
    cat "$LOG" >&2
    exit 1
  fi
  if grep -q "Generic streaming server started" "$LOG" 2>/dev/null; then
    echo "Smoke check passed: app is running and the stream server started."
    exit 0
  fi
  sleep 1
done

echo "Smoke check failed: timed out waiting for the stream server." >&2
cat "$LOG" >&2
exit 1
