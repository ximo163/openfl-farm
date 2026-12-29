"""Records the screen around one tap and lays the frames out as pictures an agent can read.
Usage: python3 scripts/android/clip.py <dir> <NN> X Y [seconds]     tap X Y and record (default 3 s after the tap)
       python3 scripts/android/clip.py <dir> <NN> --hold X Y [seconds]   hold a finger on X Y for that long instead
       python3 scripts/android/clip.py <dir> <NN> --cut FROM TO     same clip, only FROM..TO ms after the tap
X Y: as read on the pictures of screen.py.
Writes <dir>/clips/<NN>.mp4 and contact sheets <dir>/clips/<NN>-1.png, -2.png: frames in order, each
labelled with its time after the tap, a red ring where it landed. A screenshot shows one moment; this shows what happened between two.
screenrecord writes one frame per change of the display, so the times also say how smooth the change was."""
import io, json, os, re, struct, subprocess, sys, time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import farm_log  # noqa: E402

SCALE = int(os.environ.get("PICTURE_SCALE") or 1)   # the agent gives positions as it reads them on screen.py's smaller pictures

REMOTE = "/data/local/tmp/ecr-clip.mp4"   # out of the shared storage: the app's gallery would show it
PER_SHEET, SHEETS, WIDTH = 6, 2, 760


def adb(*a, real=False, timeout=60):
    """real: past the shim that notes the agent's taps (scripts/android/shim/adb)."""
    exe = os.environ.get("ECR_REAL_ADB", "adb") if real else "adb"
    return subprocess.run([exe, *a], capture_output=True, timeout=timeout, env={**os.environ, "PICTURE_SCALE": "1"})   # already real pixels


def run(*a):
    return subprocess.run(a, capture_output=True, check=True).stdout


def screen_size():
    """Width and height as the screen is held now: `wm size` always answers for the upright phone."""
    png = adb("exec-out", "screencap", "-p", real=True).stdout
    i = png.find(b"\x89PNG")
    return struct.unpack(">II", png[i + 16:i + 24])


