#!/usr/bin/env bash
# One question: does every page of the personal window work with a used account. $1 = folder
set -u; O=$1; mkdir -p "$O"
python3 scripts/farm_save.py set gold=200000 yuanbao=500 level=10 guide=0 history=1 >/dev/null || true
sleep 25; adb logcat -c; adb logcat -v time > "$O/logcat.txt" 2>/dev/null & L=$!
adb shell pidof "$APP_ID" > "$O/pid.txt"
adb shell input tap 218 80; sleep 6; adb exec-out screencap -p > "$O/page-0.png"
n=1
for x in 905 1000 1094 1190 1286 810; do
  adb shell input tap $x 461; sleep 5; adb exec-out screencap -p > "$O/page-$n.png"; echo "$n $(adb shell pidof "$APP_ID")" >> "$O/pid.txt"; n=$((n+1))
done
adb shell input tap 1787 122; sleep 3; adb exec-out screencap -p > "$O/closed.png"; echo "closed $(adb shell pidof "$APP_ID")" >> "$O/pid.txt"
adb shell "run-as $APP_ID sh -c 'tail -n 80 \$(ls files/diag/session-*.log | tail -n 1)'" > "$O/game.txt"
kill $L
