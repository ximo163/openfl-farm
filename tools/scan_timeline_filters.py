# -*- coding: utf-8 -*-
"""时间轴滤镜全资产普查扫描（issue #408，TimelineFilters 类头 census 节
提取配方的机器化——配方写实前两轮是手写脚本各扫各的，196/11441 与
194/11422 两数对不上号的根因）。

配方（src/shim/TimelineFilters.hx 类头「census」节逐字对应）：
export/html5/obj/libraries/<lib>.zip 的 data.json，逐符号（char id 在
symbols[].id，数组下标不是）frames[].objects[] 里 filters 非空者各记一条
(library, symbolId, symbol=className 无则 "", child=对象 name 无则 "",
filters=decodeFilter 逐条)。

为什么有两条口径要分开数（2026-12-25 两轮手扫差 2 库 19 行的谜底，
本工具固化后不再靠人脑对）：haxelib swf 3.4.0 AnimateLibraryExporter
serializeFilters 只序列化 Blur/ColorMatrix/DropShadow/Glow 四型
（AnimateLibraryExporter.hx:1385 的 switch 没有别的 case），原版素材带
Bevel/GradientGlow/GradientBevel（swf/filters/ 有解析类）时被静默丢弃，
hasFilterList 的 PlaceObject 落成 data.json 的 "filters": []。于是：
  * 严口径（filters 数组非空、decodeFilter 有产出）= 运行时真能看见的
    滤镜行（AnimateLibrary.__parseFilters :580 对空数组产出 []，无滤镜），
    census()/介入机制的语义面；
  * 宽口径（filters 键在场，含空数组）= 素材里「带过滤镜列表」的全部
    摆放，多出的行是「原版有滤镜、openfl 侧被丢型」的忠实度事实面。
两条都是真数，差集就是被导出器丢型的摆放面——本扫描把两条口径都数、
差集逐库点名，杜绝静默改数。

Button 符号的 downState/overState/hitState 各自带 frames（addButton
processRecords 走同一 serializeFilters），不在配方「逐符号 frames」的
字面范围内——单独桶计数并报告（2026-12-26 实扫 40 行，其中 strength≥10
9 枚；运行时经 AnimateButtonSymbol 照样应用、census 面看不见，把 census
扩到按钮态属裁决型改动须立项，见 timeline-filters-census.md「边界」）。

用法（仓库根目录，obj/libraries 需已转换——tools/microbuild.py
--convert-only）：
  python3 tools/scan_timeline_filters.py            # 汇总 + 六库对账
  python3 tools/scan_timeline_filters.py --md      # 逐库一行 markdown 表
  python3 tools/scan_timeline_filters.py --detail out.jsonl   # 全行明细
  python3 tools/scan_timeline_filters.py --obj-dir <dir>       # 非默认产物目录

退出码：0 全量扫完；1 有 zip 缺失/损坏、data.json 不可解析、或六库面
与 TimelineFilters.census() 对账不一致（对不上就响亮红，不许静默改数）。
"""
import argparse
import json
import os
import re
import sys
import zipfile

sys.stdout.reconfigure(encoding="utf-8")

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIBRARIES_XML = os.path.join(REPO, "libraries.xml")
TIMELINE_FILTERS_HX = os.path.join(REPO, "src", "shim", "TimelineFilters.hx")

# census() 钉死的主界面常驻六库（类头「census」节）
CENSUS_LIBS = ["farmui1_v_42", "farmui_full_v_40", "farmui2_v_58",
               "lite_ui_v_0", "commonui_v_12", "water_ui_v_0"]

# 滤镜型号 → 名（编码唯一来源 AnimateLibrary.__parseFilters 的 switch；
# 其余型号 decodeFilter 不产出，这里同样记 unknown）
TYPE_NAMES = {0: "Blur", 1: "ColorMatrix", 2: "DropShadow", 3: "Glow"}