def record(video, do, limit=60):
    """Films the screen while do() runs. Returns what do() returned, with the seconds from the start of the
    recorder to the start of do(), and from there to the end."""
    w, h = screen_size()
    size = f"{w * 2 // 3 // 16 * 16}x{h * 2 // 3 // 16 * 16}"
    adb("shell", "settings", "put", "system", "show_touches", "1", real=True)
    try:
        for opt in (["--size", size], []):   # size refused by the encoder: native size
            adb("shell", "rm", "-f", REMOTE, real=True)
            started = time.monotonic()
            rec = subprocess.Popen([os.environ.get("ECR_REAL_ADB", "adb"), "shell", "screenrecord", *opt,
                                    "--bit-rate", "8000000", "--time-limit", str(limit), REMOTE],
                                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            time.sleep(1.5)
            if rec.poll() is None:
                break
        else:
            sys.exit("screenrecord did not start: use screen.py for this step")
        tapped, said = do()
        stopped = time.monotonic()
        adb("shell", "pkill", "-INT", "screenrecord", real=True)
        try:
            rec.wait(20)            # the file is complete only when it has exited
        except subprocess.TimeoutExpired:
            rec.kill()
        time.sleep(0.5)
        adb("pull", REMOTE, str(video), real=True)
    finally:
        adb("shell", "settings", "put", "system", "show_touches", "0", real=True)
    if not video.is_file() or video.stat().st_size < 1000:
        sys.exit("no video was recorded: use screen.py for this step")
    return tapped - started, stopped - tapped, said


def frame_times(video):
    out = run("ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
              "frame=best_effort_timestamp_time", "-of", "json", str(video))
    return [float(f["best_effort_timestamp_time"]) for f in json.loads(out)["frames"]]


def tap_time(times, before, after):
    """When the tap came, in seconds of the video. Counted back from the end, since how long the
    recorder takes to start is unknown; never later than the time that passed before the tap."""
    t = times[-1] - after
    return min(t, before) if t > 0 else min(before, times[-1])


def changes(video, count):
    """How much each frame differs from the one before it (mean grey level, small copies)."""
    from PIL import Image, ImageChops, ImageStat
    w, h = 240, 108
    raw = run("ffmpeg", "-v", "error", "-i", str(video), "-vf", f"scale={w}:{h}", "-fps_mode", "passthrough",
              "-pix_fmt", "gray", "-f", "rawvideo", "-")
    ims = [Image.frombytes("L", (w, h), raw[i:i + w * h]) for i in range(0, len(raw) - w * h + 1, w * h)][:count]
    return [0.0] + [ImageStat.Stat(ImageChops.difference(a, b)).mean[0] for a, b in zip(ims, ims[1:])]


def pick(idx, times, diff, n):
    """n frames out of idx: half spread over time, half where the picture changes most."""
    if len(idx) <= n:
        return idx
    chosen = {idx[0], idx[-1]}
    lo, hi = times[idx[0]], times[idx[-1]]
    for k in range(1, n // 2):
        at = lo + (hi - lo) * k / (n // 2)
        chosen.add(min(idx, key=lambda i: abs(times[i] - at)))
    for i in sorted(idx, key=lambda i: -(diff[i] if i < len(diff) else 0)):
        if len(chosen) >= n:
            break
        chosen.add(i)
    return sorted(chosen)


def hand(x, y, unit):
    """Outline of what the finger and hand of a right-handed player cover, from the finger tip at x, y."""
    return [(x - unit * dx, y + unit * dy) for dx, dy in ((0.5, -0.5), (-0.5, -0.6), (-3.2, 3), (-6, 9), (-0.5, 9), (0.4, 3), (0.5, -0.5))]


def sheets(video, out, nn, tap, at, lo, hi, hold=False):
    """at: where the tap landed, as shares of the width and height; or [[ms, x, y], ...] for several taps."""
    from PIL import Image, ImageDraw
    times = frame_times(video)
    idx = [i for i, t in enumerate(times) if lo <= (t - tap) * 1000 <= hi]
    if not idx:
        sys.exit(f"no frame between {lo} and {hi} ms: the picture did not change then")
    chosen = pick(idx, times, changes(video, len(times)), PER_SHEET * SHEETS)
    expr = "+".join(f"eq(n\\,{i})" for i in chosen)
    raw = run("ffmpeg", "-v", "error", "-i", str(video), "-vf", f"select='{expr}',scale={WIDTH}:-2",
              "-fps_mode", "passthrough", "-f", "image2pipe", "-c:v", "png", "-")
    ims = [Image.open(io.BytesIO(b"\x89PNG" + p)).convert("RGB") for p in raw.split(b"\x89PNG")[1:]]
    for old in out.glob(f"{nn}-*.png"):
        old.unlink()
    for s in range(0, len(ims), PER_SHEET):
        part = ims[s:s + PER_SHEET]
        cw, ch = part[0].width + 6, part[0].height + 22
        sheet = Image.new("RGB", (cw * 2, ch * ((len(part) + 1) // 2)), "white")
        for k, im in enumerate(part):
            x, y = cw * (k % 2), ch * (k // 2)
            sheet.paste(im, (x, y + 20))
            ms = (times[chosen[s + k]] - tap) * 1000
            last = at if not isinstance(at[0], list) else ([p[1:] for p in at if p[0] <= ms + 60] or [at[0][1:]])[-1]
            cx, cy = x + last[0] * im.width, y + 20 + last[1] * im.height
            ImageDraw.Draw(sheet).ellipse((cx - 9, cy - 9, cx + 9, cy + 9), outline="red", width=2)
            if hold:   # about 9 mm a unit on a 6.4 inch phone
                ImageDraw.Draw(sheet).line([(px, min(py, y + 20 + im.height)) for px, py in hand(cx, cy, im.width / 17)], fill="orange", width=2)
            ImageDraw.Draw(sheet).text((x + 4, y + 4), f"{s + k + 1}.  {ms:+.0f} ms", fill="black")
        path = out / f"{nn}-{s // PER_SHEET + 1}.png"
        sheet.save(path)
        print(f"sheet: {path} (read left to right, top to bottom)")
    gaps = [(times[b] - times[a]) * 1000 for a, b in zip(idx, idx[1:])]
    if gaps:
        print(f"{len(idx)} frames between {lo} and {hi} ms after the tap (tap time is approximate), "
              f"longest time without a new frame: {max(gaps):.0f} ms")


def main(argv=None):
    args = list(sys.argv[1:] if argv is None else argv)
    hold = args[2:3] == ["--hold"]
    if hold:
        del args[2]
    if len(args) < 4 or not re.fullmatch(r"\w{1,8}", args[1]) or not all(re.fullmatch(r"-?\d+(\.\d+)?", a) for a in args[2 + (args[2] == "--cut"):]):
        sys.exit(__doc__)
    out, nn = Path(args[0]) / "clips", args[1]
    video, memo = out / f"{nn}.mp4", out / f"{nn}.json"
    if args[2] == "--cut":
        if len(args) != 5 or not memo.is_file():
            sys.exit("--cut FROM TO needs a clip recorded before with the same number")
        kept = json.loads(memo.read_text())
        return sheets(video, out, nn, kept["tap"], kept["at"], float(args[3]), float(args[4]), kept.get("hold", False))
    x, y = int(float(args[2]) * SCALE), int(float(args[3]) * SCALE)
    seconds = min(max(float(args[4]) if len(args) > 4 else 3, 1), 10)
    out.mkdir(parents=True, exist_ok=True)
    w, h = screen_size()
    def do():
        if hold:
            began = time.monotonic()
            adb("shell", "input", "swipe", str(x), str(y), str(x), str(y), str(int(seconds * 1000)))
            return began, None
        adb("shell", "input", "tap", str(x), str(y))
        began = time.monotonic()   # `input` returns once the tap was delivered
        time.sleep(seconds)
        return began, None
    app = os.environ.get("APP_ID", "")
    log = farm_log.recent(app)
    before, after, _ = record(video, do)
    tap = tap_time(frame_times(video), before, after)
    memo.write_text(json.dumps({"tap": tap, "at": [x / w, y / h], "hold": hold}))
    sheets(video, out, nn, tap, [x / w, y / h], -200, seconds * 1000, hold)
    if log and not hold:
        print("\n".join(farm_log.tell(app, log, 1)))


if __name__ == "__main__":
    main()
