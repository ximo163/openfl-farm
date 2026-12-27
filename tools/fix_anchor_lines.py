#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""锚注释行号机械对账（issue #403，一次性工具，容器内可跑，先例 FrameScriptAudit）。

src/*.hx 里的 `// X.as:N-M` 反编译锚注释存在系统性行号失准（#377 判定：
Pasture.hx、Master2.hx 为重灾区；根因是 legacy/decompiled 只提交过一次、
初写锚是目测行号，漂移是静态的。全仓机械普查实数：Pasture.hx 27 处函数
域锚 20 漂、Master2.hx 46 处 35 漂；全 src/ 11325 处 `.as:N` 引用中行首
函数域锚 5114，verified-only 重写 987、本就对 3800、差集 327）。本工具
按「行首锚 + 紧随函数签名」到反编译原文对账，verified-only 重写：

  1. 锚必须是行首 `// X.as:N-M` 区间形（单号 N 形不动——单号可能指向函数
     体内某行而非函数域）；锚与函数签名之间不得再出现别的行首锚（连锚
     歧义，两锚都记差集不动）；
  2. 锚类名须等于本 .hx 类名（大小写不敏感——help0316_fla/Page5_1.hx 对
     page5_1.as 先例）；跨类引用（shim 里指 Debug.as 之类）语义不是「本
     函数的原版域」，一律不动；
  3. .as 按 legacy/decompiled/*/scripts/<本文件包路径>/<锚名>.as 解析；
     多根并存（299 个路径跨根重复）时各根算出的区间必须一致，不一致不动；
  4. 函数名到 .as 里须唯一命中（Haxe `new` → 类名、`get_x`/`set_x` →
     `get x`/`set x`；类名取解析到的 .as 文件名——FFDec 文件名即类名），
     按 FFDec 版式（签名行下一行同缩进 `{`、同缩级独行 `}` 收尾）取
     签名行..闭括号行为真实区间；
  5. 真实区间与锚相等 → 记「本就对」不动；不等 → 只重写区间数字，锚后
     散文注逐字节保留。宁可少修不可修错：任何一步对不上就进差集不动。

差集报告（src/ 全量 .as:N 引用的去向 + 每类未修原因计数）打 stdout，贴
PR 说明；不产出入库文件（FrameScriptAudit 同例）。默认 dry-run，--write
落盘；重跑幂等（全量变「本就对」）。

用法：
  python3 tools/fix_anchor_lines.py                          # 全 src/ 普查（dry-run）
  python3 tools/fix_anchor_lines.py --write                  # 落盘重写
  python3 tools/fix_anchor_lines.py --hx src/module/Pasture.hx   # 单文件逐锚明细
  python3 tools/fix_anchor_lines.py --verbose                # 逐锚明细（全量）

