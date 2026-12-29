#!/usr/bin/env bash
# One question: how often is the pond missing after a start, and what does the game's log say then. $1 = folder
set -u; O=$1; mkdir -p "$O"
python3 scripts/farm_save.py set gold=200000 yuanbao=500 level=10 guide=0 >/dev/null || true
for n in $(seq -w 1 20); do
  adb shell am force-stop "$APP_ID"; sleep 2; adb logcat -c
  adb shell monkey -p "$APP_ID" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 28
  adb exec-out screencap -p > "$O/start-$n.png"
  adb shell "run-as $APP_ID sh -c 'cat \$(ls files/diag/session-*.log | tail -n 1)'" > "$O/start-$n.log"
  adb logcat -d -v time -s HXCPP:* Exception:* SDL:* AndroidRuntime:E > "$O/start-$n.sys.txt"
done
