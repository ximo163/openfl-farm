#!/usr/bin/env bash
# One question: does the game come back after it ended by a crash. $1 = folder
set -u; O=$1; mkdir -p "$O"
start() { adb shell monkey -p "$APP_ID" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; }
front() { adb shell "dumpsys activity activities | grep -m1 -E 'topResumedActivity|mResumedActivity'" | grep -q "$APP_ID"; }
say() { echo "$1 pid=$(adb shell pidof "$APP_ID") front=$(front && echo game || echo other)" >> "$O/pid.txt"; }
python3 scripts/farm_save.py set gold=200000 yuanbao=500 level=10 guide=0 >/dev/null || true
sleep 25
for n in 1 2 3; do
  say "$n before"
  adb shell input tap 94 84; sleep 5           # the avatar when the picture fills the screen
  front && { adb shell input tap 216 80; sleep 5; }   # the avatar when it starts right of the camera hole
  say "$n after the crash"
  start; sleep 25; adb exec-out screencap -p > "$O/crash-$n.png"; say "$n opened again"
done
adb shell input keyevent KEYCODE_HOME; sleep 5; say "home"
start; sleep 8; adb exec-out screencap -p > "$O/home.png"; say "back from home"
