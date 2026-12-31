# -*- coding: utf-8 -*-
"""装饰素材全族入库生成器（issue #459，一次性工具）。

为什么存在：装饰（DIY）素材的消费链是 BackgroundModel.buildDecor
（BackgroundModel.as:174-218）逐槽调 GetCropID.idToDiyUrl2（:81-108）——
item_info 条目的 asset_id.m 经 assets 表解出 `$url/module/ui/farm/diy/<n>.swf`
整条 URL 由 RSLLoader/LocalSwfLoader 加载**整个 swf 的根时间轴**（不是按
符号名取件，所以不需要种子族那种逐符号 shim）。原版按 URL 网络加载没有
撞名问题；本地化按文件名映射库 id 后 734 件纯数字文件名与 module/ui/flower/
的数字文件名撞库——照 board_ 先例给装饰加 diy_ 前缀（映射侧在
src/shim/LocalSwfLoader.hx 的 libraryIdForUrl，本脚本只出声明侧）。

权威域 = nc_data.php（source/core/source/xml/mod/nc_data.php）item_info 段
各条 asset_id.m 经 assets 表解出的 .swf src（按 src 去重 734 件——item 853
在配置里重复两次引同一 swf；asset_id 无 m 键的三条（id 21/26/31 纯 jpg
背景）不产生 swf 义务）。部署目录 module/ui/farm/diy/ 里另有 30 件
item_info 不再引用的孤儿 swf（10/15/20/32/33/34/289-292/400-419）——无
消费点不入库（白占构建转换时间），对账门 DecorAssetReconcileTest 不断言
它们，本脚本同样不打。

豁免五件（与 test/DecorAssetReconcileTest.hx 的 EXEMPTIONS 登记必须逐件
一致——对账门不变式 4 把两边钉死）：
  missing（配置引用、部署包无文件）：627/669——原版玩家同样 404，零保真债；
  corrupt（文件在、zlib 损坏）：265——write-tests visit 3 全量扫唯一一件
    adler32 校验错，tools/swf-code-baseline.json 2026-12-15 同款登记；
  pipeline（文件在、结构有效、haxelib swf 3.4.0 exporter 在它们身上崩）：
    62/64——内嵌 JPEG 无 SOF/SOS 帧数据（DQT+DHT 后直接 EOI），转换崩
    Invalid field access width（exporter JPEG3 分支缺 null 检查，只读不可修）。
diy/59.swf **不在豁免列**：write-tests visit 3 复核推翻「无限挂起」——388
秒转换成功（exporter 超线性耗时病型，与 diy/1 同族），慢 ≠ 不可转换，
「不要自行只打包一部分」禁止摘件。

生成物（幂等，可重跑；已有条目只补差集）：
  1. libraries.xml：既有 id="1".."4" 改名 diy_1..diy_4（issue #459 原文
     「同步改……现有的 4 个 id」——改名而非并存，并存是撞库温床），
     缺声明的逐件补 <library path id="diy_<n>">（不 preload：原版按需
     网络加载；装饰是整个根时间轴、不逐符号取件，无 shim/锚义务）。
  2. assets/legacy-assets.txt：缺行按组注释 + 数字升序追加。
两文件必须同 commit 生效（CLAUDE.md）。对账门 test/DecorAssetReconcileTest.hx
（write-tests 先行）：提取逻辑两边独立实现（本脚本 Python/测试 Haxe），
得出同一 734 件集才对账有意义。

用法：python3 tools/gen_decor_libs.py    （仓库根，幂等重跑只补差集）
"""

import os
import re
import sys
import json

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NC_DATA = os.path.join(ROOT, "legacy", "deploy", "QFarmFlash",
                       "source", "core", "source", "xml", "mod", "nc_data.php")
DEPLOY_CORE = os.path.join(ROOT, "legacy", "deploy", "QFarmFlash", "source", "core")