def parse_libraries_xml(path):
    """libraries.xml → 有序 (id, path) 列表。消费面按精确 id 取件、不 glob
    （tools/microbuild.py 头注同约定）。"""
    txt = open(path, encoding="utf-8").read()
    txt = re.sub(r"<!--.*?-->", "", txt, flags=re.S)
    libs = re.findall(r'<library\s+path="([^"]+)"\s+id="([^"]+)"', txt)
    if not libs:
        raise SystemExit(f"libraries.xml 里没有 <library> 声明：{path}")
    return [(lid, p) for p, lid in libs]


def decode_filter(entry):
    """data.json 单条滤镜数组的解码（TimelineFilters.decodeFilter 同口径：
    null/空/未知型号 → None）。返回 (型名, 参数元组) 或 None。"""
    if not isinstance(entry, list) or len(entry) == 0:
        return None
    t = entry[0]
    if t == 0:
        return ("Blur", tuple(entry[1:4]))
    if t == 1:
        return ("ColorMatrix", (tuple(entry[1]),))
    if t == 2:
        return ("DropShadow", tuple(entry[1:12]))
    if t == 3:
        return ("Glow", tuple(entry[1:9]))
    return (f"unknown{t}", tuple(entry[1:]))


def iter_object_rows(data):
    """一个 data.json 的行迭代：符号表序 × 帧序 × 帧对象序（配方原序，
    census()「不排序」约定的机器面）。产出 dict：
      symbolId/symbol/child/bucket(null|empty|real)/filters(解码后，保序保长
      ——real 桶里 decodeFilter 为 None 的位置记 None)。
    按钮状态帧不在「逐符号 frames」字面内，不走本迭代（见模块头注）。"""
    for sym in data.get("symbols") or []:
        sid = sym.get("id")
        cls = sym.get("className") or ""
        for frame in sym.get("frames") or []:
            for obj in frame.get("objects") or []:
                if "filters" not in obj:
                    continue
                raw = obj["filters"]
                if raw is None:
                    bucket, decoded = "null", []
                elif isinstance(raw, list) and len(raw) > 0:
                    decoded = [decode_filter(e) for e in raw]
                    # 严口径行 = 数组非空且至少一条可解码；全 None 行按
                    # 「键在场、无产出」归 empty 桶（2026-12-25 实扫无此形态，
                    # 出现即数出来点名，不并入 real）
                    bucket = "real" if any(d for d in decoded) else "empty"
                else:
                    bucket, decoded = "empty", []
                yield {
                    "symbolId": sid,
                    "symbol": cls,
                    "child": obj.get("name") or "",
                    "bucket": bucket,
                    "filters": decoded,
                }


def scan(obj_dir, libs, detail_out=None):
    """全量扫。返回 (rows, per_lib, problems)。rows 只含宽口径行
    （filters 键在场），bucket 字段区分 null/empty/real——严口径 =
    bucket == "real" 的子集。"""
    rows = []
    per_lib = {}   # id -> {"null": n, "empty": n, "real": n, "button": n,
                   #           "button_decoded": n, "button_strong": n}
    problems = []
    detail = open(detail_out, "w", encoding="utf-8") if detail_out else None
    for lid, _path in libs:
        zpath = os.path.join(obj_dir, f"{lid}.zip")
        stats = {"null": 0, "empty": 0, "real": 0, "button": 0,
                 "button_decoded": 0, "button_strong": 0}
        per_lib[lid] = stats
        if not os.path.exists(zpath):
            problems.append(f"{lid}：zip 缺失（先跑 tools/microbuild.py --convert-only）")
            continue
        try:
            with zipfile.ZipFile(zpath) as zf:
                data = json.loads(zf.read("data.json").decode("utf-8"))
        except Exception as e:  # noqa: BLE001——坏件点名为主
            problems.append(f"{lid}：zip/data.json 不可读：{e}")
            continue
        if not isinstance(data, dict):
            problems.append(f"{lid}：data.json 非对象")
            continue
        for row in iter_object_rows(data):
            stats[row["bucket"]] += 1
            rec = {"library": lid, **row}
            rows.append(rec)
            if detail:
                detail.write(json.dumps(rec, ensure_ascii=False) + "\n")
        # 按钮状态帧单独桶（不在配方的 frames 字面内；非 0 须先扩配方）
        for sym in data.get("symbols") or []:
            for state in ("downState", "overState", "hitState"):
                for frame in (sym.get(state) or {}).get("frames") or []:
                    for obj in frame.get("objects") or []:
                        if "filters" in obj and obj["filters"]:
                            stats["button"] += 1
                            for e in obj["filters"]:
                                d = decode_filter(e)
                                if d is None:
                                    continue
                                stats["button_decoded"] += 1
                                if (d[0] == "Glow" and d[1][4] >= 10) or \
                                        (d[0] == "DropShadow" and d[1][6] >= 10):
                                    stats["button_strong"] += 1
    if detail:
        detail.close()
    return rows, per_lib, problems


