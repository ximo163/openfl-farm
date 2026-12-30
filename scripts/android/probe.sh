#!/usr/bin/env bash
# Two questions on merged code: does the harvest reminder come by itself, does the first shop tap after a start open it. $1 = folder
set -u; O=$1; mkdir -p "$O"
python3 scripts/farm_save.py set gold=200000 level=10 guide=0 >/dev/null || true
for n in 1 2 3 4 5 6; do
  python3 scripts/farm_save.py set fresh=1 > "$O/save-$n.txt"     # opens the game again
  sleep 20; adb exec-out screencap -p > "$O/star-$n.png"
  # the shop icon: 903,33 of 1024, on a picture that starts at 0 or right of the camera hole
  adb shell input tap 2124 73; sleep 6; adb exec-out screencap -p > "$O/shop-$n.png"
  adb shell "run-as $APP_ID sh -c 'cat \$(ls files/diag/session-*.log | tail -n 1)'" > "$O/start-$n.log"
done
