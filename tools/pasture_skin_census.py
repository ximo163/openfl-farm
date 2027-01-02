# -*- coding: utf-8 -*-
"""牧场同名素材普查（issue #515）：78 个两边同名导出的图形对账 + 分流表门禁。

农场（main3 链 farmui_full_v_40 / farmui2_v_58）与牧场（mcloader 链 5 个启动
swf）各带一份同名符号。本脚本从原始 swf + 渲染基线 + FFDec 反编译产物**活体
重推**普查结论，并与 `src/shim/SkinRoute.hx` 的分流表逐条对账——多出、缺
少、错库都红（exit 1）。test/shim/SkinRouteTest.hx 是同一推导的独立 Haxe 镜
像（行为四不变式），两份必须得出同一结论；本脚本另管 Haxe 侧管不到的账：
名字域外裁决（newIconTip）、无类名清单、宿主桥留白族、原普查口径差。

判决通道（与 SkinRouteTest.verdicts() 同序，取第一个两侧都有产物的）：

  T2      tools/render-baseline.json 逐帧渲染哈希（key "<swf路径>|<名>|<f帧>"；
          s 实例拍点不比——那是符号被谁实例化的痕迹）。61 名两侧都有 f 拍点。
  BTN     FFDec legacy/decompiled/<库>/button/DefineButton2_<id>_<名>/
          {1_up,2_over,3_down,4_hittest}.png 四态逐字节（按钮是渲染基线叶子）。
  PNG     FFDec legacy/decompiled/<库>/images/<id>_<名>.png 逐字节（位图同不进 T2）。
  KIND    定义类型不同即不同（ButtonDecorate：farm DefineSprite / 牧场
          DefineButton2）。
  PINNED   PackClose——farm 侧库 farmui2_v_58 不在 FFDec 反编译批次、按钮不进
          T2，两侧无共同产物可对拍；钉案 SAME 用原始 swf 结构对拍机械复推
          （见 pinned_packclose_chain()）：DefineButton2 四态记录除引用 char id
          外全同，整条 btn→sprite→shape→bitmap 链只差 char id 重编号。

牧场持有库 = moduleList first-wins（mc_main.php:21-25：farmui1_v_42 →
farmui2_v_44 → commonui_v_12 → wild_ui_v_10 → title_v_7）。

用法：python3 tools/pasture_skin_census.py（仓库根）
exit 0 = 普查与分流表一致；exit 1 = 不一致 / 通道缺口 / 名字域外冒名。
"""
import json
import os
import re
import sys
import zlib

from probe_symbol_types import TAG_BITMAP, skip_rect, u16, walk

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEPLOY = os.path.join(ROOT, "legacy", "deploy", "QFarmFlash")
DECOMP = os.path.join(ROOT, "legacy", "decompiled")

# swf 相对地址（legacy/manifest.json 部署树）。libraryId 即 libraries.xml 的
# 库 id（swf 文件名去 .swf）。
FARM_LIBS = {
    "farmui_full_v_40": "source/core/module/ui/main/farmui_full_v_40.swf",
    "farmui2_v_58": "source/core/module/ui/main/farmui2_v_58.swf",
}
# mc_main.php:21-25 moduleList 序（first-wins 的比较序）
PASTURE_ORDER = [
    ("farmui1_v_42", "source/core/module/mc/main/farmui1_v_42.swf"),
    ("farmui2_v_44", "source/core/module/mc/main/farmui2_v_44.swf"),
    ("commonui_v_12", "source/core/module/mc/main/commonui_v_12.swf"),
    ("wild_ui_v_10", "source/core/module/mc/farm/wild/wild_ui_v_10.swf"),
    ("title_v_7", "source/core/module/mc/main/title_v_7.swf"),
]
ALL_LIBS = dict(FARM_LIBS)
ALL_LIBS.update(dict(PASTURE_ORDER))

SKINROUTE = os.path.join(ROOT, "src", "shim", "SkinRoute.hx")
SKINROUTE_TEST = os.path.join(ROOT, "test", "shim", "SkinRouteTest.hx")
SYMBOLCLASS = os.path.join(ROOT, "src", "shim", "SymbolClass.hx")
MASTER2 = os.path.join(ROOT, "src", "module", "Master2.hx")

