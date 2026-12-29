"""Crashes the game wrote in its own log (openfl-farm, src/shim/DiagLog.hx, debug builds).
On an uncaught error the game prints it and ends by itself: Android logs no crash, so logcat alone misses it."""
import re, subprocess

LINE = re.compile(r"^\[([^\]]+)\] \[ERROR\] \[crash\] (.*)$")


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


def crashes(app_id, adb="adb"):
    """The crashes in every session kept on the phone. Empty when the log cannot be read. Never raises."""
    if not re.fullmatch(r"[A-Za-z0-9._]+", app_id or ""):
        return []
    try:   # one argument: adb joins them for the phone's shell, which would lose the inner quotes
        done = subprocess.run([adb, "shell", f"run-as {app_id} sh -c 'cat files/diag/session-*.log'"], capture_output=True, timeout=30)
        return parse(done.stdout.decode("utf-8", "replace"))
    except (OSError, subprocess.TimeoutExpired):
        return []


def problems(found):
    """In the form scripts/progress.py keeps: one entry per crash, however often the log is read."""
    return [{"kind": "crash", "id": "farm-" + c["at"]} for c in found]
