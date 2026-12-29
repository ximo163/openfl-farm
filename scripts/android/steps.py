"""Does a list of quick actions at the speed of a script, films them, and says what each tap hit.
Usage: python3 scripts/android/steps.py <dir> <NN> "<step>; <step>; ..." [--times N]
Steps, positions as read on the pictures of screen.py:
  tap X Y          hold X Y MS        drag X1 Y1 X2 Y2 MS       wait MS
  back             home MS (leaves the app for that long, then comes back)
  net off          net on             (cuts the phone's network; it is always put back at the end)
--times N does the whole list N times (at most 60). All together at most 170 seconds.

A model looks, thinks and taps every ten seconds; a player taps three times in one. What only goes wrong when
someone is quick, impatient, interrupted or stubborn has to be done by a script: this one.
Example, five impatient taps:  "tap 800 500; wait 120" --times 5
Example, the answer never comes: "net off; tap 1120 360; wait 2000; net on; wait 1500; tap 1120 360; wait 2500"
"""
import json, os, re, sys, time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import clip  # noqa: E402
import farm_log  # noqa: E402

SHAPES = {"tap": 2, "hold": 3, "drag": 5, "wait": 1, "back": 0, "home": 1}
PLACES = {"tap": 2, "hold": 2, "drag": 4}   # how many of the numbers are positions
MOST_TIMES, MOST_SECONDS = 60, 170


def parse(text):
    """[(name, numbers)] of the steps. Whole numbers only: they become a command of the phone's shell."""
    out = []
    for part in filter(None, (p.strip() for p in text.split(";"))):
        words = part.split()
        if words[0] == "net" and words[1:] in (["off"], ["on"]):
            out.append(("net", words[1]))
        elif words[0] in SHAPES and len(words) - 1 == SHAPES[words[0]] and all(re.fullmatch(r"\d{1,5}", w) for w in words[1:]):
            out.append((words[0], [int(w) * (clip.SCALE if i < PLACES.get(words[0], 0) else 1) for i, w in enumerate(words[1:])]))
        else:
            sys.exit(f"cannot read the step {part!r}\n\n{__doc__}")
    if not out:
        sys.exit(__doc__)
    return out


def length(steps):
    """A guess in seconds: the waits, and a third of a second for each command."""
    return sum({"wait": lambda n: n[0], "home": lambda n: n[0] + 2000, "hold": lambda n: n[2], "drag": lambda n: n[4]}
               .get(name, lambda n: 0)(numbers) / 1000 + 0.3 for name, numbers in steps)


def script(steps, times, app):
    """One script for the phone, so that no step waits for the computer. It writes the time of each tap."""
    lines = []
    for name, n in steps * times:
        if name in ("tap", "hold"):
            lines.append("echo T $(date +%s%3N) " + f"{n[0]} {n[1]}")
        lines.append({
            "tap": lambda: f"input tap {n[0]} {n[1]}",
            "hold": lambda: f"input swipe {n[0]} {n[1]} {n[0]} {n[1]} {n[2]}",
            "drag": lambda: f"input swipe {n[0]} {n[1]} {n[2]} {n[3]} {n[4]}",
            "wait": lambda: f"sleep {n[0] / 1000}",
            "back": lambda: "input keyevent KEYCODE_BACK",
            "home": lambda: f"input keyevent KEYCODE_HOME; sleep {n[0] / 1000}; monkey -p {app} -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1",
            "net": lambda: "; ".join(f"svc {part} {'disable' if n == 'off' else 'enable'}" for part in ("wifi", "data")),
        }[name]())
    return "\n".join(lines)


def main(argv=None):
    args = list(sys.argv[1:] if argv is None else argv)
    times = 1
    if "--times" in args:
        i = args.index("--times")
        if not re.fullmatch(r"\d{1,2}", (args[i + 1:] or [""])[0]) or not 1 <= int(args[i + 1]) <= MOST_TIMES:
            sys.exit(f"--times: 1 to {MOST_TIMES}")
        times = int(args[i + 1])
        del args[i:i + 2]
    app = os.environ.get("APP_ID", "com.qfarm.openflfarm")
    if len(args) != 3 or not re.fullmatch(r"\w{1,8}", args[1]) or not re.fullmatch(r"[A-Za-z0-9._]+", app):
        sys.exit(__doc__)
    steps = parse(args[2])
    if length(steps) * times > MOST_SECONDS:
        sys.exit(f"that would take about {length(steps) * times:.0f} seconds: at most {MOST_SECONDS}")
    out, nn = Path(args[0]) / "clips", args[1]
    out.mkdir(parents=True, exist_ok=True)
    w, h = clip.screen_size()
    pid = clip.adb("shell", "pidof", app, real=True).stdout.strip()
    log, crashed = farm_log.recent(app), {c["at"] for c in farm_log.crashes(app)}

    def do():
        try:
            began = time.monotonic()
            said = clip.adb("shell", script(steps, times, app), real=True, timeout=MOST_SECONDS + 60).stdout.decode("utf-8", "replace")
        finally:
            if any(name == "net" for name, _ in steps):
                clip.adb("shell", "svc wifi enable; svc data enable", real=True)
        time.sleep(1.5)
        return began, said

    video = out / f"{nn}.mp4"
    before, after, said = clip.record(video, do, limit=180)
    taps = [[int(v) for v in m] for m in re.findall(r"^T (\d+) (\d+) (\d+)", said, re.M)]
    tap = clip.tap_time(clip.frame_times(video), before, after)
    at = [[t[0] - taps[0][0], t[1] / w, t[2] / h] for t in taps] or [[0, -1, -1]]
    (out / f"{nn}.json").write_text(json.dumps({"tap": tap, "at": at}))
    whole = after * 1000
    clip.sheets(video, out, nn, tap, at, max(-200, whole - 12000), whole)   # the end: where trouble shows
    if whole > 12000:
        print(f"the pictures show the last 12 of {whole / 1000:.0f} seconds; for another part: clip.py <dir> {nn} --cut FROM TO")
    if log and taps:
        told = farm_log.tell(app, log, len(taps))
        print("\n".join(told if len(told) <= 16 else [*told[:6], f"... {len(told) - 12} more ...", *told[-6:]]))
    now = clip.adb("shell", "pidof", app, real=True).stdout.strip()
    new = [c for c in farm_log.crashes(app) if c["at"] not in crashed]
    if new:   # the process can stay for a while with nothing on the screen
        print("THE GAME CRASHED DURING THESE STEPS: " + "\n".join([new[-1]["error"], *new[-1]["stack"][:12]]))
    elif not now:
        print("THE GAME IS NO LONGER RUNNING")
    elif pid and now != pid:
        print("THE GAME ENDED AND WAS STARTED AGAIN DURING THESE STEPS")


if __name__ == "__main__":
    main()