BTN_STATES = ["1_up", "2_over", "3_down", "4_hittest"]
# probe.walk 记录 kinds 的 Define* 族（体首 u16 是 char id）——结构对拍用
DEFINE_TAGS = {2, 6, 7, 10, 14, 20, 21, 22, 32, 34, 35, 36, 37, 39, 46, 48, 49, 75, 83}


def fatal(msg):
    print("FATAL " + msg)
    sys.exit(1)


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


# ---------------------------------------------------------------------------
# swf 结构（tools/probe_symbol_types.py 共享契约，不另造解析器）
# ---------------------------------------------------------------------------


def decompressed(path):
    with open(path, "rb") as f:
        raw = f.read()
    return raw[:8] + zlib.decompress(raw[8:]) if raw[:1] == b"C" else raw


def stream_tags(d):
    """顶层 tag 流 → [(code, body), ...]（probe.walk 同款游标，但保留 body）。"""
    out = []
    p = skip_rect(d, 8) + 4
    while p + 2 <= len(d):
        code_len = u16(d, p)
        code = code_len >> 6
        tlen = code_len & 0x3F
        p += 2
        if tlen == 0x3F:
            tlen = int.from_bytes(d[p:p + 4], "little")
            p += 4
        body = d[p:p + tlen]
        out.append((code, body))
        if code == 0:
            break
        p += tlen
    return out


def char_bodies(d):
    """char id → (tag code, body)（Define* 族：体首 u16 是 char id）。"""
    out = {}
    for code, body in stream_tags(d):
        if code in DEFINE_TAGS and len(body) >= 2:
            out[u16(body, 0)] = (code, body)
    return out


# ---------------------------------------------------------------------------
# frozen 钉表 / 分流表 / src 绑定扫描
# ---------------------------------------------------------------------------


def parse_haxe_string_array(text, decl):
    """`static final <名>:Array<String> = [ ... ];` → 元素列表（注释行无引号）。"""
    m = re.search(re.escape(decl) + r"\s*=\s*\[(.*?)\];", text, re.S)
    if not m:
        fatal("frozen 钉表解析失败：%s（test/shim/SkinRouteTest.hx 形态漂移，先改本脚本）" % decl)
    return re.findall(r'"([^"]+)"', m.group(1))


def parse_haxe_concat_string(text, decl):
    """`static final <名>:String = "a" + "b";` → 拼接结果。"""
    m = re.search(re.escape(decl) + r"\s*=\s*(.*?);", text, re.S)
    if not m:
        fatal("frozen 钉表解析失败：%s（形态漂移，先改本脚本）" % decl)
    return "".join(re.findall(r'"([^"]*)"', m.group(1)))


def parse_route_table(text):
    """SkinRoute.ROUTE 的 [\"名字\", \"库\"] 行 → {名字: 库}（多行格式是解析面）。"""
    m = re.search(r"ROUTE:Array<Array<String>>\s*=\s*\[(.*?)\n\t\];", text, re.S)
    if not m:
        fatal("src/shim/SkinRoute.hx 的 ROUTE 数组形态漂移（门禁解析面，先改本脚本）")
    pairs = re.findall(r'\["([A-Za-z0-9_]+)", "([A-Za-z0-9_]+)"\]', m.group(1))
    table = {}
    for name, lib in pairs:
        if name in table:
            fatal("分流表重复条目：" + name)
        table[name] = lib
    return table


BIND_RE = re.compile(r'SymbolClass\.(bind|bindButton|bindBitmap)\(this, "([^"]+)", "([^"]+)"\)')


def scan_binds():
    """src/**.hx 全量 bind 扫描 → {符号名: [(方法, 库, 文件)]}。"""
    binds = {}
    for dirpath, _, files in os.walk(os.path.join(ROOT, "src")):
        for fn in files:
            if not fn.endswith(".hx"):
                continue
            path = os.path.join(dirpath, fn)
            rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
            for m in BIND_RE.finditer(read(path)):
                binds.setdefault(m.group(3), []).append((m.group(1), m.group(2), rel))
    return binds