# ---------- census() 对账：解析 TimelineFilters.hx 的登记行 ----------

_CENSUS_ROW_RE = re.compile(
    r'\{library:\s*"([^"]+)",\s*symbolId:\s*(\d+),\s*symbol:\s*"([^"]*)",'
    r'\s*child:\s*"([^"]*)",\s*filters:\s*\[(.*?)\]\}', re.S)
_CENSUS_FILTER_RE = re.compile(r"TimelineFilter\.(\w+)\(([^()]*)\)")


def parse_census_source(path):
    """src/shim/TimelineFilters.hx census() 的行 → dict 列表（与扫描行同构，
    filters 为 (型名, 参数元组)；型名去 Filter 后缀对齐 decode_filter 的
    TYPE_NAMES）。census() 无 ColorMatrix 行（矩阵参数带方括号会破坏
    FILTER 正则）——出现即响亮红，让人改这里。"""
    txt = open(path, encoding="utf-8").read()
    m = re.search(r"public static function census\(\).*?return\s*\[", txt, re.S)
    if not m:
        raise SystemExit(f"census() 函数体没找到：{path}")
    body = txt[m.end():txt.index("\t\t];", m.end())]
    out = []
    for rm in _CENSUS_ROW_RE.finditer(body):
        filters = []
        for fm in _CENSUS_FILTER_RE.finditer(rm.group(5)):
            name = fm.group(1)
            if name == "ColorMatrixFilter":
                raise SystemExit("census() 出现 ColorMatrix 行——本解析器不"
                                 "支持矩阵参数，先修 parse_census_source")
            args = []
            for a in fm.group(2).split(","):
                a = a.strip()
                if a == "true" or a == "false":
                    args.append(a == "true")
                elif "." in a or "e" in a.lower():
                    args.append(float(a))
                else:
                    args.append(int(a))
            filters.append((name[:-6] if name.endswith("Filter") else name,
                            tuple(args)))
        out.append({
            "library": rm.group(1),
            "symbolId": int(rm.group(2)),
            "symbol": rm.group(3),
            "child": rm.group(4),
            "filters": filters,
        })
    if not out:
        raise SystemExit(f"census() 登记行一行都没解析到：{path}")
    return out


def fmt_num(v):
    """族键里的数值：整数落整数、浮点走最短往返 repr（0.828125、
    89.9993809572637 与 data.json 原样一致）。"""
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, float) and v.is_integer():
        return str(int(v))
    return repr(v) if isinstance(v, float) else str(v)