区间语义依据（#377/issue #403 给的实锚）：锚 = .as 里该函数签名行..配对
闭括号行，如 changeCursor 锚 :304-307 实为 301-304、findLoginFrom 锚
:539-550 实为 519-530。
"""

import argparse
import os
import re
import sys
from collections import Counter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src")
DEC = os.path.join(ROOT, "legacy", "decompiled")

# 行首锚：`// X.as:N` / `// X.as:N-M`（rest 含锚后散文注，重写时逐字节保留）
ANCHOR = re.compile(
    r"^(?P<pre>\s*//\s*)(?P<name>[A-Za-z0-9_$]+)\.as:"
    r"(?P<n>\d+)(?:-(?P<m>\d+))?(?P<rest>.*)$"
)
# 普查口径的引用：任意位置的 `X.as:N`（含行中/散文/块注释内）
REF = re.compile(r"[A-Za-z0-9_$]+\.as:\d+")
# Haxe 函数签名（锚的「函数域」判定用）
FUNC_SIG = re.compile(
    r"^\s*(?:(?:public|private|protected|internal|static|override|final"
    r"|inline|extern|dynamic|macro)\s+)*function\s+"
    r"(?P<name>[A-Za-z0-9_]+)\s*(?:<[^>]*>)?\s*\("
)

SKIP_ORDER = [
    "single",
    "chained",
    "crossclass",
    "as-missing",
    "root-conflict",
    "fn-not-found",
    "fn-ambiguous",
    "as-anomaly",
]
SKIP_LABEL = {
    "single": "单号形锚（无区间，可能指函数体内某行）",
    "chained": "连锚（锚后紧跟另一行首锚，归属歧义）",
    "crossclass": "跨类引用（锚类 ≠ 本文件类，非本函数域）",
    "as-missing": ".as 未解析（包路径下无此文件）",
    "root-conflict": "多根并存且区间不一致",
    "fn-not-found": ".as 内无同名函数",
    "fn-ambiguous": ".as 内同名函数多处",
    "as-anomaly": ".as 版式异常（接口无体等，取不到区间）",
    "nonfunc": "非函数域锚（字段/类级/元数据/条件编译等）",
}


def scripts_dirs():
    out = []
    for d in sorted(os.listdir(DEC)):
        s = os.path.join(DEC, d, "scripts")
        if os.path.isdir(s):
            out.append(s)
    return out


def block_states(lines):
    """每行起始时是否处于 /* */ 块注释内。块注释里的 `// X.as:N` 不是锚。"""
    in_block = False
    states = []
    for ln in lines:
        states.append(in_block)
        if in_block:
            if "*/" in ln:
                in_block = False
        else:
            ib = ln.find("/*")
            il = ln.find("//")
            if ib != -1 and (il == -1 or ib < il):
                if ln.find("*/", ib + 2) == -1:
                    in_block = True
    return states


class AsResolver:
    """包路径 + 锚名 → 候选 .as 全路径；span 求值带缓存。

    索引按「全小写相对路径」建：src 与反编译包路径存在整段大小写差（如
    mc/view/farm/research ↔ …/Research、wild/com/shell ↔ wild/com/Shell，
    src 包名以 .hx 为准、FFDec 目录名以 swf 内包名为准），逐段不区分大小写
    才能对上；大小写撞名（两真实文件小写后同键）会一并进候选，区间不一致
    自然落 root-conflict 差集，不会修错。"""

    def __init__(self):
        self._index = {}  # lower(relpath) -> [abs path]
        for s in scripts_dirs():
            for dirpath, _, files in os.walk(s):
                for f in sorted(files):
                    if not f.endswith(".as"):
                        continue
                    ap = os.path.join(dirpath, f)
                    rel = os.path.relpath(ap, s)
                    self._index.setdefault(rel.lower(), []).append(ap)
        self._span_cache = {}
        self._lines_cache = {}

    def resolve(self, pkg_dir, name):
        key = (pkg_dir + "/" if pkg_dir else "") + name + ".as"
        return self._index.get(key.lower(), [])

    def _lines(self, path):
        if path not in self._lines_cache:
            try:
                with open(path, "rb") as fh:
                    text = fh.read().decode("utf-8", errors="replace")
            except OSError:
                text = ""
            self._lines_cache[path] = [ln.rstrip("\r") for ln in text.split("\n")]
        return self._lines_cache[path]

    def span(self, path, hx_name):
        """Haxe 函数名 → 该 .as 里的 (签名行, 闭括号行)（1 基）。
        返回 ('ok', (s, e)) 或 ('fn-not-found'|'fn-ambiguous'|'as-anomaly', None)。"""
        key = (path, hx_name)
        if key in self._span_cache:
            return self._span_cache[key]
        lines = self._lines(path)
        cls = os.path.basename(path)[:-3]
        if hx_name == "new":
            target = cls
        elif hx_name.startswith("get_"):
            target = r"get\s+" + re.escape(hx_name[4:])
        elif hx_name.startswith("set_"):
            target = r"set\s+" + re.escape(hx_name[4:])
        else:
            target = re.escape(hx_name)
        pat = re.compile(
            r"^(?P<ind>\s*)(?:(?:public|private|protected|internal|static"
            r"|override|final)\s+)*function\s+" + target + r"\s*\("
        )
        hits = []
        for i, ln in enumerate(lines):
            m = pat.match(ln)
            if m:
                hits.append((i, m))
        result = ("fn-not-found", None)
        if len(hits) > 1:
            result = ("fn-ambiguous", None)
        elif len(hits) == 1:
            i, m = hits[0]
            ind = m.group("ind")
            if i + 1 < len(lines) and lines[i + 1] == ind + "{":
                for j in range(i + 2, len(lines)):
                    if lines[j] == ind + "}":
                        result = ("ok", (i + 1, j + 1))
                        break
            if result[0] != "ok":
                result = ("as-anomaly", None)
        self._span_cache[key] = result
        return result


def forward_target(lines, i):
    """锚行 i 之后的「域」：(kind, 数据)。kind ∈ func/chained/nonfunc/no-next。"""
    j = i + 1
    while j < len(lines):
        ln = lines[j]
        t = ln.strip()
        if t == "":
            j += 1
            continue
        ls = ln.lstrip()
        if ls.startswith("//"):
            if ANCHOR.match(ln):
                return ("chained", j)
            j += 1
            continue
        if ls.startswith("@"):
            j += 1
            continue
        m = FUNC_SIG.match(ln)
        if m:
            return ("func", m.group("name"))
        return ("nonfunc", t)
    return ("no-next", None)


def process_file(path, rel, resolver, do_write, out_lines):
    with open(path, "rb") as fh:
        text = fh.read().decode("utf-8", errors="surrogateescape")
    lines = text.split("\n")
    states = block_states(lines)
    pkg_dir = os.path.dirname(rel)
    cls = os.path.basename(rel)[:-3]
    counts = Counter()
    rewrites = []  # (锚行号(1基), 旧区间, 新区间, 函数名)
    skips = []  # (锚行号(1基), 原因, 旧区间, 函数名或下一行)
    new_lines = None

    for i, ln in enumerate(lines):
        nrefs = len(REF.findall(ln))
        if nrefs == 0:
            continue
        m = ANCHOR.match(ln)
        if states[i] or m is None:
            counts["midline"] += nrefs
            continue
        counts["midline"] += nrefs - 1  # 行里除锚自身外的引用（散文注里再引）
        counts["anchor"] += 1
        name = m.group("name")
        n, mm = int(m.group("n")), m.group("m")
        span_txt = f"{n}" if mm is None else f"{n}-{mm}"
        kind, data = forward_target(lines, i)
        if kind == "chained":
            counts["chained"] += 1
            skips.append((i + 1, "chained", span_txt, ""))
            continue
        if kind != "func":
            counts["nonfunc"] += 1
            skips.append((i + 1, "nonfunc", span_txt, data if kind == "nonfunc" else ""))
            continue
        counts["funcdomain"] += 1
        hx_name = data
        if mm is None:
            # 单号锚可能指向函数体内某行而非函数域，区间语义不明——不修
            counts["single"] += 1
            skips.append((i + 1, "single", span_txt, hx_name))
            continue
        if name.lower() != cls.lower():
            counts["crossclass"] += 1
            skips.append((i + 1, "crossclass", span_txt, hx_name))
            continue
        candidates = resolver.resolve(pkg_dir, name)
        if not candidates:
            counts["as-missing"] += 1
            skips.append((i + 1, "as-missing", span_txt, hx_name))
            continue
        statuses = [resolver.span(p, hx_name) for p in candidates]
        oks = [st for st in statuses if st[0] == "ok"]
        if len(oks) != len(statuses):
            # 有根能算、有根不能算（同名函数存在性都不一致）→ 多根冲突
            if oks:
                reason = "root-conflict"
            else:
                reasons = [st[0] for st in statuses]
                reason = max(set(reasons), key=reasons.count)
            counts[reason] += 1
            skips.append((i + 1, reason, span_txt, hx_name))
            continue
        spans = {st[1] for st in statuses}
        if len(spans) != 1:
            counts["root-conflict"] += 1
            skips.append((i + 1, "root-conflict", span_txt, hx_name))
            continue
        s, e = spans.pop()
        if (s, e) == (n, int(mm)):
            counts["correct"] += 1
            continue
        new_ln = m.group("pre") + name + ".as:" + f"{s}-{e}" + m.group("rest")
        counts["rewritten"] += 1
        rewrites.append((i + 1, span_txt, f"{s}-{e}", hx_name))
        if new_lines is None:
            new_lines = list(lines)
        new_lines[i] = new_ln

    if new_lines is not None and do_write:
        with open(path, "wb") as fh:
            fh.write("\n".join(new_lines).encode("utf-8", errors="surrogateescape"))

    if out_lines is not None:
        for (no, old, new, fn) in rewrites:
            out_lines.append(f"  {rel}:{no}  {old} → {new}  ({fn})")
        for (no, why, span_txt, fn) in skips:
            label = SKIP_LABEL.get(why, why)
            extra = f"  {fn}" if fn else ""
            out_lines.append(f"  {rel}:{no}  未修[{label}] {span_txt}{extra}")
    return counts


def main():
    ap = argparse.ArgumentParser(description="src 锚注释行号对反编译原文机械对账（issue #403）")
    ap.add_argument("--write", action="store_true", help="落盘重写（默认 dry-run）")
    ap.add_argument("--hx", action="append", default=[], help="只对账指定 .hx（可重复；逐锚明细）")
    ap.add_argument("--verbose", action="store_true", help="逐锚明细（全量）")
    args = ap.parse_args()

    if not os.path.isdir(SRC):
        sys.exit(f"!! 找不到 src/：{SRC}")
    resolver = AsResolver()

    def rel_to_src(p):
        ap = os.path.abspath(p)
        rp = os.path.relpath(ap, SRC)
        if rp.startswith(".." + os.sep) or rp == "..":
            sys.exit(f"!! 文件不在 src/ 下：{p}")
        return rp

    hx_files = []
    if args.hx:
        for p in args.hx:
            if not os.path.isfile(p):
                sys.exit(f"!! 文件不存在：{p}")
            hx_files.append(rel_to_src(p))
    else:
        for dirpath, _, files in os.walk(SRC):
            for f in sorted(files):
                if f.endswith(".hx"):
                    rel = os.path.relpath(os.path.join(dirpath, f), SRC)
                    hx_files.append(rel)

    total = Counter()
    per_file = []  # (rel, counts)
    detail = []
    for rel in hx_files:
        path = os.path.join(SRC, rel)
        c = process_file(path, rel, resolver, args.write, detail if (args.hx or args.verbose) else None)
        total.update(c)
        per_file.append((rel, c))

    mode = "落盘重写" if args.write else "dry-run（--write 才落盘）"
    print(f"== issue #403 锚对账普查（{mode}）==")
    print(f".as:N 形引用总数：{total['midline'] + total['anchor']}")
    print(f"  行中/散文/块注释引用：{total['midline']}")
    print(f"  行首锚：{total['anchor']}")
    print(f"    连锚（后跟行首锚，归属歧义）：{total['chained']}")
    print(f"    非函数域锚（字段/类级/条件编译域）：{total['nonfunc']}")
    print(f"    函数域锚：{total['funcdomain']}")
    print(f"      重写（区间失准修正）：{total['rewritten']}")
    print(f"      本就对（区间与原文一致）：{total['correct']}")
    for why in SKIP_ORDER:
        # chained 是行首锚级分类（已在上文单列），其余都是函数域锚的未修原因
        if total[why] and why != "chained":
            print(f"      未修·{SKIP_LABEL[why]}：{total[why]}")

    nfiles = sum(1 for _, c in per_file if c["rewritten"])
    print(f"重写分布：{nfiles} 个 .hx 文件")
    for rel, c in per_file:
        if c["rewritten"] or any(c[w] for w in SKIP_ORDER if w not in ("single", "crossclass", "as-missing", "nonfunc")):
            bits = [f"重写 {c['rewritten']}"] if c["rewritten"] else []
            bits += [f"{SKIP_LABEL[w]} {c[w]}" for w in SKIP_ORDER if c[w] and w not in ("single", "crossclass", "as-missing")]
            print(f"  {rel}：" + "、".join(bits))

    if detail:
        print("== 逐锚明细 ==")
        for ln in detail:
            print(ln)

    if args.write and total["rewritten"]:
        print("已落盘。复查建议：重跑本脚本（无参 dry-run）应全量「本就对」。")
    sys.exit(0)


if __name__ == "__main__":
    main()