# 豁免登记：与 test/DecorAssetReconcileTest.hx EXEMPTIONS 逐件同集（对账门
# 不变式 4 钉死两边一致；扩豁免必须先重写测试的计数钉——未普查先豁免 =
# 无据放水）
EXEMPTIONS = {
    "module/ui/farm/diy/627.swf": "missing",   # 部署包无文件（粉笔栅栏）
    "module/ui/farm/diy/669.swf": "missing",   # 部署包无文件（多彩葫芦）
    "module/ui/farm/diy/265.swf": "corrupt",   # zlib adler32 校验错
    "module/ui/farm/diy/62.swf": "pipeline",   # JPEG 无 SOF/SOS，exporter 崩
    "module/ui/farm/diy/64.swf": "pipeline",   # 同 62
}


def fail(msg):
    sys.stderr.write("gen_decor_libs: %s\n" % msg)
    sys.exit(1)


def extract_decor_swfs():
    """nc_data.php → item_info 各条 asset_id.m 经 assets 表解出的 swf
    部署相对路径集（按 src 去重，数字文件名升序）。
    提取逻辑与 DecorAssetReconcileTest 独立实现（Python vs Haxe）——
    两份独立推导得出同一结论是「对账」的意义本身。"""
    text = open(NC_DATA, encoding="utf-8", errors="replace").read()
    # assets 表：<asset id="…" src="…"/>，单遍 split 切片（matchedRight 循环
    # 在 MB 级文本上是 O(n²)，lessons 2026-12-30 条）
    table = {}
    for piece in text.split('<asset id="')[1:]:
        m = re.match(r'^([0-9]+)" src="([^"]+)"/>', piece)
        if m:
            table[m.group(1)] = m.group(2)
    # item_info 段 JSON
    tag = text.find('<item_info type="json">')
    if tag == -1:
        fail("nc_data.php 缺 <item_info type=\"json\"> 段")
    cdata = text.index("<![CDATA[", tag) + len("<![CDATA[")
    end = text.index("]]>", cdata)
    root = json.loads(text[cdata:end])
    items = root.get("item_info")
    if not isinstance(items, list):
        fail("item_info 段解析不出数组")
    seen = {}
    for it in items:
        aid = it.get("asset_id")
        if not isinstance(aid, dict):
            continue
        m = aid.get("m")
        if m is None:
            continue  # id 21/26/31 纯 jpg 背景，无 swf 义务（原版 idToDiyUrl2 返空串）
        src = table.get(str(m))
        if not src or not src.endswith(".swf"):
            continue
        rel = src[len("$url/"):] if src.startswith("$url/") else src
        seen.setdefault(rel, True)
    swfs = sorted(seen.keys(), key=lambda p: int(p.rsplit("/", 1)[-1][:-4]))
    return swfs


def update_manifest(todo):
    """assets/legacy-assets.txt 末尾追加缺行（组注释 + 数字升序）。"""
    path = os.path.join(ROOT, "assets", "legacy-assets.txt")
    lines = open(path, encoding="utf-8").read().splitlines()
    present = set(l.strip() for l in lines if l.strip() and not l.startswith("#"))
    missing = [rel for rel in todo if "source/core/" + rel not in present]
    if not missing:
        return 0
    # 豁免件 hygiene：不得已在清单里（豁免 = 整机不入打包链）
    for rel in EXEMPTIONS:
        if "source/core/" + rel in present:
            fail("豁免件 %s 已在 assets/legacy-assets.txt——与对账门不变式 3 冲突，"
                 "先人工裁决移除" % rel)
    block = ["", "# 装饰素材全族（issue #459）：nc_data.php item_info 各条 asset_id.m",
             "# 经 assets 表解出的 module/ui/farm/diy/<n>.swf 非豁免全件——背景/房子/",
             "# 栅栏/狗屋四类装饰的预览、购买、场景装配全走这一条加载链",
             "#（BackgroundModel.buildDecor → idToDiyUrl2 → RSLLoader → LocalSwfLoader），",
             "# 缺一件 = 该件装饰买了/预览了画面不变。豁免 5 件（missing 627/669、",
             "# corrupt 265、pipeline 62/64）不入打包链，逐件证据见",
             "# test/DecorAssetReconcileTest.hx 豁免登记。库 id 为 diy_<n>（裸数字与",
             "# module/ui/flower/ 撞库，board_ 先例消歧，映射侧 LocalSwfLoader.",
             "# libraryIdForUrl）。与 libraries.xml 同 commit 增删，生成器",
             "# tools/gen_decor_libs.py："]
    block += ["source/core/" + rel for rel in missing]
    with open(path, "a", encoding="utf-8") as fh:
        fh.write("\n".join(block) + "\n")
    return len(missing)


