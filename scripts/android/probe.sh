#!/usr/bin/env bash
# One question: how long after the farm is there does the harvest reminder come, on the first visit after ripening. $1 = folder
set -u; O=$1; mkdir -p "$O"
python3 scripts/farm_save.py set gold=200000 level=10 guide=0 >/dev/null || true
for n in 1 2 3 4 5 6; do
  python3 scripts/farm_save.py set fresh=1 > "$O/save-$n.txt"     # opens the game again
  sleep 14; adb exec-out screencap -p > "$O/early-$n.png"
  sleep 14; adb exec-out screencap -p > "$O/late-$n.png"
  adb shell "run-as $APP_ID sh -c 'cat \$(ls files/diag/session-*.log | tail -n 1)'" > "$O/start-$n.log"
done
