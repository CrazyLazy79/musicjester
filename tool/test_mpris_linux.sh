#!/usr/bin/env bash
# Starts the Linux app with a private session bus and a virtual display, plays
# a seeded local track, calls MPRIS Stop, and checks that playback stops.
# Usage:
#   bash tool/test_mpris_linux.sh [path/to/music-jester]
# The default path is the Flutter release bundle. No window is shown.
# Needs: dbus-run-session, gdbus, Xvfb, python3, Dart (from the Flutter SDK) and
# a working audio output for the position check.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

if [ "${MJ_MPRIS_TEST_INNER:-0}" != "1" ]; then
  APP="${1:-$ROOT/build/linux/x64/release/bundle/music-jester}"
  if [ ! -x "$APP" ]; then
    echo "App binary not found: $APP" >&2
    echo "Build it first: flutter build linux --release" >&2
    exit 1
  fi
  APP="$(cd "$(dirname "$APP")" && pwd)/$(basename "$APP")"

  for cmd in dbus-run-session gdbus Xvfb python3; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
      echo "Missing test dependency: $cmd" >&2
      exit 1
    fi
  done

  DART_BIN="${DART_BIN:-}"
  if [ -z "$DART_BIN" ]; then
    if command -v dart >/dev/null 2>&1; then
      DART_BIN="$(command -v dart)"
    else
      FLUTTER_BIN="${FLUTTER_BIN:-flutter}"
      FLUTTER_PATH="$(command -v "$FLUTTER_BIN" 2>/dev/null || true)"
      if [ -n "$FLUTTER_PATH" ]; then
        DART_BIN="$(dirname "$(readlink -f "$FLUTTER_PATH")")/dart"
      fi
    fi
  fi
  if [ -z "$DART_BIN" ] || [ ! -x "$DART_BIN" ]; then
    echo "Dart not found. Set DART_BIN or FLUTTER_BIN." >&2
    exit 1
  fi
  if [ ! -f "$ROOT/.dart_tool/package_config.json" ]; then
    echo "Run flutter pub get in the project first." >&2
    exit 1
  fi

  TMP="$(mktemp -d /tmp/music-jester-mpris.XXXXXX)"
  cleanup_outer() {
    rm -rf "$TMP"
  }
  trap cleanup_outer EXIT

  set +e
  MJ_MPRIS_TEST_INNER=1 dbus-run-session -- \
    bash "$0" --inner "$TMP" "$APP" "$DART_BIN" 2>"$TMP/dbus.stderr"
  status=$?
  set -e
  if [ "$status" -ne 0 ] && [ -s "$TMP/dbus.stderr" ]; then
    echo "--- MPRIS test diagnostics ---" >&2
    cat "$TMP/dbus.stderr" >&2
  fi
  exit "$status"
fi

TMP="$2"
APP="$3"
DART_BIN="$4"

export HOME="$TMP/home"
export XDG_DATA_HOME="$TMP/data"
export XDG_CONFIG_HOME="$TMP/config"
export XDG_CACHE_HOME="$TMP/cache"
export GSETTINGS_BACKEND=memory

mkdir -p "$HOME" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
DB_DIR="$XDG_DATA_HOME/app.musicjester.MusicJester/database"
mkdir -p "$DB_DIR"