# 转换重量序（implement visit 2，#459 预算面）：装饰块的声明顺序 = lime/swf
# 串行 in-process 转换顺序（AssetHelper.processLibraries 按文档序逐库转，堆随
# 已转库数单调劣化——microbuild.py 文档实证 4656 库 in-process 累积 8.7GB RSS），
# 也是 microbuild 并行转换的派单顺序（convert_all 按 libraries.xml 扫描序入队）。
# 重件先转两头受益：串行路径重件在堆还小（劣化因子 ~1）时转完，总成本最低
#（重排不等式：劣化因子单调增 ⇒ 重量级降序最优）；并行路径 diy/59（无争用
# 388s 单件，超线性病型——见 DecorAssetReconcileTest 豁免登记末注）第一秒开工，
# 否则它排在 4600+ 件之后启动、单件即成关键路径尾巴裸烧 6.5 分钟。
# 重量级来源 = write-tests visit 3 全量转换普查（neko run.n process 逐件实测）
# 的 CPU top5；其余 724 件合计 ~187s（均值 0.26s/件），相互间顺序无足轻重，
# 数字升序保持确定性。
HEAVY_FIRST = [59, 1, 74, 16, 49]


def decor_sort_key(rel):
    """重件在前（HEAVY_FIRST 序），其余数字升序——确定性、幂等。"""
    n = int(rel.rsplit("/", 1)[-1][:-4])
    if n in HEAVY_FIRST:
        return (0, HEAVY_FIRST.index(n), 0)
    return (1, 0, n)


# 装饰条目的精确形状（换行内单条、无额外属性）。宽配 id="diy_\d+" 形状不符
# 的条目必须 loud fail——canonicalize 按精确形状剥离，漏剥的异形条目会在
# 重插后变成同路径双声明（撞库温床，对账门不变式 2 红）。
DECOR_ENTRY_RE = re.compile(
    r'^    <library path="assets/legacy/source/core/module/ui/farm/diy/(\d+)\.swf"'
    r' id="diy_\d+" />$')
DECOR_ANY_RE = re.compile(r'<library\b[^>]*\bid="diy_\d+"')


