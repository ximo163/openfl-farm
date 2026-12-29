"""What the game says about itself in its own log (openfl-farm, src/shim/DiagLog.hx, debug builds).
Crashes: on an uncaught error the game prints it and ends by itself. Android logs no crash, so logcat alone misses it.
Taps: for every tap the game writes which control it hit. A picture cannot tell a dead button from a missed one; this can."""
import os, re, subprocess

LINE = re.compile(r"^\[([^\]]+)\] \[ERROR\] \[crash\] (.*)$")
CLICK = re.compile(r"\[gesture\] click (swallowed )?.*?chain=(.+?)\s*$")


def read(app_id, command):
    """Output of a shell command run as the game. Empty when it cannot be read. Never raises."""
    if not re.fullmatch(r"[A-Za-z0-9._]+", app_id or ""):
        return ""
    try:   # one argument: adb joins them for the phone's shell, which would lose the inner quotes
        done = subprocess.run([os.environ.get("ECR_REAL_ADB", "adb"), "shell", f"run-as {app_id} sh -c '{command}'"],
                              capture_output=True, timeout=30)
        return done.stdout.decode("utf-8", "replace").replace("\r", "")
    except (OSError, subprocess.TimeoutExpired):
        return ""


def parse(text):
    """[{"at", "error", "stack"}] of a log, oldest first."""
    found = []
    for line in text.replace("\r", "").splitlines():
        m = LINE.match(line)
        if not m:
            continue
        if m[2].startswith("Uncaught exception"):
            found.append({"at": m[1], "error": m[2], "stack": []})
        elif found:
            found[-1]["stack"].append(m[2].strip())
    return found


def crashes(app_id):
    """The crashes in every session kept on the phone."""
    return parse(read(app_id, "cat files/diag/session-*.log"))


def problems(found):
    """In the form scripts/progress.py keeps: one entry per crash, however often the log is read."""
    return [{"kind": "crash", "id": "farm-" + c["at"]} for c in found]


def recent(app_id):
    """The last lines of the last two sessions: two, as the game may have been started again in between."""
    return read(app_id, "for f in $(ls files/diag/session-*.log | tail -n 2); do tail -n 400 $f; done").splitlines()


def heard(app_id):
    """The lines of the taps and drags the game noted since it was last started."""
    return [x for x in read(app_id, "grep -h gesture $(ls files/diag/session-*.log | tail -n 1)").splitlines() if "[gesture] gesture down=" in x]


def keep(app_id, path):
    """Adds the taps the game noted to a file: the game keeps its last 5 logs only, and tests start it again and again."""
    try:
        old = set(open(path, encoding="utf-8").read().splitlines()) if os.path.exists(path) else set()
        new = [x for x in read(app_id, "grep -h gesture files/diag/session-*.log").splitlines() if x and x not in old]
        with open(path, "a", encoding="utf-8") as f:
            f.writelines(x + "\n" for x in new)
    except OSError:   # keeping notes must never stop a test
        pass
    keep_sessions(app_id, os.path.join(os.path.dirname(os.path.abspath(path)), "sessions"))


def keep_sessions(app_id, folder):
    """Copies the whole log of every session on the phone. A module that never loaded leaves no tap and no crash: only this tells why."""
    try:
        for name in re.findall(r"session-[\w.-]+\.log", read(app_id, "ls files/diag")):
            text = read(app_id, f"cat files/diag/{name}")
            if text:   # the running session grows: the last copy is the longest
                os.makedirs(folder, exist_ok=True)
                with open(os.path.join(folder, name), "w", encoding="utf-8") as f:
                    f.write(text)
    except OSError:   # keeping notes must never stop a test
        pass


def after(before, now):
    """The lines of now that came after those of before."""
    known = set(before[-400:])   # each line starts with its time to the millisecond
    return [line for line in now if line not in known]


def hits(lines):
    """[what each tap hit], in order: the last names of the chain, from the window down to the control."""
    out = []
    for line in lines:
        m = CLICK.search(line)
        if m:
            chain = [p for p in m[2].split("/") if p]
            out.append(" > ".join(chain[-5:]) + (" (long press: the game ignored the tap)" if m[1] else ""))
    return out


def tell(app_id, before, count):
    """What to print after count taps, so that a missed tap is never reported as a dead button."""
    lines = after(before, recent(app_id))
    found = hits(lines)
    said = [f"tap {i + 1} hit: {h}" for i, h in enumerate(found)]
    if len(found) < count:
        said.append(f"the game noted {len(found)} of {count} taps: " + ("it saw none of them" if not found else "the others did not reach it")
                    + " (outside the game's picture, while it was busy, or moved like a drag)")
    return said
