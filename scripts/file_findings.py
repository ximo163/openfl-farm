"""Opens issues for the findings the judge confirmed (briefs/judge.md). No model.
Usage: python3 scripts/file_findings.py <results/<persona>> --repo OWNER/REPO --mode off|open|ready --run-url URL

mode off (the default): nothing is opened, only counted. open: issues with the label source:test, for a person to
look at. ready: agent:ready too, so that whatever takes issues on this repo starts on them. At most 3 a run,
the most severe first; a title that is already open is not opened twice. Prints numbers only (public log)."""
import argparse, json, re, subprocess, sys
from pathlib import Path

MOST, SEVERITY = 3, ("crash", "stuck", "major", "minor")
LABEL = ("source:test", "0e8a16", "自动测试发现并核实的问题")
NEEDED = ("## 现象", "## 原因", "## 要做什么", "## 验收")


def readable(text):
    """The issues that can be used, most severe first. A model wrote the file: nothing in it is taken for granted."""
    try:
        found = json.loads(text)
    except ValueError:
        return []
    good = []
    for i in found if isinstance(found, list) else []:
        if not isinstance(i, dict) or not all(isinstance(i.get(k), str) for k in ("title", "body", "severity")):
            continue
        title = " ".join(i["title"].split())
        if i["severity"] in SEVERITY and 6 <= len(title) <= 120 and all(h in i["body"] for h in NEEDED):
            good.append({"title": title, "severity": i["severity"], "body": i["body"][:12000]})
    return sorted(good, key=lambda i: SEVERITY.index(i["severity"]))


def quiet(text):
    """No @name reaches a person, and no line starts a task of its own (依赖 #1, Closes #1)."""
    text = re.sub(r"(?<![\w`])@(?=[A-Za-z0-9])", "@\u200b", text)
    return re.sub(r"(?im)^(\s*)(依赖|depends on|close[sd]?|fix(?:e[sd])?|resolve[sd]?)(?=\s+#?\S)", "\\1- \\2", text)


def same(title):
    return re.sub(r"[\W_]+", "", title).lower()


def gh(*a):
    return subprocess.run(["gh", *a], capture_output=True, check=True, timeout=60, text=True, encoding="utf-8").stdout


def main(argv=None):
    p = argparse.ArgumentParser()
    p.add_argument("results")
    p.add_argument("--repo", required=True)
    p.add_argument("--mode", default="off")
    p.add_argument("--run-url", default="")
    a = p.parse_args(argv)
    file = Path(a.results) / "judge/issues.json"
    issues = readable(file.read_text(encoding="utf-8")) if file.is_file() else []
    if a.mode not in ("open", "ready"):
        print(f"findings: {len(issues)} confirmed, none opened (FILE_ISSUES is off)")
        return
    taken = {same(i["title"]) for i in json.loads(gh("issue", "list", "-R", a.repo, "--state", "open", "--limit", "200", "--json", "title"))}
    if not [x for x in json.loads(gh("label", "list", "-R", a.repo, "--search", LABEL[0], "--json", "name")) if x["name"] == LABEL[0]]:
        gh("label", "create", LABEL[0], "-R", a.repo, "--color", LABEL[1], "--description", LABEL[2])
    opened = 0
    for i in issues:
        if opened == MOST or same(i["title"]) in taken:
            continue
        body = quiet(i["body"]) + f"\n\n---\n自动测试发现、核实后提出：{a.run_url}（截图和录像在加密结果里）。\n"
        url = gh("issue", "create", "-R", a.repo, "--title", quiet(i["title"]), "--label", LABEL[0], "--body", body).strip()
        if a.mode == "ready":   # the label that starts the work comes last, on an issue that is complete
            gh("issue", "edit", url, "--add-label", "agent:ready")
        taken.add(same(i["title"]))
        opened += 1
    print(f"findings: {len(issues)} confirmed, {opened} opened")


if __name__ == "__main__":
    main()