def update_libraries(todo):
    """libraries.xml：① 既有 id=\"1\"..\"4\" 改名 diy_1..diy_4（path 行 exact
    匹配替换——并存是撞库温床，issue #459 原文「同步改……现有的 4 个 id」）；
    ② 装饰块 canonicalize（幂等）：全部剥离现有装饰块（≥2 条连续装饰条目的
    run + 「装饰素材全族」注释块），按 decor_sort_key 重排到 <project> 之后
    文件最前——转换顺序即声明顺序，重件先转的 why 见 HEAVY_FIRST 头注。
    diy_1..diy_4 四件留在原叙事组不动（它们是 V2 加载链/启动装饰链注释的
    指涉对象，且位置本就在文件前 2%）；③ 缺声明的补进 canonical 块。"""
    path = os.path.join(ROOT, "libraries.xml")
    text = open(path, encoding="utf-8").read()
    renamed = 0
    # ① 改名旧四件（exact 行匹配，防误伤别的 id）
    for n in (1, 2, 3, 4):
        old = '<library path="assets/legacy/source/core/module/ui/farm/diy/%d.swf" id="%d" />' % (n, n)
        new = '<library path="assets/legacy/source/core/module/ui/farm/diy/%d.swf" id="diy_%d" />' % (n, n)
        if new in text:
            continue  # 重跑幂等：已改名
        if old in text:
            text = text.replace(old, new, 1)
            renamed += 1

    # 豁免件 hygiene：不得已声明
    for rel in EXEMPTIONS:
        eid = "diy_" + rel.rsplit("/", 1)[-1][:-4]
        if re.search(r'<library\b[^>]*\bid="%s"' % eid, text):
            fail("豁免件 %s 已有 libraries.xml 声明（id=%s）——与对账门不变式 2 冲突，"
                 "先人工裁决移除" % (rel, eid))

    # ② canonicalize：剥离现有装饰块再按重量序重插到文件最前
    lines = text.split("\n")
    # 异形装饰条目 loud fail（剥离漏网 = 重插后双声明）
    for ln in lines:
        if DECOR_ANY_RE.search(ln) and not DECOR_ENTRY_RE.match(ln):
            fail("装饰条目形状异形（非单行无属性精确形），canonicalize 会漏剥：%s" % ln.strip())
    # 找连续装饰条目的 run。canonical 块 = 唯一的长 run（≥10 条）；短 run
    #（V2/启动链叙事组的 diy_2/3/4 三连这类）是注释指涉对象，留在原位。
    # 长 run 不止一处 = 布局异常，拒绝猜测
    short_runs = []
    long_runs = []
    cur = []
    for i, ln in enumerate(lines):
        if DECOR_ENTRY_RE.match(ln):
            cur.append(i)
        else:
            if cur:
                (long_runs if len(cur) >= 10 else short_runs).append(cur)
            cur = []
    if cur:
        (long_runs if len(cur) >= 10 else short_runs).append(cur)
    if len(long_runs) > 1:
        fail("装饰块长 run（≥10 条）不止一处（%d 处）——先人工归并，canonicalize 拒绝猜测"
             % len(long_runs))
    runs = long_runs

    in_place = []  # diy_1..diy_4 等留在叙事组的单件（run<2 不进剥离域）
    stripped = []
    if runs:
        run = runs[0]
        stripped = [int(DECOR_ENTRY_RE.match(lines[i]).group(1)) for i in run]
        drop = set(run)
        # 剥 run 前的「装饰素材全族」注释块（连续注释行段内含该字样的整段）
        j = run[0] - 1
        while j >= 0 and lines[j].strip() == "":
            j -= 1
        # 注释段尾行应以 --> 收尾；向上走到 <!-- 行
        if j >= 0 and lines[j].rstrip().endswith("-->"):
            k = j
            while k >= 0 and "<!--" not in lines[k]:
                k -= 1
            if k >= 0 and "装饰素材全族" in "\n".join(lines[k:j + 1]):
                drop.update(range(k, j + 1))
        # 空行归一：剥掉区间后若相邻两侧皆空行，多剥一行（库文件风格 = 无连续空行）
        lo = min(drop)
        hi = max(drop)
        if lo - 1 >= 0 and hi + 1 < len(lines) \
                and lines[lo - 1].strip() == "" and lines[hi + 1].strip() == "":
            drop.add(hi + 1)
        lines = [ln for i, ln in enumerate(lines) if i not in drop]
    # 单件装饰条目（diy_1..diy_4 叙事组位）留在原地，不进 canonical 块
    in_place = [int(DECOR_ENTRY_RE.match(ln).group(1))
                for ln in lines if DECOR_ENTRY_RE.match(ln)]

    # canonical 块内容 = 已剥条目 + 缺声明条目（重件序）。
    # declared/missing 必须在剥离**之前**的原文上算——剥离后全部已剥 id
    # 都不在 declared，会被 missing 重计一遍（双份入库，撞库）
    declared_pre = set(re.findall(r'<library\b[^>]*\bid="([^"]+)"', text))
    missing = [rel for rel in todo
               if "diy_" + rel.rsplit("/", 1)[-1][:-4] not in declared_pre]
    block_nums = sorted(stripped + [int(rel.rsplit("/", 1)[-1][:-4]) for rel in missing],
                        key=lambda n: decor_sort_key("x/%d.swf" % n))
    added = len(missing)

    if block_nums and (runs or missing):
        block = ["    <!-- 装饰素材全族（issue #459）：nc_data.php item_info asset_id.m 解出的",
                 "         module/ui/farm/diy/<n>.swf 非豁免全件（diy_1..diy_4 四件除外——它们",
                 "         留在下方 V2/启动链叙事组原位，是各组注释的指涉对象）。消费链",
                 "         BackgroundModel.buildDecor 逐槽 idToDiyUrl2 → RSLLoader 组加载整 swf",
                 "         根时间轴（不逐符号取件，无 shim/dceAnchor 义务）；库 id diy_<n>（裸数字",
                 "         与 module/ui/flower/ 数字文件名撞库——board_ 先例目录前缀消歧，映射侧",
                 "         shim/LocalSwfLoader.libraryIdForUrl 同款）。旧四件 id=\"1\"..\"4\" 同批",
                 "         改名 diy_1..diy_4（改名非并存，并存是撞库温床）。豁免 5 件不入打包链",
                 "         （missing 627/669、corrupt 265、pipeline 62/64），逐件证据见",
                 "         test/DecorAssetReconcileTest.hx 豁免登记；diy/59 转换病型慢（~388s）但",
                 "         可转换，按 issue「不要自行只打包一部分」照常入库。不 preload：原版为",
                 "         运行期按需网络加载。块位置与块内顺序是构建预算面（非排版偏好）：声明",
                 "         顺序 = lime/swf 串行转换顺序（堆随已转库数劣化）= microbuild 并行派单",
                 "         顺序——重件（59/1/74/16/49，write-tests 转换普查 CPU top5）在堆最小",
                 "         时先转、并行时第一秒开工，why 详 tools/gen_decor_libs.py HEAVY_FIRST",
                 "         头注。与 assets/legacy-assets.txt 同 commit 增删，生成器",
                 "         tools/gen_decor_libs.py（幂等，重跑只补差集） -->"]
        for n in block_nums:
            block.append('    <library path="assets/legacy/source/core/module/ui/farm/diy/%d.swf"'
                         ' id="diy_%d" />' % (n, n))
        # 插到 <project> 行之后（文件最前；该行与后续内容间的空行由块尾自带）
        out = []
        inserted = False
        for ln in lines:
            out.append(ln)
            if not inserted and ln.strip() == "<project>":
                out.append("")
                out.extend(block)
                inserted = True
        if not inserted:
            fail("libraries.xml 缺 <project> 行")
        text2 = "\n".join(out)
    else:
        text2 = "\n".join(lines)

    if text2 != text:
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(text2)
    return renamed, added


