"""Monkey test: taps places nobody chose and watches whether the game survives. No model.
Usage: python3 scripts/android/monkey.py <dir> --app-id ID [--minutes 10] [--seed N]

Android's own monkey taps blindly: once a window is open it covers the rest. The farm is one canvas, so the
only thing to go by is the picture. This one splits the main screen in cells and taps each once, in random
order. When a tap opens something, it taps at random inside, then the corner where the window's X is.
A crash is tried again: the same tap on a fresh start. Writes monkey.json, report.md and a screenshot per
crash with the tap marked, and prints counts only (public log)."""
import argparse, io, json, random, re, subprocess, sys, time
from time import sleep
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import farm_log  # noqa: E402

THUMB, CELL, INSIDE = (240, 108), 100, 4


def adb(*a, timeout=60):
    try:
        return subprocess.run(["adb", *a], capture_output=True, timeout=timeout).stdout
    except subprocess.TimeoutExpired:
        return b""


def cells(w, h, rnd, size=CELL):
    """The middle of every cell of the screen, in random order, moved a little inside its cell."""
    out = [(min(w - 2, x + size // 2 + rnd.randint(-size // 4, size // 4)), min(h - 2, y + size // 2 + rnd.randint(-size // 4, size // 4)))
           for y in range(0, h - size // 3, size) for x in range(0, w - size // 3, size)]
    rnd.shuffle(out)
    return out


def changed(a, b, least=24):
    """(share of the picture that differs, box around it as shares of width and height)."""
    from PIL import ImageChops
    mask = ImageChops.difference(a, b).point(lambda v: 255 if v > least else 0)
    share = mask.histogram()[255] / (THUMB[0] * THUMB[1])
    box = mask.getbbox() or (0, 0, 1, 1)
    return share, (box[0] / THUMB[0], box[1] / THUMB[1], box[2] / THUMB[0], box[3] / THUMB[1])


class Phone:
    def __init__(self, app):
        self.app, self.heard = app, []

    def look(self):
        from PIL import Image
        png = adb("exec-out", "screencap", "-p")
        img = Image.open(io.BytesIO(png[png.find(b"\x89PNG"):])).convert("RGB")
        return img, img.convert("L").resize(THUMB, Image.BILINEAR)

    def tap(self, x, y):
        adb("shell", "input", "tap", str(x), str(y))

    def pid(self):
        return adb("shell", "pidof", self.app).decode().strip()

    def in_front(self):
        return self.app.encode() in adb("shell", "dumpsys activity activities | grep -m1 -E 'topResumedActivity|mResumedActivity'")

    def start(self, wait=30):
        """A fresh start, until the picture stays the same twice (loaded) or the time is over."""
        self.heard += farm_log.heard(self.app)
        adb("shell", "am", "force-stop", self.app)
        adb("shell", "monkey", "-p", self.app, "-c", "android.intent.category.LAUNCHER", "1")
        time.sleep(12)
        end, last = time.monotonic() + wait, None
        while time.monotonic() < end:
            _, now = self.look()
            if last is not None and changed(last, now)[0] < 0.02:
                break
            last = now
            time.sleep(3)
        return self.pid()

    def system_log(self):
        """What Android says: which app is in front, and its record of native crashes, which the game cannot write itself."""
        sleep(4)   # the record is written while the process dies
        return (adb("shell", "dumpsys activity activities | grep -E -m3 'topResumedActivity|mResumedActivity|mFocusedApp'")
                + b"\n" + adb("logcat", "-d", "-b", "crash", "-t", "300") + b"\n---\n" + adb("logcat", "-d", "-t", "400")).decode("utf-8", "replace")

    def crash_log(self):
        return farm_log.crashes(self.app)


def run(phone, out, minutes, seed, pause=0.6, clock=time.monotonic, sleep=time.sleep):
    rnd, taps, found, left, starts = random.Random(seed), [], [], [], 0
    end = clock() + minutes * 60
    seen = {c["at"] for c in phone.crash_log()}   # by time: the game keeps its last 5 logs only
    pid = phone.start()
    phone.heard = []     # taps the game itself noted: a test whose taps never reach it proves nothing
    img, main_look = phone.look()
    w, h = img.size
    todo = cells(w, h, rnd)
    total = len(todo)

    def fresh():
        nonlocal pid, starts, img, main_look
        pid, starts = phone.start(), starts + 1
        img, main_look = phone.look()

    def step(x, y, where):
        """One tap. False when the game is gone: noted, and started again."""
        nonlocal img
        before = img
        phone.tap(x, y)
        taps.append((x, y, where))
        sleep(pause)
        alive = phone.pid()
        if alive == pid and phone.in_front():
            img, _ = phone.look()
            return True
        new = [c for c in phone.crash_log() if c["at"] not in seen]   # after a crash the process often stays for a while, with nothing on the screen
        if alive == pid and not new:      # something else is in front: a link, or the home screen
            said = phone.system_log()
            native = re.search(r"(signal \d+ \(SIG\w+\)[^\n]*|FATAL EXCEPTION[^\n]*)", said)
            (out / f"left-{len(left) + 1}.txt").write_text(said, encoding="utf-8")
            left.append((x, y, where))
            if native and phone.app in said:
                record(before, x, y, where, [{"at": "", "error": native[1].strip(), "stack": re.findall(r"#\d\d pc .*", said)[:12]}])
            fresh()
            return False
        seen.update(c["at"] for c in new)
        record(before, x, y, where, new)
        fresh()
        return False

    def record(before, x, y, where, new):
        from PIL import ImageDraw
        error = new[-1]["error"] if new else "the game ended and its log says nothing"
        stack = new[-1]["stack"][:12] if new else []
        for f in found:
            if f["error"] == error and f["stack"][:3] == stack[:3]:
                f["times"] += 1
                return
        n = len(found) + 1
        shot = before.copy()
        ImageDraw.Draw(shot).ellipse((x - 40, y - 40, x + 40, y + 40), outline=(255, 0, 0), width=8)
        shot.save(out / f"crash-{n}.png")
        crash = {"n": n, "x": x, "y": y, "where": where, "error": error, "stack": stack, "times": 1,
                 "again": None, "lastTaps": taps[-8:], "screenshot": f"crash-{n}.png"}
        found.append(crash)
        if where == "main":   # one tap from a fresh start is the shortest way to show it
            was = phone.start()
            phone.tap(x, y)
            sleep(3)
            crash["again"] = phone.pid() != was or not phone.in_front()
            seen.update(c["at"] for c in phone.crash_log())

    while todo and clock() < end:
        x, y = todo.pop()
        if any(f["where"] == "main" and abs(f["x"] - x) < CELL and abs(f["y"] - y) < CELL for f in found):
            continue          # known to crash here
        if not step(x, y, "main"):
            continue
        from PIL import Image
        now = img.convert("L").resize(THUMB, Image.BILINEAR)
        share, box = changed(main_look, now)
        if share < 0.06:
            main_look = now   # small changes are the farm living on
            continue
        for _ in range(INSIDE):
            if not step(int(w * rnd.uniform(box[0], box[2])), int(h * rnd.uniform(box[1], box[3])), "window"):
                break
        else:
            for dx, dy in ((0.012, 0.03), (0.02, 0.045)):   # the X, just inside the top right corner
                now = img.convert("L").resize(THUMB, Image.BILINEAR)
                share, box = changed(main_look, now)
                if share < 0.06 or not step(int(w * (box[2] - dx)), int(h * (box[1] + dy)), "close"):
                    break
            else:
                if changed(main_look, img.convert("L").resize(THUMB, Image.BILINEAR))[0] >= 0.06:
                    fresh()
    return {"seed": seed, "taps": len(taps), "cells": total, "cellsLeft": len(todo), "restarts": starts,
            "leftTheApp": left, "heard": phone.heard + farm_log.heard(phone.app), "tapped": taps, "crashes": found}


def report(r):
    lines = ["# 猴子测试", "", f"随机种子 {r['seed']}；点了 {r['taps']} 下，主画面 {r['cells']} 格中有 {r['cellsLeft']} 格没轮到；"
             f"重开游戏 {r['restarts']} 次，跳出游戏 {len(r['leftTheApp'])} 次{'：点了 ' + '、'.join(f'({x},{y})' for x, y, _ in r['leftTheApp']) if r['leftTheApp'] else ''}。",
             f"游戏自己的日志记到 {len(r['heard'])} 下点击，点中了什么见 clicks.txt。" + ("**不到一半：多数点击没有到达游戏，这份结果不能说明没有闪退。**" if len(r["heard"]) * 2 < r["taps"] else ""), "", f"## 闪退 {len(r['crashes'])} 种", ""]
    again = {True: "重开后只点这一下，又闪退了", False: "重开后只点这一下，没有闪退", None: "不是在主画面点的，没有单独重试"}
    for c in r["crashes"]:
        lines += [f"### {c['n']}. {c['error']}", "", f"- 位置：({c['x']}, {c['y']})，见 {c['screenshot']} 的红圈；出现 {c['times']} 次",
                  f"- 重现：{again[c['again']]}", f"- 之前的点击：{' → '.join(f'({x},{y})' for x, y, _ in c['lastTaps'])}", ""]
        lines += ["```", *c["stack"], "```", ""] if c["stack"] else []
    return "\n".join(lines) + "\n"


def main(argv=None):
    p = argparse.ArgumentParser()
    p.add_argument("out")
    p.add_argument("--app-id", required=True)
    p.add_argument("--minutes", type=float, default=10)
    p.add_argument("--seed", type=int, default=0)
    a = p.parse_args(argv)
    if not re.fullmatch(r"[A-Za-z0-9._]+", a.app_id):
        sys.exit("bad app id")
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    r = run(Phone(a.app_id), out, a.minutes, a.seed or random.randrange(1, 10**6))
    (out / "clicks.txt").write_text("\n".join(r["heard"]) + "\n", encoding="utf-8")
    (out / "monkey.json").write_text(json.dumps({k: v for k, v in r.items() if k != "heard"}, ensure_ascii=False, indent=1), encoding="utf-8")
    (out / "report.md").write_text(report(r), encoding="utf-8")
    print(f"monkey: {r['taps']} taps, {r['cells'] - r['cellsLeft']} of {r['cells']} cells, {len(r['heard'])} heard by the game, {len(r['crashes'])} different crashes, seed {r['seed']}")


if __name__ == "__main__":
    main()
