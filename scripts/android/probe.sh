#!/usr/bin/env bash
# After the keyboard is closed with Back, does the black bar at the bottom go away, and when. $1 = folder
set -u; O=$1; mkdir -p "$O"
shot() { adb exec-out screencap -p > "$O/$1.png"; echo "$(date -u +%H:%M:%S) $1 keyboard: $(adb shell dumpsys input_method | grep -o 'mInputShown=[a-z]*' | head -1)" >> "$O/steps.txt"; }
python3 scripts/farm_save.py set gold=200000 level=10 guide=0 > "$O/save.txt" || true   # opens the game again
sleep 25; shot 0-start
adb shell input tap 2364 620; sleep 3; shot 0-bar
for n in 1 2 3; do
  adb shell input tap 2146 208; sleep 4; shot $n-a-keyboard
  adb shell input keyevent KEYCODE_BACK; sleep 1; shot $n-b-back-1s; sleep 5; shot $n-c-back-6s
  if [ $n = 3 ]; then adb shell input keyevent KEYCODE_HOME; sleep 3; adb shell am start -n "$APP_ID/.MainActivity" > /dev/null; sleep 4; shot 3-d-home-and-back
  else adb shell input tap 1300 250; sleep 1; shot $n-d-tap-1s; sleep 4; shot $n-e-tap-5s; fi
done
adb shell "run-as $APP_ID sh -c 'cat \$(ls files/diag/session-*.log | tail -n 1)'" > "$O/session.log"