# 帧级动作面已裁决登记（frame-scripts.md 例外三，#459）：这两件的 DoABC
# 已经逐 op 直解裁决完毕，重跑生成器不再当未裁决命中报红——只有新出现的
# 命中（家族域扩大带入新件）才需要人工走登记纪律
ADJUDICATED_FRAME_HITS = {
    "module/ui/farm/diy/45.swf": "五 op 空壳构造器（OThis/OScope/OThis/OConstructSuper/ORetVoid），"
                                 "无行为可补——不登记",
    "module/ui/farm/diy/213.swf": "文档类 frame1 = bg_mc/mask_mc cacheAsBitmap+mask 配对，"
                                  "走 shim/Diy213MaskWiring 接线胶水路（原语通道不适配声明存取器，"
                                  "扩枚举破 append-only 穷尽式 switch）",
}


def audit_frame_scripts(todo):
    """装饰 swf 的帧级动作面清查（frame-scripts.md「登记纪律」①）：
    逐件 tag 流走查 DoABC(72/82)/DoAction(12)/DoInitAction(59) 计数 + 根
    ShowFrame 帧数。装饰是**整个根时间轴**的直接消费者——根轴多帧或有帧
    动作的件要进 FrameScriptCompensation（symbolKey 空串）或上报。
    纯 python 结构走查（zlib 解压 + 标签流），与 swf_code_audit.py 同形。
    命中扣 ADJUDICATED_FRAME_HITS 里已裁决的——裁决理由写进登记行，
    未裁决的新命中才报红（exit 1）。"""
    import struct
    import zlib

    def scan(path):
        data = open(path, "rb").read()
        if data[:3] == b"CWS":
            body = data[:8] + zlib.decompress(data[8:])
        elif data[:3] == b"FWS":
            body = data
        else:
            return None
        nb = body[8]
        nbits = nb >> 3
        p = 8 + (5 + 4 * nbits + 7) // 8 + 4
        acc = {"abc": 0, "doaction": 0, "doinit": 0, "showframe": 0, "sprite": 0}

        def walk(buf, depth):
            q, n = 0, len(buf)
            while q + 2 <= n:
                v = struct.unpack("<H", buf[q:q + 2])[0]
                code, ln = v >> 6, v & 0x3F
                q += 2
                if ln == 0x3F:
                    ln = struct.unpack("<I", buf[q:q + 4])[0]
                    q += 4
                if code == 0:
                    break
                if code in (72, 82):
                    acc["abc"] += 1
                elif code == 12:
                    acc["doaction"] += 1
                elif code == 59:
                    acc["doinit"] += 1
                elif code == 1:
                    acc["showframe"] += 1
                elif code == 39:
                    acc["sprite"] += 1
                    if depth < 5:
                        walk(buf[q + 4:q + ln], depth + 1)
                q += ln

        walk(body[p:], 0)
        return acc

    flagged = []
    adjudicated = []
    multi = []
    for rel in todo:
        path = os.path.join(DEPLOY_CORE, rel)
        acc = scan(path)
        if acc is None:
            flagged.append((rel, "非 swf 签名"))
            continue
        if acc["abc"] or acc["doaction"] or acc["doinit"]:
            mark = "abc=%d doaction=%d doinit=%d" % (acc["abc"], acc["doaction"], acc["doinit"])
            if rel in ADJUDICATED_FRAME_HITS:
                adjudicated.append((rel, mark))
            else:
                flagged.append((rel, mark))
        if acc["showframe"] > 1:
            multi.append((rel, acc["showframe"]))
    return flagged, adjudicated, multi