def strip_comments(text):
    """去 // 行注释与 /* */ 块注释（活取用扫描的预清场；字符串里的 // 罕见，
    本域源文件无此形态——有则结果偏保守、不会漏报）。"""
    out = []
    i, n = 0, len(text)
    in_block = False
    while i < n:
        if in_block:
            j = text.find("*/", i)
            out.append(" ")
            if j < 0:
                break
            i = j + 2
            in_block = False
            continue
        j = text.find("/*", i)
        k = text.find("//", i)
        if j >= 0 and (k < 0 or j < k):
            out.append(text[i:j])
            in_block = True
            i = j + 2
        elif k >= 0:
            out.append(text[i:k])
            e = text.find("\n", k)
            i = n if e < 0 else e
        else:
            out.append(text[i:])
            break
    return "".join(out)


def tree_text(pred):
    """牧场侧源树（去注释）→ {文件: 文本}。mc 主树 = src/mc/** + 三入口件。"""
    out = {}
    for dirpath, _, files in os.walk(os.path.join(ROOT, "src")):
        for fn in files:
            if not fn.endswith(".hx"):
                continue
            rel = os.path.relpath(os.path.join(dirpath, fn), ROOT).replace(os.sep, "/")
            if pred(rel):
                out[rel] = strip_comments(read(os.path.join(dirpath, fn)))
    return out


def is_mc_tree(rel):
    return rel.startswith("src/mc/") or rel in (
        "src/module/Master2.hx", "src/module/Pasture.hx", "src/FarmWorld.hx")


def is_wild_tree(rel):
    return rel.startswith("src/wild/")


def quoted_refs(name, tree):
    return ["%s:%d" % (rel, i + 1)
            for rel, txt in sorted(tree.items())
            for i, line in enumerate(txt.splitlines())
            if '"%s"' % name in line]


# ---------------------------------------------------------------------------
# 渲染基线 / FFDec 产物通道
# ---------------------------------------------------------------------------


def load_t2():
    """render-baseline.json → {swf 路径: {符号名: {f帧号: 哈希}}}（s 拍点不取）。"""
    with open(os.path.join(ROOT, "tools", "render-baseline.json"), encoding="utf-8") as f:
        entries = json.load(f)["entries"]
    wanted = set(ALL_LIBS.values())
    idx = {}
    for key, rec in entries.items():
        path, name, frame = key.split("|", 2)
        if path not in wanted or not frame.startswith("f"):
            continue
        idx.setdefault(path, {}).setdefault(name, {})[frame] = rec["hash"]
    return idx


def button_dir(lib, name):
    d = os.path.join(DECOMP, lib, "button")
    if not os.path.isdir(d):
        return None
    for entry in sorted(os.listdir(d)):
        if re.match(r"^DefineButton2_[0-9]+_" + re.escape(name) + r"$", entry):
            return os.path.join(d, entry)
    return None


def image_pngs(lib, name):
    d = os.path.join(DECOMP, lib, "images")
    if not os.path.isdir(d):
        return []
    pat = re.compile(r"^[0-9]+_" + re.escape(name) + r"\.png$")
    return sorted(os.path.join(d, f) for f in os.listdir(d) if pat.match(f))


def bytes_equal(paths_a, paths_b):
    if len(paths_a) != len(paths_b):
        return False
    for a, b in zip(paths_a, paths_b):
        with open(a, "rb") as fa, open(b, "rb") as f_b:
            if fa.read() != f_b.read():
                return False
    return True


def button_states_equal(btn_a, btn_b):
    for st in BTN_STATES:
        with open(os.path.join(btn_a, st + ".png"), "rb") as fa, \
                open(os.path.join(btn_b, st + ".png"), "rb") as fb:
            if fa.read() != fb.read():
                return False
    return True


# ---------------------------------------------------------------------------
# PINNED：PackClose 原始 swf 结构对拍（钉案 SAME 的机械复推）
# ---------------------------------------------------------------------------


def diff_runs(body_a, body_b):
    """逐字节差位 → 连续段 [(起始, 长度)]（体首 u16 是各自 char id，先剥掉再
    比——「整条链只差 char id 重编号」的机械复推按引用位说，自身 id 位不算差；
    返回位序仍按全 body 计，2 起步）。"""
    if len(body_a) != len(body_b):
        fatal("PackClose 链长度不等（%d vs %d）——两侧 swf 结构漂移" % (len(body_a), len(body_b)))
    runs = []
    cur = None
    for i, (a, b) in enumerate(zip(body_a[2:], body_b[2:])):
        if a != b:
            if cur and cur[0] + cur[1] == i:
                cur[1] += 1
            else:
                cur = [i, 1]
                runs.append(cur)
    return [(start + 2, ln) for start, ln in runs]


