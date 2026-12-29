"""Writes what this run of briefs/farm.md is about, so that nobody writes a brief by hand:
  briefs/farm/this-run.md  the feature areas and test methods of this run (they rotate), the requirements changed lately
  briefs/farm/open.md      the problems not fixed yet, read by the agent only before its report

Usage: python3 scripts/farm_brief.py --repo OWNER/REPO [--run N] [--focus "B,D"]
The issues come from `gh` (GH_TOKEN). The repo is public and the agent acts on what it reads, so only issues
opened by the repo's owner are used. No answer from GitHub: a warning, and the run goes on with the feature list."""
import argparse, datetime, json, re, subprocess
from pathlib import Path

FOLDER = Path("briefs/farm")
AREAS_PER_RUN, METHODS_PER_RUN, DAYS, MOST_CHANGED, MOST_CHARS = 3, 5, 14, 8, 1500
LABELS = {"source:owner", "source:test"}   # what a player would notice; not follow-ups or repairs of the pipeline
WANTED = ("现象", "要什么", "行为", "验收")   # not the causes, the code or the unit tests: they are for the builder


def areas(text):
    """{letter: title} of the "## A. title" headings."""
    return dict(re.findall(r"^## ([A-Z])\. (.+)$", text, re.M))


def methods(text):
    """{number: title} of the "## 1. title" headings of briefs/methods.md."""
    return {int(n): t for n, t in re.findall(r"^## (\d+)\. (.+)$", text, re.M)}


def turn(names, run, count):
    """The next `count` of the names in turn."""
    return [names[(run * count + i) % len(names)] for i in range(min(count, len(names)))]


def choose(all_areas, run, focus):
    """The areas asked for, else the next ones in turn: every area comes up once in a few runs."""
    asked = [a for a in re.findall(r"[A-Z]", focus.upper()) if a in all_areas]
    if asked:
        return list(dict.fromkeys(asked))
    return turn(sorted(all_areas), run, AREAS_PER_RUN)


def sections(body, wanted=WANTED):
    """The sections of an issue a player can check, without the rest."""
    parts = re.split(r"^## +", body.replace("\r\n", "\n"), flags=re.M)[1:]
    return "\n\n".join("**" + p.strip().replace("\n", "**\n", 1) for p in parts if p.startswith(wanted))


def cut(text, most):
    return text if len(text) <= most else text[:most].rsplit("\n", 1)[0] + "\n（后略）"


def issues(repo, *query):
    out = subprocess.run(["gh", "issue", "list", "-R", repo, "--author", repo.split("/")[0], "--limit", "150",
                          "--json", "number,title,body,closedAt,stateReason,labels", *query],
                         capture_output=True, check=True, timeout=60).stdout
    return [i for i in json.loads(out) if LABELS & {x["name"] for x in i["labels"]}]


def main(argv=None):
    p = argparse.ArgumentParser()
    p.add_argument("--repo", required=True)
    p.add_argument("--run", type=int, default=0)
    p.add_argument("--focus", default="")
    a = p.parse_args(argv)
    every = areas((FOLDER / "features.md").read_text(encoding="utf-8"))
    picked = choose(every, a.run, a.focus)
    try:
        since = (datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(days=DAYS)).strftime("%Y-%m-%dT%H:%M:%SZ")
        changed = [i for i in issues(a.repo, "--state", "closed") if i["stateReason"] == "COMPLETED" and i["closedAt"] >= since]
        changed = sorted(changed, key=lambda i: i["closedAt"], reverse=True)[:MOST_CHANGED]
        still = issues(a.repo, "--state", "open")
        note = "（最近没有）"
    except (subprocess.SubprocessError, OSError, ValueError) as e:
        print(f"::warning::farm_brief: no issues from GitHub ({type(e).__name__}): the run uses the feature list only")
        changed, still, note = [], [], "（这次没有取到）"
    text = ["# 这一轮测什么（自动生成）", "", "## 分到的功能区", ""]
    text += [f"- {k}. {every[k]}" for k in picked]
    ways = methods((FOLDER.parent / "methods.md").read_text(encoding="utf-8"))
    use = turn(sorted(ways), a.run, METHODS_PER_RUN)
    text += ["", "标准见 `briefs/farm/features.md` 对应的一节。", "", "## 点名要用的手法", ""]
    text += [f"- {n}. {ways[n]}" for n in use] + ["", "写法见 `briefs/methods.md`。别的手法觉得合适也用。", "", f"## 最近 {DAYS} 天改过的需求", ""]
    text += [f"### #{i['number']} {i['title']}\n\n{cut(sections(i['body']), MOST_CHARS)}\n" for i in changed] or [note]
    (FOLDER / "this-run.md").write_text("\n".join(text) + "\n", encoding="utf-8")
    text = ["# 还没修的问题（自动生成）", ""]
    text += [f"### #{i['number']} {i['title']}\n\n{cut(sections(i['body'], ('现象', '要什么')), 500)}\n" for i in still] or [note]
    (FOLDER / "open.md").write_text("\n".join(text) + "\n", encoding="utf-8")
    print(f"areas {', '.join(picked)} of {len(every)}; methods {', '.join(map(str, use))} of {len(ways)}; {len(changed)} changed lately, {len(still)} open")


if __name__ == "__main__":
    main()
