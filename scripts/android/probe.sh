#!/usr/bin/env bash
# Black bar after the keyboard: with and without typing, and what a tap afterwards does to the picture. $1 = folder
set -u; O=$1; mkdir -p "$O"
shot() { adb exec-out screencap -p > "$O/$1.png"
  { echo "== $(date -u +%H:%M:%S) $1 $(adb shell dumpsys input_method | grep -o 'mInputShown=[a-z]*' | head -1)"
    adb shell dumpsys window | grep -E 'mCurrentFocus=|type=(navigationBars|statusBars|ime) ' | sed 's/^ *//' | sort -u | cut -c1-200 | head -12; } >> "$O/steps.txt"; }
for c in 1-soft 2-type 3-soft; do
  python3 scripts/farm_save.py set gold=200000 level=10 guide=0 > /dev/null || true   # opens the game again
  sleep 25
  for e in a b; do                                    # twice in one session: the second time may differ
    adb shell input tap 2364 620; sleep 3             # open the friend bar
    adb shell input tap 2146 208; sleep 4; shot $c-$e-1-keyboard
    if [ $c = 2-type ]; then python3 scripts/android/type.py test
    else for k in "1281 564" "697 564" "581 675" "1281 564" "1378 901" "2231 791" "2231 791"; do adb shell input tap $k; sleep 0.4; done; fi   # t e s t space backspace x2, on the on-screen keyboard
    sleep 2; shot $c-$e-1b-typed
    adb shell input keyevent KEYCODE_BACK; sleep 2; shot $c-$e-2-back-2s; sleep 5; shot $c-$e-3-back-7s
    adb shell screenrecord --time-limit 9 /data/local/tmp/kb.mp4 & sleep 2
    adb shell input tap 1300 250; wait $!             # empty ground: the field loses focus, the bar closes
    adb pull /data/local/tmp/kb.mp4 "$O/$c-$e.mp4" > /dev/null; shot $c-$e-4-after-tap
  done
  adb shell input keyevent KEYCODE_HOME; sleep 3; adb shell am start -n "$APP_ID/.MainActivity" > /dev/null; sleep 5; shot $c-c-home-and-back
  adb shell "run-as $APP_ID sh -c 'cat \$(ls files/diag/session-*.log | tail -n 1)'" > "$O/$c.log"
done