def pinned_packclose_chain(chars_farm, chars_past, exports_farm, exports_past):
    """farmui2_v_58 与 farmui2_v_44 的 PackClose 定义链对拍。

    钉案（SkinRouteTest 类头【PINNED】）：四条按钮记录除 char id 外全同，
    链上 sprite/shape 除引用 char id 外全同，位图 payload 全同——即两侧只差
    char id 重编号，画面相同 → SAME。机械复推：从按钮自身 id 起，把每条
    body 差位读成 u16，farm 值必须是已登记/新登记的 char id 且牧场值恰是其
    对应 id（差位不落在 char id 上 = 结构漂移，FATAL）；登记过的容器对进
    工作队列递归对拍，叶子（位图）必须零差。
    """
    a = exports_farm["PackClose"]
    b = exports_past["PackClose"]
    idmap = {a: b}
    queue = [(a, b)]
    chain = []
    while queue:
        x, y = queue.pop(0)
        if x not in chars_farm or y not in chars_past:
            fatal("PackClose 链 char#%d/#%d 无 Define 记录" % (x, y))
        code_x, body_x = chars_farm[x]
        code_y, body_y = chars_past[y]
        if code_x != code_y:
            fatal("PackClose 链 char#%d/#%d tag 不同（%d vs %d）" % (x, y, code_x, code_y))
        runs = diff_runs(body_x, body_y)
        own = [(code_x, x, y, len(body_x), [r[0] for r in runs], runs and max(r[1] for r in runs) or 0)]
        chain.extend(own)
        for start, ln in runs:
            if ln > 2 or start + 1 >= len(body_x):
                fatal("PackClose 链 char#%d 差位 [%d:%d] 长 %d——不是 u16 char id 重编号"
                      % (x, start, start + ln, ln))
            vx, vy = u16(body_x, start), u16(body_y, start)
            if vx in idmap:
                if idmap[vx] != vy:
                    fatal("PackClose 链 char#%d 差位 %d：char#%d 两侧映射不一致（%d vs %d）"
                          % (x, start, vx, idmap[vx], vy))
                continue
            if vx not in chars_farm or vy not in chars_past:
                fatal("PackClose 链 char#%d 差位 %d：farm u16=%d / 牧场 u16=%d 不是 char id"
                      % (x, start, vx, vy))
            idmap[vx] = vy
            queue.append((vx, vy))
    kinds = {x: chars_farm[x][0] for x in idmap}
    if set(kinds.values()) != {34, 39, 2, 36}:
        fatal("PackClose 链 tag 组成漂移：%r（期望 btn34+sprite39+shape2+bitmap36）" % sorted(kinds.values()))
    leaf = [x for x in kinds if kinds[x] in TAG_BITMAP]
    for x in leaf:
        runs = diff_runs(chars_farm[x][1], chars_past[idmap[x]][1])
        if runs:
            fatal("PackClose 位图 char#%d/#%d 有差位 %r——payload 不再逐字节全同"
                  % (x, idmap[x], [r[0] for r in runs]))
    return chain, idmap


# ---------------------------------------------------------------------------
# 主流程
# ---------------------------------------------------------------------------