APP_PID=""
XVFB_PID=""
fail() {
  echo "MPRIS check failed: $*" >&2
  if [ -s "$TMP/app.log" ]; then
    echo "--- app output ---" >&2
    tail -60 "$TMP/app.log" >&2 || true
  fi
  for log in \
    "$XDG_DATA_HOME/app.musicjester.MusicJester/logs/music-jester.log"; do
    if [ -s "$log" ]; then
      echo "--- $(basename "$log") ---" >&2
      tail -60 "$log" >&2 || true
    fi
  done
  exit 1
}
cleanup() {
  if [ -n "$APP_PID" ] && kill -0 "$APP_PID" 2>/dev/null; then
    kill "$APP_PID" 2>/dev/null || true
    sleep 0.5
    kill -9 "$APP_PID" 2>/dev/null || true
  fi
  if [ -n "$XVFB_PID" ]; then
    kill "$XVFB_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT

python3 - "$TMP/tone.wav" <<'PY'
import math
import struct
import sys
import wave

rate = 22050
frames = rate * 20
with wave.open(sys.argv[1], 'wb') as out:
    out.setnchannels(1)
    out.setsampwidth(2)
    out.setframerate(rate)
    data = bytearray()
    for i in range(frames):
        sample = int(12000 * math.sin(2 * math.pi * 440 * i / rate))
        data += struct.pack('<h', sample)
    out.writeframes(data)
PY

cat >"$TMP/seed.dart" <<'DART'
import 'dart:io';
import 'package:hive/hive.dart';

Future<void> main(List<String> args) async {
  final boxDir = args[0];
  final songPath = args[1];
  Directory(boxDir).createSync(recursive: true);
  Hive.init(boxDir);
  final box = await Hive.openBox('PLAYBACK_STATE');
  await box.put('sessions', [
    {
      'songs': [
        {
          'videoId': 'local:mpris-test',
          'title': 'MPRIS Test Track',
          'artist': 'Test Artist',
          'album': 'Test Album',
          'duration': 60000,
          'local': true,
          'filePath': songPath,
        }
      ],
      'index': 0,
      'positionMs': 0,
    }
  ]);
  await box.close();
  await Hive.close();
}
DART
"$DART_BIN" --packages="$ROOT/.dart_tool/package_config.json" \
  "$TMP/seed.dart" "$DB_DIR" "$TMP/tone.wav" >/dev/null ||
  fail "Could not seed the saved playback state."

DISPLAY_NUM=""
for n in 97 96 95 94 93; do
  if [ ! -e "/tmp/.X${n}-lock" ]; then
    DISPLAY_NUM="$n"
    break
  fi
done
[ -n "$DISPLAY_NUM" ] || fail "No free X display."
export DISPLAY=":$DISPLAY_NUM"
Xvfb "$DISPLAY" -screen 0 1280x900x24 -ac >"$TMP/xvfb.log" 2>&1 &
XVFB_PID=$!
sleep 1

cd "$(dirname "$APP")"
"$APP" >"$TMP/app.log" 2>&1 &
APP_PID=$!

find_mpris_name() {
  gdbus call --session --dest org.freedesktop.DBus \
    --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.ListNames \
    2>/dev/null |
    tr ',' '\n' |
    sed -n "s/.*'\(org\.mpris\.MediaPlayer2\..*\)'.*/\1/p" |
    head -1
}

NAME=""
for _ in $(seq 1 60); do
  kill -0 "$APP_PID" 2>/dev/null || fail "The app exited before MPRIS started."
  NAME="$(find_mpris_name)"
  [ -n "$NAME" ] && break
  sleep 0.5
done
[ -n "$NAME" ] || fail "Timed out waiting for the MPRIS name."

getprop() {
  gdbus call --session --dest "$NAME" --object-path /org/mpris/MediaPlayer2 \
    --method org.freedesktop.DBus.Properties.Get org.mpris.MediaPlayer2.Player \
    "$1" 2>/dev/null
}
position_us() {
  getprop Position | sed -nE 's/.*int64 (-?[0-9]+).*/\1/p'
}
call_player() {
  gdbus call --session --dest "$NAME" --object-path /org/mpris/MediaPlayer2 \
    --method "org.mpris.MediaPlayer2.Player.$1" >/dev/null
}

for _ in $(seq 1 40); do
  if getprop PlaybackStatus | grep -q "Paused\|Stopped" &&
    getprop Metadata | grep -q "MPRIS Test Track"; then
    break
  fi
  sleep 0.5
done
getprop Metadata | grep -q "MPRIS Test Track" ||
  fail "The seeded track is missing from MPRIS metadata."

call_player Play || fail "The MPRIS Play call failed."
sleep 1
getprop PlaybackStatus | grep -q "'Playing'" ||
  fail "MPRIS Play did not start playback: $(getprop PlaybackStatus)"
POS1="$(position_us || true)"
sleep 1
POS2="$(position_us || true)"
[ -n "$POS1" ] && [ -n "$POS2" ] && [ "$POS2" -gt "$POS1" ] ||
  fail "The playback position did not move: $POS1 -> $POS2"

call_player Stop || fail "The MPRIS Stop call failed."
for _ in $(seq 1 20); do
  getprop PlaybackStatus | grep -q "'Stopped'" && break
  sleep 0.1
done
getprop PlaybackStatus | grep -q "'Stopped'" ||
  fail "MPRIS Stop did not set PlaybackStatus to Stopped: $(getprop PlaybackStatus)"
STOP_POS1="$(position_us || true)"
sleep 1
STOP_POS2="$(position_us || true)"
getprop PlaybackStatus | grep -q "'Stopped'" ||
  fail "The MPRIS status changed after Stop: $(getprop PlaybackStatus)"
[ -n "$STOP_POS1" ] && [ "$STOP_POS1" = "$STOP_POS2" ] ||
  fail "The playback position moved after Stop: $STOP_POS1 -> $STOP_POS2"
kill -0 "$APP_PID" 2>/dev/null || fail "The app exited after MPRIS Stop."

call_player Next 2>/dev/null || true
call_player Previous 2>/dev/null || true
call_player Pause 2>/dev/null || true
gdbus call --session --dest "$NAME" --object-path /org/mpris/MediaPlayer2 \
  --method org.mpris.MediaPlayer2.Player.SetPosition \
  /org/mpris/MediaPlayer2/TrackList/NoTrack "int64 5000000" >/dev/null 2>&1 || true
sleep 0.3
getprop PlaybackStatus | grep -q "'Stopped'" ||
  fail "An MPRIS control changed the status after Stop: $(getprop PlaybackStatus)"
STOP_POS3="$(position_us || true)"
[ -n "$STOP_POS1" ] && [ "$STOP_POS1" = "$STOP_POS3" ] ||
  fail "An MPRIS control moved the position after Stop: $STOP_POS1 -> $STOP_POS3"
if getprop Metadata | grep -q "MPRIS Test Track"; then
  fail "MPRIS metadata still shows the stopped track."
fi
getprop CanGoNext | grep -q "false" ||
  fail "MPRIS CanGoNext is true after Stop: $(getprop CanGoNext)"
getprop CanSeek | grep -q "false" ||
  fail "MPRIS CanSeek is true after Stop: $(getprop CanSeek)"

call_player Play 2>/dev/null || true
sleep 0.5
if getprop PlaybackStatus | grep -q "'Playing'"; then
  fail "MPRIS Play after Stop reported Playing with an empty queue."
fi
kill -0 "$APP_PID" 2>/dev/null || fail "The app exited after MPRIS controls."

echo "MPRIS check passed: Stop cleared playback, metadata, and controls."
