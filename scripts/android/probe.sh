#!/usr/bin/env bash
# One question: does the game come back after its window was destroyed. $1 = folder
set -u; O=$1; mkdir -p "$O"
start() { adb shell monkey -p "$APP_ID" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; }
python3 scripts/farm_save.py set gold=200000 yuanbao=500 level=10 guide=0 >/dev/null || true
sleep 25
for n in 1 2 3; do
  echo "crash $n before $(adb shell pidof "$APP_ID")" >> "$O/pid.txt"
  adb shell input tap 218 80; sleep 6
  echo "crash $n after $(adb shell pidof "$APP_ID")" >> "$O/pid.txt"
  start; sleep 25; adb exec-out screencap -p > "$O/crash-$n.png"; echo "crash $n again $(adb shell pidof "$APP_ID")" >> "$O/pid.txt"
done
adb shell input keyevent KEYCODE_HOME; sleep 5; echo "home $(adb shell pidof "$APP_ID")" >> "$O/pid.txt"
start; sleep 8; adb exec-out screencap -p > "$O/home.png"; echo "home again $(adb shell pidof "$APP_ID")" >> "$O/pid.txt"
adb shell settings put global always_finish_activities 1
adb shell input keyevent KEYCODE_HOME; sleep 6; echo "destroyed $(adb shell pidof "$APP_ID")" >> "$O/pid.txt"
start; sleep 25; adb exec-out screencap -p > "$O/destroyed.png"; echo "destroyed again $(adb shell pidof "$APP_ID")" >> "$O/pid.txt"
adb shell settings put global always_finish_activities 0