def family_key(f):
    """解码滤镜 → 紧凑族键（页表用；参数序 = TimelineFilter 构造器序）。
    颜色 hex 大写、角度/强度等浮点原样。ColorMatrix 用矩阵的 sha1 前 8 位
    （矩阵本身 20 项，进族键会爆页）。"""
    import hashlib
    name, args = f
    if name == "Glow":
        color, alpha, bx, by, s, q, inner, ko = args
        k = f"G#{color:06X}/{fmt_num(alpha)}/{fmt_num(bx)}/{fmt_num(by)}/s{fmt_num(s)}/q{q}"
        if inner:
            k += "/in"
        if ko:
            k += "/ko"
        return k
    if name == "DropShadow":
        d, ang, color, alpha, bx, by, s, q, inner, ko, hide = args
        k = (f"S#{fmt_num(d)}/{fmt_num(ang)}/#{color:06X}/{fmt_num(alpha)}/"
             f"{fmt_num(bx)}/{fmt_num(by)}/s{fmt_num(s)}/q{q}")
        if inner:
            k += "/in"
        if ko:
            k += "/ko"
        if hide:
            k += "/hide"
        return k
    if name == "Blur":
        bx, by, q = args
        return f"B#{fmt_num(bx)}/{fmt_num(by)}/q{q}"
    if name == "ColorMatrix":
        m = args[0]
        digest = hashlib.sha1(json.dumps(m).encode()).hexdigest()[:8]
        return f"CM#{digest}"
    return f"{name}#{'/'.join(fmt_num(a) for a in args)}"


def family_sort_key(item):
    """族排行：按条数降序，同数按族键字典序（输出稳定）。"""
    key, n = item
    return (-n, key)


def summarize(rows):
    """全局分布：型号计数、glow 强度分布、族值 top、shadow 强度≥10 族、
    ColorMatrix 族清单（带矩阵原文——族数量小，全列）。"""
    per_type = {}
    glow_strength = {}
    families = {}
    cm_matrices = {}
    shadow_strong = {}
    for r in rows:
        for f in r["filters"]:
            if f is None:
                continue
            per_type[f[0]] = per_type.get(f[0], 0) + 1
            fk = family_key(f)
            families[fk] = families.get(fk, 0) + 1
            if f[0] == "Glow":
                s = f[1][4]
                glow_strength[fmt_num(s)] = glow_strength.get(fmt_num(s), 0) + 1
                if s >= 10:
                    shadow_strong[fk] = shadow_strong.get(fk, 0) + 1
            if f[0] == "DropShadow" and f[1][6] >= 10:
                shadow_strong[fk] = shadow_strong.get(fk, 0) + 1
            if f[0] == "ColorMatrix":
                cm_matrices.setdefault(fk, f[1][0])
    return per_type, glow_strength, families, cm_matrices, shadow_strong


