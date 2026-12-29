#!/usr/bin/env bash
# One question: what happens when the avatar is tapped. $1 = folder
set -u; O=$1; mkdir -p "$O"
python3 scripts/farm_save.py set gold=200000 yuanbao=500 level=10 guide=0 >/dev/null || true
sleep 25; adb logcat -c; adb logcat -b all -v time > "$O/logcat.txt" 2>/dev/null & L=$!
for n in 1 2; do
  adb exec-out screencap -p > "$O/before-$n.png"; adb shell pidof "$APP_ID" > "$O/pid-$n.txt"
  adb shell input tap 218 80; sleep 1; adb exec-out screencap -p > "$O/after-$n.png"; adb shell pidof "$APP_ID" >> "$O/pid-$n.txt"
  adb shell "dumpsys activity activities | grep -E -m4 'topResumedActivity|mResumedActivity|mFocusedApp'" > "$O/front-$n.txt"
  sleep 6; adb exec-out screencap -p > "$O/later-$n.png"; adb shell pidof "$APP_ID" >> "$O/pid-$n.txt"
  adb shell "run-as $APP_ID sh -c 'tail -n 60 \$(ls files/diag/session-*.log | tail -n 1)'" > "$O/game-$n.txt"
  adb shell am force-stop "$APP_ID"; adb shell monkey -p "$APP_ID" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 25
done
kill $L
