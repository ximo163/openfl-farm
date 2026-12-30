"""Watches the memory of the app during a whole test run, and says what is not normal. No model.
Usage: python3 scripts/android/perf.py watch <file.tsv> --app-id ID      one line every 20 seconds until killed
       python3 scripts/android/perf.py report <file.tsv> <report.md>

The emulator is slower than a phone, so nothing here is compared with a phone: only with the same app a few
minutes before. Memory that goes up while a window is opened the first times is normal (pictures are kept);
memory that keeps going up is not."""
import re, subprocess, sys, time
from pathlib import Path

WARM_UP, STEP, FACTOR, LOOK = 10, 30, 1.6, 1.5   # rounds not counted; MB per 10 rounds; times slower; seconds: the screen is looked at every 1.3 s, so one look more is no slowness


def memory(app):
    """(process id, MB) of the app, or None when it is not running."""
    try:
        said = subprocess.run(["adb", "shell", f"pidof {app}; dumpsys meminfo {app}"], capture_output=True, timeout=60).stdout
    except (OSError, subprocess.TimeoutExpired):
        return None
    pid, mb = re.match(rb"\s*(\d+)\s", said), re.search(rb"TOTAL(?: PSS)?:?\s+(\d+)", said)
    return (int(pid[1]), int(mb[1]) // 1024) if pid and mb else None


def middle(values):
    return sorted(values)[len(values) // 2] if values else None


def leak(samples, every=10):
    """MB per 10 rounds the memory still rises after the first rounds, or None when that is normal.
    samples: one value before the first round, then one every `every` rounds."""
    after = samples[WARM_UP // every:]
    if len(after) < 3 or None in after:       # two points make no trend
        return None
    rise = (after[-1] - after[0]) / (len(after) - 1) * 10 / every
    ups = sum(b > a for a, b in zip(after, after[1:]))
    return round(rise) if rise >= STEP and ups * 3 >= (len(after) - 1) * 2 else None


def slower(seconds, normal=None, least=LOOK):
    """What is wrong with the times of a loop, or None: slower at the end than at the start, or than it used to be.
    least: a smaller difference in seconds is no slowness."""
    first, last = middle(seconds[1:6]), middle(seconds[-5:])
    if len(seconds) >= 12 and last >= first * FACTOR and last - first >= least:
        return f"越来越慢：{first} → {last} 秒"
    if normal and len(seconds) >= 5 and middle(seconds) >= normal * FACTOR and middle(seconds) - normal >= least:
        return f"比平时慢：{middle(seconds)} 秒，平时约 {normal} 秒"
    return None


def sessions(lines):
    """[[(seconds, MB)]] for each time the app was started."""
    out, last = [], None
    for line in lines:
        part = line.split("\t")
        if len(part) != 3 or not all(p.isdigit() for p in part):
            continue
        at, pid, mb = map(int, part)
        if pid != last:
            out.append([])
            last = pid
        out[-1].append((at, mb))
    return out


def report(lines):
    text = ["# 内存变化", "", "整轮测试里每 20 秒记一次。每次重开游戏算一段，只列 5 分钟以上的。", "",
            "| 开始时间（UTC） | 分钟 | 开始 MB | 最高 MB | 结束 MB | 判断 |", "|---|---|---|---|---|---|"]
    for s in sessions(lines):
        minutes = (s[-1][0] - s[0][0]) / 60
        if minutes < 5:
            continue
        third = len(s) // 3
        parts = [middle([m for _, m in s[i * third:(i + 1) * third]]) for i in range(3)]
        rises = parts[0] < parts[1] < parts[2] and parts[2] - parts[1] >= 100   # the first third is loading
        text.append(f"| {time.strftime('%H:%M:%S', time.gmtime(s[0][0]))} | {minutes:.0f} | {s[0][1]} | {max(m for _, m in s)} | {s[-1][1]} | "
                    + ("涨得多：对照 taps.log 看这段时间做了什么" if rises else "正常") + " |")
    return "\n".join(text) + "\n"


def main(argv=None):
    args = list(sys.argv[1:] if argv is None else argv)
    if args[:1] == ["watch"] and len(args) == 4 and args[2] == "--app-id" and re.fullmatch(r"[A-Za-z0-9._]+", args[3]):
        while True:
            now = memory(args[3])
            if now:
                with open(args[1], "a", encoding="utf-8") as f:
                    f.write(f"{int(time.time())}\t{now[0]}\t{now[1]}\n")
            time.sleep(20)
    elif args[:1] == ["report"] and len(args) == 3:
        lines = Path(args[1]).read_text(encoding="utf-8").splitlines() if Path(args[1]).is_file() else []
        Path(args[2]).write_text(report(lines), encoding="utf-8")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