def per_lib_family_lines(rows):
    """逐库族摘要：lib -> (总条数, [top 族描述, ...])。只数严口径行
    （real 桶）；宽口径差集行（null/empty）单列，进不了族分布——它们
    没有滤镜值可分布。"""
    lib_rows = {}
    for r in rows:
        if r["bucket"] != "real":
            continue
        lib_rows.setdefault(r["library"], []).append(r)
    out = {}
    for lib, rs in lib_rows.items():
        fams = {}
        for r in rs:
            for f in r["filters"]:
                if f is None:
                    continue
                fk = family_key(f)
                fams[fk] = fams.get(fk, 0) + 1
        types = {}
        for r in rs:
            for f in r["filters"]:
                if f is not None:
                    types[f[0]] = types.get(f[0], 0) + 1
        top = sorted(fams.items(), key=family_sort_key)
        out[lib] = (len(rs), types, top)
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--obj-dir", default=os.path.join(REPO, "export/html5/obj/libraries"))
    ap.add_argument("--detail", default=None, help="全行明细 JSONL 输出路径")
    ap.add_argument("--md", action="store_true", help="逐库一行 markdown 表输出")
    args = ap.parse_args()

    libs = parse_libraries_xml(LIBRARIES_XML)
    print(f"libraries.xml 声明 {len(libs)} 库；obj/libraries = {args.obj_dir}")
    rows, per_lib, problems = scan(args.obj_dir, libs, args.detail)
    if problems:
        for p in problems:
            print("PROBLEM:", p)
        sys.exit(1)

    strict_rows = [r for r in rows if r["bucket"] == "real"]
    nonnull_rows = [r for r in rows if r["bucket"] in ("real", "empty")]
    n_null = sum(s["null"] for s in per_lib.values())
    n_button = sum(s["button"] for s in per_lib.values())
    n_button_dec = sum(s["button_decoded"] for s in per_lib.values())
    n_button_strong = sum(s["button_strong"] for s in per_lib.values())
    button_libs = sorted((l, s["button"], s["button_strong"]) for l, s in per_lib.items()
                         if s["button"])
    strict_libs = {lid for lid, s in per_lib.items() if s["real"] > 0}
    nonnull_libs = {lid for lid, s in per_lib.items()
                     if s["real"] + s["empty"] > 0}
    only_nonnull = sorted(nonnull_libs - strict_libs)

    # 三条口径的面（模块头注）：非空=严口径（运行时真有滤镜）；非空+空数组
    # =宽口径（原版带过滤镜列表的全部摆放——空数组=被导出器丢型的摆放）；
    # null 行=hasFilterList 但列表空，两条口径都不数。
    print(f"\n宽口径（filters 非 null，含空数组）：{len(nonnull_rows)} 行 / {len(nonnull_libs)} 库")
    print(f"严口径（数组非空、decodeFilter 有产出）：{len(strict_rows)} 行 / {len(strict_libs)} 库")
    print(f"其中空数组行 {sum(s['empty'] for s in per_lib.values())}"
          f"、filters:null 行 {n_null}（两口径均不计）")
    if only_nonnull:
        for lid in only_nonnull:
            s = per_lib[lid]
            print(f"差集库 {lid}：empty {s['empty']} 行 / real {s['real']} 行"
                  f"（全库无有效滤镜行，原版滤镜被导出器丢型）")
    else:
        print("宽严差集库：无")
    print(f"按钮状态帧滤镜行（downState/overState/hitState，配方外）：{n_button}"
          f"（可解码 {n_button_dec} 枚、strength≥10 {n_button_strong} 枚）")
    if button_libs:
        print("  分布（行/其中 strength≥10 枚）：" +
              "、".join(f"{l} ×{n}（strong {m}）" for l, n, m in button_libs))

    # ---- 六库对账（验收第 3 条：六库 129 条与 census() 现值一致）----
    # 值多重集合逐库比对（排列是呈现序，不参与对账）。
    census_rows = parse_census_source(TIMELINE_FILTERS_HX)
    scanned = {}
    for r in strict_rows:
        if r["library"] in CENSUS_LIBS:
            scanned.setdefault(r["library"], []).append(r)
    census = {}
    for r in census_rows:
        census.setdefault(r["library"], []).append(r)
    empty_six = sum(s["empty"] for l, s in per_lib.items() if l in CENSUS_LIBS)
    extra_six = sum(s["null"] for l, s in per_lib.items() if l in CENSUS_LIBS)
    print(f"\ncensus() 登记行 {len(census_rows)} 条（源文件解析）；"
          f"扫描六库严口径行 {sum(len(v) for v in scanned.values())} 条、"
          f"宽口径行 {sum(len(v) for v in scanned.values()) + empty_six} 条"
          f"（空数组 {empty_six}）、另 filters:null {extra_six} 行不在任何口径")
    mismatch = 0
    for lib in CENSUS_LIBS:
        c_rows, s_rows = census.get(lib, []), scanned.get(lib, [])
        c_keys = sorted([(r["symbolId"], r["symbol"], r["child"],
                          tuple(r["filters"])) for r in c_rows], key=repr)
        s_keys = sorted([(r["symbolId"], r["symbol"], r["child"],
                          tuple(r["filters"])) for r in s_rows], key=repr)
        if len(c_rows) != len(s_rows) or c_keys != s_keys:
            mismatch += 1
            print(f"MISMATCH {lib}：census() {len(c_rows)} 行 vs 扫描 {len(s_rows)} 行")
            for ck, sk in zip(c_keys, s_keys):
                if ck != sk:
                    print(f"  census {ck}\n  扫描  {sk}")
    if mismatch:
        print("六库面与 census() 对账不一致")
        sys.exit(1)
    print("六库对账一致（值多重集合；排列为呈现序不比对）：" + "、".join(
        f"{lib} {len(scanned.get(lib, []))}" for lib in CENSUS_LIBS))

    # ---- 全局分布 ----
    per_type, glow_strength, families, cm_matrices, strong = summarize(strict_rows)
    type_line = "、".join(f"{k} {v}" for k, v in sorted(per_type.items()))
    print(f"\n滤镜型号分布（严口径，按枚计——双滤镜行计 2）：{type_line}")
    gs = sorted(glow_strength.items(), key=lambda kv: (-kv[1], kv[0]))
    print("glow strength 分布（前 8）：" + "、".join(f"s={k} ×{v}" for k, v in gs[:8])
          + (f"（共 {len(gs)} 档）" if len(gs) > 8 else ""))
    top = sorted(families.items(), key=family_sort_key)
    print(f"全资产族数 {len(families)}；top 15 族：")
    for k, v in top[:15]:
        print(f"  {k} ×{v}")
    if cm_matrices:
        print(f"ColorMatrix 族 {len(cm_matrices)} 个（矩阵原文）：")
        for k, m in sorted(cm_matrices.items()):
            print(f"  {k} = {json.dumps(m)}")
    if strong:
        print(f"strength≥10 族（shadow d/angle/color/…、glow）：")
        for k, v in sorted(strong.items(), key=family_sort_key):
            print(f"  {k} ×{v}")

    # ---- 逐库行 ----
    if args.md:
        # 196 库全量（宽口径有行的全部库，含只余空数组的丢型库——data.json
        # 只见 "filters": []，丢的什么型号要看原 swf，页文字另行点名）
        print("\n## 逐库一行汇总（条数=宽口径：filters 键在场含空数组；"
              "族值分布只来自严口径行）\n")
        print("| 库 | 条数 | 族值分布 |")
        print("|---|---|---|")
        agg = per_lib_family_lines(rows)
        table_libs = sorted(
            nonnull_libs,
            key=lambda lid: (-(per_lib[lid]["real"] + per_lib[lid]["empty"]), lid))
        for lid in table_libs:
            s = per_lib[lid]
            top = agg[lid][2] if lid in agg else []
            if top:
                fam_str = "、".join(f"{k} ×{v}" for k, v in top[:3])
                if len(top) > 3:
                    fam_str += f"、另 {len(top) - 3} 族共 {sum(v for _, v in top[3:])} 条"
            else:
                fam_str = "—（全部空数组行，原版滤镜被导出器丢型）"
            if s["empty"]:
                fam_str += f"、空数组 ×{s['empty']}"
            if s["null"]:
                fam_str += f"；另有 filters:null ×{s['null']}（两口径均不计）"
            print(f"| {lid} | {s['real'] + s['empty']} | {fam_str} |")
        n_wide = len(nonnull_rows)
        print(f"| **合计** | **{n_wide}** | 严口径 {len(strict_rows)} + "
              f"空数组 {sum(s['empty'] for s in per_lib.values())} |")
    else:
        agg = per_lib_family_lines(rows)
        print(f"\n逐库行数（严口径，{len(agg)} 库）——top 20：")
        for lid, (n, _types, _top) in sorted(agg.items(), key=lambda kv: (-kv[1][0], kv[0]))[:20]:
            extra = per_lib[lid]
            tail = f"（+null {extra['null']}/empty {extra['empty']}）" if (extra["null"] or extra["empty"]) else ""
            print(f"  {lid} ×{n}{tail}")


if __name__ == "__main__":
    main()