def main():
    # ---- 1. 五启动库 + 两农场库的导出面（原始 swf 活体） ----
    kinds, exports = {}, {}
    for lib, rel in ALL_LIBS.items():
        d = decompressed(os.path.join(DEPLOY, rel))
        kinds[lib], exports[lib] = walk(d)
    union = {}
    for lib, _ in PASTURE_ORDER:
        for name in exports[lib]:
            union.setdefault(name, lib)
    per_lib = {lib: len(exports[lib]) for lib, _ in PASTURE_ORDER}
    print("== 牧场启动库导出：%s（并集 %d）" % (
        " ".join("%s %d" % (lib, per_lib[lib]) for lib, _ in PASTURE_ORDER), len(union)))
    if len(union) != 273:
        fatal("导出并集 %d ≠ 273（issue #515 名单口径）——启动 swf 变了，先复核名单" % len(union))

    def holder_of(name):
        for lib, _ in PASTURE_ORDER:
            if name in exports[lib]:
                return lib
        fatal("名字域漂移：%s 不在任何牧场启动库导出表" % name)

    # ---- 2. frozen 钉表（test/shim/SkinRouteTest.hx）与活体推导互证 ----
    test_txt = read(SKINROUTE_TEST)
    names78 = parse_haxe_string_array(test_txt, "static final NAMES78:Array<String>")
    holders_pin = {}
    for decl, lib in [
        ("static final HOLDER_FARMUI1:Array<String>", "farmui1_v_42"),
        ("static final HOLDER_FARMUI2_44:Array<String>", "farmui2_v_44"),
        ("static final HOLDER_COMMONUI:Array<String>", "commonui_v_12"),
    ]:
        for n in parse_haxe_string_array(test_txt, decl):
            holders_pin[n] = lib
    same12 = set(parse_haxe_concat_string(test_txt, "static final SAME12:String").split(","))
    if len(names78) != 78 or len(set(names78)) != 78:
        fatal("frozen NAMES78 不是 78 个互异名字（%d/%d）" % (len(names78), len(set(names78))))
    if len(holders_pin) != 78:
        fatal("frozen 持有库钉表并集 %d ≠ 78" % len(holders_pin))

    # ---- 3. src 绑定扫描 + 错绑域活体推导（78 = 错绑减域外裁决 newIconTip） ----
    binds = scan_binds()
    wrong_bound = {}
    for name in union:
        if name not in binds:
            continue
        entries = binds[name]
        if len(entries) != 1:
            fatal("%s 的 bind 调用数 %d ≠ 1——形态漂移（SkinRouteTest.srcBinding 同款红）"
                  % (name, len(entries)))
        method, lib, rel = entries[0]
        if lib != holder_of(name):
            wrong_bound[name] = (method, lib, rel)
    # 域外裁决：newIconTip 的类文件是 src/NewIconTip.hx（@:native 大写变体），
    # 原普查按 src/<精确名>.hx 匹配漏数（issue 78 vs 79 的差），归 #515 域外
    # followup；分流表只收 78，它保持 farmui2_v_58 绑定不动。
    DOMAIN_EXTRA = {"newIconTip"}
    extra = set(wrong_bound) - set(names78) - DOMAIN_EXTRA
    missing = set(names78) - set(wrong_bound)
    if extra:
        fatal("错绑域冒出未裁决名字：%s（比 frozen 78 + newIconTip 多）" % " ".join(sorted(extra)))
    if missing:
        fatal("78 名单里有名字不再错绑：%s（src 改绑了？先改 frozen 钉表）" % " ".join(sorted(missing)))
    by_farm_lib = {}
    for name, (_, lib, _) in wrong_bound.items():
        by_farm_lib[lib] = by_farm_lib.get(lib, 0) + 1
    if by_farm_lib != {"farmui_full_v_40": 76, "farmui2_v_58": 3}:
        fatal("现行绑定落点漂移：%r（期望 farmui_full_v_40 76 + farmui2_v_58 3）" % by_farm_lib)

    # ---- 4. 逐名判决（T2 → BTN → PNG → KIND → PINNED，与 Haxe 镜像同序） ----
    t2 = load_t2()
    verdicts = {}
    channel_gap = []
    frame_set_diff = []
    for name in names78:
        method, src_lib, rel = binds[name][0]
        holder = holders_pin[name]
        if holder != holder_of(name):
            fatal("%s frozen 持有库 %s ≠ first-wins 活体 %s" % (name, holder, holder_of(name)))
        fs = t2.get(ALL_LIBS[src_lib], {}).get(name, {})
        ps = t2.get(ALL_LIBS[holder], {}).get(name, {})
        fbtn, pbtn = button_dir(src_lib, name), button_dir(holder, name)
        fimg, pimg = image_pngs(src_lib, name), image_pngs(holder, name)
        if fs and ps:
            channel, same = "T2", fs == ps
            if not same and set(fs) != set(ps):
                frame_set_diff.append("%s（farm %s vs 牧场 %s）"
                                       % (name, ",".join(sorted(fs)), ",".join(sorted(ps))))
        elif fbtn and pbtn:
            channel, same = "BTN", button_states_equal(fbtn, pbtn)
        elif fimg and pimg:
            channel, same = "PNG", bytes_equal(fimg, pimg)
        elif pbtn and fs:
            channel, same = "KIND", False
        elif name == "PackClose":
            chars_farm = char_bodies(decompressed(os.path.join(DEPLOY, FARM_LIBS["farmui2_v_58"])))
            chars_past = char_bodies(decompressed(os.path.join(DEPLOY, ALL_LIBS["farmui2_v_44"])))
            chain, idmap = pinned_packclose_chain(
                chars_farm, chars_past, exports["farmui2_v_58"], exports["farmui2_v_44"])
            print("   PackClose 钉案链：%s → SAME"
                  % "；".join("tag%d #%d→#%d %dB 差位%s" % (c, x, y, ln, ds or "零")
                              for c, x, y, ln, ds, _ in chain))
            channel, same = "PINNED", True
        else:
            channel_gap.append(name)
            continue
        verdicts[name] = (channel, same, holder)
    if channel_gap:
        fatal("普查通道缺口：%s——基线/反编译重生成过？先复核产物再改 frozen 镜像"
              % " ".join(channel_gap))
    tally = {}
    for channel, same, _ in verdicts.values():
        tally["%s:%s" % (channel, "SAME" if same else "DIFF")] = \
            tally.get("%s:%s" % (channel, "SAME" if same else "DIFF"), 0) + 1
    expect_tally = {"T2:SAME": 9, "T2:DIFF": 52, "BTN:SAME": 1, "BTN:DIFF": 1,
                    "PNG:SAME": 1, "PNG:DIFF": 12, "KIND:DIFF": 1, "PINNED:SAME": 1}
    if tally != expect_tally:
        fatal("判决通道计数漂移：%r（期望 %r）" % (tally, expect_tally))
    same_names = {n for n, (_, s, _) in verdicts.items() if s}
    diff66 = {n for n, (_, s, _) in verdicts.items() if not s}
    if same_names != same12:
        fatal("SAME 名单漂移：多出 %s / 缺少 %s（frozen SAME12 是裁决面）"
              % (" ".join(sorted(same_names - same12)) or "无",
                 " ".join(sorted(same12 - same_names)) or "无"))
    if len(diff66) != 66:
        fatal("DIFF 合计 %d ≠ 66" % len(diff66))
    holder_tally = {}
    for n in diff66:
        holder_tally[verdicts[n][2]] = holder_tally.get(verdicts[n][2], 0) + 1
    print("   判决：SAME %d / DIFF %d（farmui1 %d + farmui2_44 %d + commonui %d）"
          % (len(same_names), len(diff66), holder_tally.get("farmui1_v_42", 0),
             holder_tally.get("farmui2_v_44", 0), holder_tally.get("commonui_v_12", 0)))
    if frame_set_diff:
        print("   T2 帧集不一致：%s（内容不同含帧集差，分流不变）" % "、".join(frame_set_diff))

    # ---- 5. 分流表对账（多出/缺少/错库都红） ----
    table = parse_route_table(read(SKINROUTE))
    extra_t = set(table) - diff66
    missing_t = diff66 - set(table)
    if extra_t:
        fatal("分流表多出：%s（键域只能是普查 DIFF 66）" % " ".join(sorted(extra_t)))
    if missing_t:
        fatal("分流表缺少：%s（牧场上拿错皮肤）" % " ".join(sorted(missing_t)))
    wrong_lib = [n for n in diff66 if table[n] != verdicts[n][2]]
    if wrong_lib:
        fatal("分流表错库：%s" % " ".join("%s→%s(期望 %s)" % (n, table[n], verdicts[n][2])
                                        for n in wrong_lib))
    print("== 分流表对账：ROUTE 66 行 = 普查 DIFF 66，逐名持有库一致 ✓")

    # ---- 6. setDefaultSkin 九名字（Master2.setDefaultSkin 的 getClass 字面量）
    #      与 SkinRouteTest.test_setDefaultSkin 同口径：牧场侧全落 farmui1_v_42 ----
    m2 = read(MASTER2)
    fn_at = m2.find("function setDefaultSkin")
    if fn_at < 0:
        fatal("src/module/Master2.hx 缺 setDefaultSkin——提取域变了（frozen 测试同款红）")
    body = m2[fn_at:m2.find("\n\t}", fn_at)]
    skin9 = re.findall(r'MaterialLib\.getInstance\(\)\.getClass\("([^"]+)"\)', body)
    if len(skin9) != 9:
        fatal("setDefaultSkin 的 getClass 提取到 %d ≠ 9 个名字" % len(skin9))
    for n in skin9:
        if n not in binds:
            fatal("%s 无符号类（setDefaultSkin 槽位空白，#289/#305 同族）" % n)
        eff = table.get(n, binds[n][0][1])  # 牧场侧生效库：表内翻持有库、表外恒等
        if eff != "farmui1_v_42":
            fatal("setDefaultSkin 的 %s 牧场侧生效库 %s ≠ farmui1_v_42" % (n, eff))
    print("   setDefaultSkin 九名字牧场侧全落 farmui1_v_42 ✓（表内 2 翻 + 表外 7 恒等）")

    # ---- 7. 无类名清单（issue 第 4 项：有用的补 shim，没用的列清单） ----
    with_class = {n for n in union if n in binds}
    no_class = sorted(set(union) - with_class)
    mc_tree = tree_text(is_mc_tree)
    wild_tree = tree_text(is_wild_tree)
    live_mc = {n: quoted_refs(n, mc_tree) for n in no_class if quoted_refs(n, mc_tree)}
    if live_mc:
        fatal("mc 树活取用的无类名符号（素材空白缺口）：%s"
              % " ".join("%s@%s" % (n, hits[0]) for n, hits in sorted(live_mc.items())))
    # #515 补上的间接取材缺口（#305 字面量门盲区）逐件核：shim 形态 + dce 锚
    if "ErrorFloatWindow" not in with_class or binds["ErrorFloatWindow"][0][1] != "farmui2_v_44":
        fatal("ErrorFloatWindow 缺 shim 或未绑 farmui2_v_44（#515 交付件）")
    sym = read(SYMBOLCLASS)
    anchor_at = sym.find("dceAnchor = [")
    if anchor_at < 0 or not re.search(r"^\s*ErrorFloatWindow,?\s*$",
                                      sym[anchor_at:sym.find("];", anchor_at)], re.M):
        fatal("SymbolClass.dceAnchor 缺 ErrorFloatWindow 锚行（-dce full 下反射恒 null）")
    live_wild = {n: quoted_refs(n, wild_tree) for n in no_class if quoted_refs(n, wild_tree)}
    # wild 树的活名字全是宿主桥留白族（BeastAPI stub，issue #247 裁决：留白不
    # 补 shim，接入归续单）；CursorWild 不在 frozen 白名单（coverage 门只扫
    # getMaterial 字面量，setCursor 通道在外）——域外 followup，本门不拦。
    host_bridge = {"FightFlag", "WildMaoPaoFlag", "Wild_Animal_Num_txt", "Wild_Animal_Back_txt"}
    unregistered = sorted(set(live_wild) - host_bridge)
    print("== 无类名 %d 个（273 - 有类 %d；issue 原口径 ~67 = 普查时点真无类 47"
          " + 20 个类文件在非 src/<名>.hx 路径被漏数——#515 补 ErrorFloatWindow 后"
          " 真 46）" % (len(no_class), len(with_class)))
    print("   mc 树活取用缺口：无 ✓（ErrorFloatWindow 已按 gen_pasture_symbol_shims"
          " 做法补 shim + dce 锚）")
    print("   wild 树宿主桥留白 %d：%s%s"
          % (len(live_wild), " ".join(sorted(live_wild)),
             ("；域外未入白名单（followup）：%s" % " ".join(unregistered)) if unregistered else ""))
    print("   清单：%s" % " ".join(no_class))
    odd_path = sorted(n for n in with_class if binds[n][0][2] != "src/" + n + ".hx")
    print("   原普查口径差（类文件在非 src/<名>.hx，~67 对账的 +20）：%s" % " ".join(odd_path))

    print("PASS 牧场同名素材普查与分流表一致（SAME %d 不动 / DIFF %d 路由 / 域外 %d 裁决）"
          % (len(same_names), len(diff66), len(DOMAIN_EXTRA)))


if __name__ == "__main__":
    main()
