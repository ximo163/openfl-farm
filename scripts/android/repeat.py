"""Opens and closes the same windows dozens of times and checks that each one still answers. No model.
Usage: python3 scripts/android/repeat.py <dir> --app-id ID [--loops briefs/farm/loops.json] [--minutes 15]

Some faults only come with use: a flag that is never cleared, memory that is never given back, windows that
get slower. For every round it notes how long the window took to appear and to go. A window that no longer
opens is tried again, then another part of the game is, to tell a dead button from a dead game; the game's
own log is kept. Writes repeat.json, report.md and screenshots, and prints counts only (public log)."""
import argparse, json, re, statistics, subprocess, sys, time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import monkey  # noqa: E402
import perf  # noqa: E402

LOGIC_WIDTH, OPEN, WAIT = 1024, 0.05, 8
LEAST = 45   # the pale sheet behind a window changes every pixel by up to 38: that is not the window


def play_area(img):
    """(left edge, pixels per logical unit): a camera cutout leaves a black bar beside the game."""
    w, h = img.size
    row = [max(img.getpixel((x, y))[c] for y in range(h // 10, h, h // 10) for c in range(3)) for x in range(w)]
    left = next((x for x, v in enumerate(row) if v > 12), 0)
    right = next((w - x for x, v in enumerate(reversed(row)) if v > 12), w)
    return left, (right - left) / LOGIC_WIDTH


def close_points(how, size, box, w, h, left, k):
    """Where to tap to close a window: from its size (the game puts windows in the middle), then from what
    changed on the picture. size in logical units, box in shares of the screen."""
    mid, high = left + LOGIC_WIDTH / 2 * k, size[1] * k
    known = (mid - size[0] / 2 * k, h / 2 - high / 2, mid + size[0] / 2 * k, h / 2 + high / 2)
    seen = (box[0] * w, box[1] * h, box[2] * w, box[3] * h)
    if how == "x":
        return [(int(b[2] - 13 * k), int(b[1] + 14 * k)) for b in (known, seen)]
    return [(int((b[0] + b[2]) / 2 + 42 * k), int(b[3] - 30 * k)) for b in (known, seen)]


def memory(app):
    m = re.search(rb"TOTAL(?: PSS)?:?\s+(\d+)", monkey.adb("shell", "dumpsys", "meminfo", app))
    return int(m[1]) // 1024 if m else None


def parts(app):
    """Where the memory is, in MB: a leak in the program shows in another part than pictures kept by the graphics chip."""
    said = monkey.adb("shell", "dumpsys", "meminfo", app).decode("utf-8", "replace")
    return {k: int(m[1]) // 1024 for k in ("Java Heap", "Native Heap", "Graphics", "Private Other") for m in [re.search(k + r":\s+(\d+)", said)] if m}


class Loop:
    def __init__(self, phone, clock=time.monotonic, sleep=time.sleep):
        self.phone, self.clock, self.sleep = phone, clock, sleep

    def until(self, base, want_open, limit=WAIT):
        """Seconds until the picture is (or is no longer) different from base, and the box; None if never."""
        start = self.clock()
        while self.clock() - start < limit:
            at = self.clock() - start
            self.img, look = self.phone.look()
            share, box = monkey.changed(base, look, LEAST)
            if (share >= OPEN) == want_open:
                if want_open:            # let the window finish moving before its corners are used
                    self.sleep(0.8)
                    self.img, look = self.phone.look()
                    box = monkey.changed(base, look, LEAST)[1]
                return at, box
        return None, None

    def run(self, spec, how, end, out):
        r = {"name": spec["name"], "close": how, "rounds": 0, "openSeconds": [], "closeSeconds": [], "memoryMB": [], "memoryParts": [], "tapsLost": 0, "normal": spec.get("normal", {}), "stopped": None}
        self.phone.start()
        img, base = self.phone.look()
        w, h = img.size
        left, k = play_area(img)
        at = lambda p: (int(left + p[0] * k), int(p[1] * k))  # noqa: E731
        if spec.get("before"):
            self.phone.tap(*at(spec["before"]))
            seen = self.until(base, True)[0]
            if seen is None:             # once more: a tap that only works the second time is a finding, not the end
                r["tapsLost"] += 1
                self.phone.tap(*at(spec["before"]))
                seen = self.until(base, True)[0]
            if seen is None:
                r["stopped"] = "the window it needs did not open"
                return r
            self.sleep(3)
            _, base = self.phone.look()
        pid = self.phone.pid()
        r["memoryMB"].append(memory(self.phone.app))
        r["memoryParts"].append(parts(self.phone.app))
        for n in range(spec["times"]):
            if self.clock() > end:
                r["stopped"] = "out of time"
                break
            self.phone.tap(*at(spec["open"]))
            took, box = self.until(base, True)
            if took is None:
                self.phone.tap(*at(spec["open"]))
                took, box = self.until(base, True)
                r["tapsLost"] += took is not None
            if self.phone.pid() != pid or not self.phone.in_front():   # after a crash the process can stay for a while
                r["stopped"] = "the game ended"
                break
            if took is None:
                self.img.save(out / f"stuck-{len(list(out.glob('stuck-*.png'))) + 1}.png")
                self.phone.tap(*at([903, 33] if spec["open"] != [903, 33] else [839, 33]))
                alive = self.until(base, True)[0] is not None
                r["stopped"] = "no answer to this tap, the rest of the game works" if alive else "nothing answers any more"
                break
            if n == 0:
                self.img.save(out / f"open-{len(list(out.glob('open-*.png'))) + 1}.png")
            for point in close_points(how, spec["size"], box, w, h, left, k):
                self.phone.tap(*point)
                gone, _ = self.until(base, False)
                if gone is not None:
                    break
            if gone is None:
                self.img.save(out / f"stays-{len(list(out.glob('stays-*.png'))) + 1}.png")
                r["stopped"] = "the window did not close"
                break
            r["rounds"] += 1
            r["openSeconds"].append(round(took, 2))
            r["closeSeconds"].append(round(gone, 2))
            if r["rounds"] % 10 == 0:
                r["memoryMB"].append(memory(self.phone.app))
                r["memoryParts"].append(parts(self.phone.app))
        return r


def middle(values):
    return round(statistics.median(values), 2) if values else None


def wrong(r):
    """What the numbers of a loop say, by rules and not by eye: [text]."""
    more = perf.leak(r["memoryMB"])
    return ([f"内存一直涨：第 10 次之后每 10 次仍多占 {more} MB"] if more else []) + [
        f"{what}{said}" for what, key in (("打开", "openSeconds"), ("关闭", "closeSeconds"))
        for said in [perf.slower(r[key], r.get("normal", {}).get(key))] if said]


def report(results):
    words = {None: "做完", "out of time": "时间到，没做完", "the game ended": "**游戏退出了**",
             "no answer to this tap, the rest of the game works": "**点了没反应，但游戏其他部分正常**",
             "nothing answers any more": "**整个游戏都点不动了**", "the window did not close": "**窗口关不掉**",
             "the window it needs did not open": "要用的窗口没打开"}
    lines = ["# 反复开关测试", "", "模拟器比真手机慢，秒数只用来比较前后变化和两种关法，不代表真机。", "",
             "| 窗口 | 关闭方式 | 成功次数 | 结果 | 打开（前 5 次 → 后 5 次，秒） | 关闭（前 5 次 → 后 5 次，秒） | 内存（MB，每 10 次） | 点了没反应、再点才开 | 性能异常 |", "|---|---|---|---|---|---|---|---|---|"]
    for r in results:
        o, c = r["openSeconds"], r["closeSeconds"]
        lines.append(f"| {r['name']} | {'右上角 X' if r['close'] == 'x' else '下方取消'} | {r['rounds']} | {words[r['stopped']]} | "
                     f"{middle(o[:5])} → {middle(o[-5:])} | {middle(c[:5])} → {middle(c[-5:])} | {' → '.join(str(m) for m in r['memoryMB'])} | {r['tapsLost']} 次 | {'**' + '；'.join(wrong(r)) + '**' if wrong(r) else '无'} |")
    for r in results:
        if r.get("memoryParts") and perf.leak(r["memoryMB"]):
            lines += ["", f"{r['name']}（{r['close']}）内存去向，MB：", ""] + [
                f"- {k}：" + " → ".join(str(p.get(k)) for p in r["memoryParts"]) for k in r["memoryParts"][0]]
    return "\n".join(lines) + "\n"


def main(argv=None):
    p = argparse.ArgumentParser()
    p.add_argument("out")
    p.add_argument("--app-id", required=True)
    p.add_argument("--loops", default="briefs/farm/loops.json")
    p.add_argument("--minutes", type=float, default=15)
    a = p.parse_args(argv)
    if not re.fullmatch(r"[A-Za-z0-9._]+", a.app_id):
        sys.exit("bad app id")
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    todo = [(s, how) for s in json.loads(Path(a.loops).read_text(encoding="utf-8"))["loops"] for how in s["close"]]
    end, results = time.monotonic() + a.minutes * 60, []
    for i, (spec, how) in enumerate(todo):
        share = time.monotonic() + max(0, end - time.monotonic()) / (len(todo) - i)   # one slow window must not take all the time
        results.append(Loop(monkey.Phone(a.app_id)).run(spec, how, share, out))
        if results[-1]["stopped"] not in (None, "out of time"):   # what the game was doing when it stopped answering
            log = subprocess.run(["adb", "shell", f"run-as {a.app_id} sh -c 'tail -n 400 files/diag/session-*.log'"], capture_output=True, timeout=60).stdout
            (out / f"log-{i + 1}.txt").write_bytes(log)
    (out / "repeat.json").write_text(json.dumps(results, ensure_ascii=False, indent=1), encoding="utf-8")
    (out / "report.md").write_text(report(results), encoding="utf-8")
    bad = sum(r["stopped"] not in (None, "out of time") for r in results)
    print(f"repeat: {sum(r['rounds'] for r in results)} rounds in {len(results)} loops, {bad} stopped before the end, {sum(bool(wrong(r)) for r in results)} with abnormal speed or memory")


if __name__ == "__main__":
    main()