def main():
    swfs = extract_decor_swfs()
    if len(swfs) != 734:
        fail("提取数 %d ≠ 734（issue #459 普查锚；提取域变了先人工核对）" % len(swfs))
    # 豁免分面：missing 两件必须确实无文件；corrupt/pipeline 必须有文件
    for rel, cls in EXEMPTIONS.items():
        exists = os.path.exists(os.path.join(DEPLOY_CORE, rel))
        if cls == "missing" and exists:
            fail("missing 豁免件 %s 在部署包里出现了——删登记入库（豁免腐化）" % rel)
        if cls in ("corrupt", "pipeline") and not exists:
            fail("%s 豁免件 %s 文件不在了——重分类 missing（豁免腐化）" % (cls, rel))
    todo = [rel for rel in swfs
            if rel not in EXEMPTIONS and os.path.exists(os.path.join(DEPLOY_CORE, rel))]
    absent = [rel for rel in swfs
              if rel not in EXEMPTIONS and not os.path.exists(os.path.join(DEPLOY_CORE, rel))]
    if absent:
        fail("非豁免件缺文件 %d 件（新的「配置里有、包里没有」）：%s——"
             "先补文件或扩豁免登记（显式裁决）" % (len(absent), absent[:5]))

    renamed, added = update_libraries(todo)
    manifest_added = update_manifest(todo)
    flagged, adjudicated, multi = audit_frame_scripts(todo)

    print("gen_decor_libs: 提取 %d 件，豁免 %d 件，入库域 %d 件"
          % (len(swfs), len(EXEMPTIONS), len(todo)))
    print("  libraries.xml 改名：%d 条（id=\"1\"..\"4\" → diy_1..diy_4）" % renamed)
    print("  libraries.xml 追加：%d 条" % added)
    print("  legacy-assets.txt 追加：%d 行" % manifest_added)
    if multi:
        print("  根时间轴多帧（>1 ShowFrame）：%d 件——无脚本时靠结构推进零补偿义务" % len(multi))
        for rel, nf in multi[:10]:
            print("    %s 帧数=%d" % (rel, nf))
    for rel, mark in adjudicated:
        print("  帧级动作面已裁决（不重报）：%s: %s——%s" % (rel, mark, ADJUDICATED_FRAME_HITS[rel]))
    if flagged:
        print("!! 帧级动作面新命中 %d 件（DoABC/DoAction/DoInitAction）——"
              "须人工按 frame-scripts.md 登记纪律裁决（补偿登记或立项翻译），"
              "裁决后进 ADJUDICATED_FRAME_HITS 登记：" % len(flagged))
        for rel, what in flagged:
            print("    %s: %s" % (rel, what))
        sys.exit(1)
    print("  帧级动作面：无未裁决命中（swf_code_audit 同口径复核）")
    print("ok")


if __name__ == "__main__":
    main()
