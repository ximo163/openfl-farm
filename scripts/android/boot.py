"""Films the game starting, from the tap on its icon to the farm. No model.
Usage: python3 scripts/android/boot.py <dir> --app-id ID [--seconds 20]
Writes boot.mp4, boot-1.png, boot-2.png (frames in order, with their time) and report.md: how long the screen
was blank (white or black all over, but for an icon) and how long until the farm was there, by the game's own log."""
import argparse, re, subprocess, sys, time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import clip, farm_log  # noqa: E402


def blank(video, count):
    """[True when that frame is white or black but for an icon] by a 32x18 grey copy of each frame."""
    size = 32 * 18
    raw = clip.run("ffmpeg", "-v", "error", "-i", str(video), "-vf", "scale=32:18,format=gray", "-fps_mode", "passthrough",
                   "-f", "rawvideo", "-")
    out = []
    for i in range(min(count, len(raw) // size)):
        part = sorted(raw[i * size:(i + 1) * size])
        middle = part[size // 2]
        same = sum(abs(v - middle) < 10 for v in part) / size
        out.append((middle >= 240 or middle <= 15) and same >= .85)   # the bar beside a camera cutout is 6%
    return out


def blank_seconds(times, flags, start, end):
    """Seconds between start and end during which a blank frame was on the screen."""
    total = 0.0
    for i, (t, b) in enumerate(zip(times, flags)):
        until = times[i + 1] if i + 1 < len(times) else end
        if b:
            total += max(0.0, min(until, end) - max(t, start))
    return total


def rotate(on):
    """Holds the whole phone, the home screen too, the way the game is: else the film keeps the upright size and
    the game is a strip in the middle of it."""
    for part in (("user-rotation", "lock" if on else "free", *(["1"] if on else [])),
                 ("fixed-to-user-rotation", "enabled" if on else "default")):
        subprocess.run(["adb", "shell", "cmd", "window", *part], capture_output=True, timeout=30)


def main(argv=None):
    p = argparse.ArgumentParser()
    p.add_argument("out")
    p.add_argument("--app-id", required=True)
    p.add_argument("--seconds", type=float, default=20)
    a = p.parse_args(argv)
    if not re.fullmatch(r"[A-Za-z0-9._]+", a.app_id):
        sys.exit("bad app id")
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    subprocess.run(["adb", "shell", "am", "force-stop", a.app_id], timeout=60)
    rotate(True)
    time.sleep(3)

    def do():
        at = subprocess.run(["adb", "shell", "date +%s%3N; monkey -p " + a.app_id + " -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1"],
                            capture_output=True, timeout=60).stdout.split()
        began = time.monotonic()
        time.sleep(a.seconds)
        return began, int(at[0]) / 1000 if at else 0

    video = out / "boot.mp4"
    try:
        before, after, asked = clip.record(video, do, limit=60)
    finally:
        rotate(False)
    times = clip.frame_times(video)
    start = max(0.0, before)
    log = farm_log.read(a.app_id, "cat $(ls files/diag/session-*.log | tail -n 1)")
    when = {}
    for name, mark in (("code", "[session] start"), ("farm", "bootRetry disarmed scene ready")):
        m = re.search(r"^\[(\S+ \S+)\] \[\w+\] " + re.escape(mark if mark.startswith("[") else "[lifecycle] " + mark), log, re.M)
        if m and asked:
            stamp = m[1].rstrip("Z")
            seconds = time.mktime(time.strptime(stamp[:19], "%Y-%m-%d %H:%M:%S")) - time.timezone + float("0" + stamp[19:])
            when[name] = seconds - asked
    farm = when.get("farm", a.seconds)
    empty = blank_seconds(times, blank(video, len(times)), start, start + farm)
    clip.sheets(video, out, "boot", start, [-1, -1], 0, min(farm + 2, a.seconds) * 1000)
    said = lambda v: f"{v:.1f} 秒" if v is not None else "没读到"  # noqa: E731
    (out / "report.md").write_text("\n".join([
        "# 启动过程", "", "模拟器比真手机慢，秒数只和以前的模拟器结果比。", "",
        f"- 点开图标到游戏代码开始运行：{said(when.get('code'))}", f"- 点开图标到农场出现：{said(when.get('farm'))}",
        f"- 其中白屏或黑屏：{empty:.1f} 秒", "- 过程见 boot-1.png、boot-2.png", ""]), encoding="utf-8")
    print(f"boot: farm after {farm:.1f} s, blank for {empty:.1f} s")


if __name__ == "__main__":
    main()
