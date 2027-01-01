# -*- coding: utf-8 -*-
"""告示牌素材全族入库生成器（issue #509，一次性工具；gen_decor_libs.py
（#459）同款生成脚本与对账写法——issue #509 原文「沿用它的生成脚本和对账
写法」，但提取域不同：装饰是 item_info 各条 asset_id.m 的折叠键，看板是
<boards> 段各条 asset_id 的字符串直键，豁免登记也各归各的对账门，故另立
脚本不并进 gen_decor_libs.py）。

为什么存在：告示牌 swf 的消费链有两条，都从 boards 配置出发——
GetCropID.idToBoardUrl（GetCropID.as:739-772）按牌子 id 查 boards 的
asset_id、经 assets 表解出 `$url/module/ui/farm/diy/board/<n>.swf`：
  1) 告示牌页格子：BoardRenderItem.set data（BoardRenderItem.as:71-77）→
     MaterialProxy.loadBillBoard——原版裸 Loader 网络加载，本部署必须走
     shim/LocalSwfLoader 本地库（// issue #509，映射侧 libraryIdForUrl 的
     diy/board/ 特判 → 库 id board_<n>）；
  2) 农场左侧木牌：BackgroundModel 的 DECOR_BILLBOARD 分支（BackgroundModel.hx:116、
     :172）同 URL 场景侧加载。
#509 之前只打包 board/1.swf（issue #8 时代按快照 uid=1 的 activeItem 补的
单件）——「配置里有、包里没打包」缺口：页里换牌格子空白、场景木牌不变。

权威域 = nc_data.php <boards> 段（source/core/source/xml/mod/nc_data.php
:5974-6014）35 条各 asset_id 经 assets 表解出的 .swf src（按 src 去重——
35 条 write-tests 普查互不相同，去重是防未来配置加重复条）。部署目录
module/ui/farm/diy/board/ 逐文件核对 34 件 swf（1..18、90020..90032、
90473..90475；另有 20 件 .png 小图非本族 swf 义务），35 引 34 在 1 缺。

豁免一件（与 test/BoardAssetReconcileTest.hx 的 EXEMPTIONS 登记必须逐件
一致——对账门不变式 4 把两边钉死）：
  missing（配置引用、部署包无文件）：90019——boards 90019（:5995）→
    asset 4227（:2293）diy/board/90019.swf，部署包无此文件，原版网络加载
    同样 404、这一格本来就没有图（issue #509 原文「原版这一格也没有图」），
    零保真债。

生成物（幂等，可重跑；已有条目只补差集）：
  1. libraries.xml：board_1（issue #8 叙事组）之后插「告示牌全族（issue
     #509）」注释块 + 逐件 <library path id="board_<n>">（不 preload：
     原版按需网络加载；整根时间轴消费，无 shim/锚义务）。重跑
     canonicalize：既有 #509 块整段剥离后按数字升序重建（与 gen_decor_libs
     同款，防条目散落序漂）。
  2. assets/legacy-assets.txt：缺行按组注释 + 数字升序追加。
两文件必须同 commit 生效（CLAUDE.md）。对账门 test/BoardAssetReconcileTest.hx
（write-tests 先行）：提取逻辑两边独立实现（本脚本 Python/测试 Haxe），
得出同一 34 件入库集（35 配置 - 1 豁免）才对账有意义。

用法：python3 tools/gen_board_libs.py    （仓库根，幂等重跑只补差集）
"""

import os
import re
import sys
import json

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NC_DATA = os.path.join(ROOT, "legacy", "deploy", "QFarmFlash",
                       "source", "core", "source", "xml", "mod", "nc_data.php")
DEPLOY_CORE = os.path.join(ROOT, "legacy", "deploy", "QFarmFlash", "source", "core")

# 豁免登记：与 test/BoardAssetReconcileTest.hx EXEMPTIONS 逐件同集（对账门
# 不变式 4 钉死两边一致；扩豁免必须先重写测试的计数钉——未普查先豁免 =
# 无据放水）
EXEMPTIONS = {
    "module/ui/farm/diy/board/90019.swf": "missing",  # 部署包无文件
}

# board_1 声明行（issue #8 叙事组的锚，精确整行匹配）
BOARD1_LINE = ('    <library path="assets/legacy/source/core/module/ui/'
               'farm/diy/board/1.swf" id="board_1" />')

# 告示牌条目的精确形状（换行内单条、无额外属性）。形状不符的条目必须
# loud fail——canonicalize 按精确形状剥离，漏剥的异形条目会在重插后变成
# 同路径双声明（撞库温床，对账门不变式 2 红）。
BOARD_ENTRY_RE = re.compile(
    r'^    <library path="assets/legacy/source/core/module/ui/farm/diy/board/(\d+)\.swf"'
    r' id="board_\d+" />$')
BOARD_ANY_RE = re.compile(r'<library\b[^>]*\bid="board_\d+"')
BOARD_DECL_RE = re.compile(
    r'<library path="assets/legacy/source/core/module/ui/farm/diy/board/(\d+)\.swf"'
    r' id="board_(\d+)"')

GROUP_MARK = "告示牌全族（issue #509）"


def fail(msg):
    sys.stderr.write("gen_board_libs: %s\n" % msg)
    sys.exit(1)


def extract_board_swfs():
    """nc_data.php → <boards> 段各条 asset_id 经 assets 表解出的 swf
    部署相对路径集（按 src 去重，数字升序）。
    提取逻辑与 BoardAssetReconcileTest 独立实现（Python vs Haxe）——
    两份独立推导得出同一结论是「对账」的意义本身。"""
    text = open(NC_DATA, encoding="utf-8", errors="replace").read()
    # assets 表：<asset id="…" src="…"/>，单遍 split 切片（matchedRight 循环
    # 在 MB 级文本上是 O(n²)，lessons 2026-12-30 条）
    table = {}
    for piece in text.split('<asset id="')[1:]:
        m = re.match(r'^([0-9]+)" src="([^"]+)"/>', piece)
        if m:
            table[m.group(1)] = m.group(2)
    # boards 段 JSON
    tag = text.find('<boards type="json">')
    if tag == -1:
        fail("nc_data.php 缺 <boards type=\"json\"> 段")
    cdata = text.index("<![CDATA[", tag) + len("<![CDATA[")
    end = text.index("]]>", cdata)
    root = json.loads(text[cdata:end])
    boards = root.get("boards")
    if not isinstance(boards, list):
        fail("boards 段解析不出数组")
    seen = {}
    for b in boards:
        aid = b.get("asset_id")
        if aid is None:
            continue
        src = table.get(str(aid))
        if not src or not src.endswith(".swf"):
            continue
        rel = src[len("$url/"):] if src.startswith("$url/") else src
        seen.setdefault(rel, True)
    swfs = sorted(seen.keys(), key=lambda p: int(p.rsplit("/", 1)[-1][:-4]))
    return swfs


def update_manifest(todo):
    """assets/legacy-assets.txt 末尾追加缺行（组注释 + 数字升序）。
    todo 必须已是豁免外集（main 传入；豁免件整机不入打包链）。"""
    path = os.path.join(ROOT, "assets", "legacy-assets.txt")
    lines = open(path, encoding="utf-8").read().splitlines()
    present = set(l.strip() for l in lines if l.strip() and not l.startswith("#"))
    missing = [rel for rel in todo if "source/core/" + rel not in present]
    # 豁免件 hygiene：不得已在清单里（豁免 = 整机不入打包链）
    for rel in EXEMPTIONS:
        if "source/core/" + rel in present:
            fail("豁免件 %s 已在 assets/legacy-assets.txt——与对账门不变式 3 冲突，"
                 "先人工裁决移除" % rel)
    if not missing:
        return 0
    block = ["", "# 告示牌全族（issue #509）：nc_data.php <boards> 段（:5974-6014）35 条",
             "# 各条 asset_id 经 assets 表解出的 module/ui/farm/diy/board/<n>.swf 非",
             "# 豁免全件——告示牌页格子（BoardRenderItem → MaterialProxy.",
             "# loadBillBoard → LocalSwfLoader 本地库）与农场左侧木牌",
             "#（BackgroundModel DECOR_BILLBOARD 分支）两条消费链都按",
             "# GetCropID.idToBoardUrl 取同一 URL，缺一件 = 换那个牌子格子空白、",
             "# 场景木牌不变。豁免 1 件（missing 90019：部署包无文件，原版这一格",
             "# 也没有图）不入打包链，逐件证据见",
             "# test/BoardAssetReconcileTest.hx 豁免登记。库 id 为 board_<n>",
             "#（纯数字文件名与 diy/、flower/ 撞库，board_1 先例目录前缀消歧，",
             "# 映射侧 LocalSwfLoader.libraryIdForUrl 的 diy/board/ 特判）。与",
             "# libraries.xml 同 commit 增删，生成器 tools/gen_board_libs.py："]
    block += ["source/core/" + rel for rel in missing]
    with open(path, "a", encoding="utf-8") as fh:
        fh.write("\n".join(block) + "\n")
    return len(missing)


def update_libraries(todo):
    """libraries.xml：board_1 之后 canonicalize「告示牌全族（issue #509）」块
    （幂等）：已有块整段剥离（注释块 + 紧随的连续告示牌条目 run），按数字
    升序重建插回 board_1 行后；缺声明的进块。board_1 本身留在 issue #8
    叙事组原位（该组注释的指涉对象；对账门只钉「每路径恰一条 id 正确」，
    不钉它所在的注释组）。返回本次新声明条数。"""
    path = os.path.join(ROOT, "libraries.xml")
    text = open(path, encoding="utf-8").read()

    # 豁免件 hygiene：不得已声明
    for rel in EXEMPTIONS:
        eid = "board_" + rel.rsplit("/", 1)[-1][:-4]
        if re.search(r'<library\b[^>]*\bid="%s"' % eid, text):
            fail("豁免件 %s 已有 libraries.xml 声明（id=%s）——与对账门不变式 2 冲突，"
                 "先人工裁决移除" % (rel, eid))

    lines = text.split("\n")
    # 异形告示牌条目 loud fail（剥离漏网 = 重插后双声明）
    for ln in lines:
        if BOARD_ANY_RE.search(ln) and not BOARD_ENTRY_RE.match(ln):
            fail("告示牌条目形状异形（非单行无属性精确形），canonicalize 会漏剥：%s"
                 % ln.strip())

    # 剥离既有 #509 块：注释段（含 GROUP_MARK）+ 紧随其后连续的告示牌条目
    # run + 块前紧邻的一行空行（块重建时自带前导空行，不剥会每跑多一行）。
    # board_1（issue #8 叙事组）不进剥离域。
    drop = set()
    i = 0
    n = len(lines)
    while i < n:
        if "<!--" in lines[i] and GROUP_MARK in lines[i]:
            j = i
            while j < n and "-->" not in lines[j]:
                j += 1
            if j >= n:
                fail("「%s」注释块没有 --> 收尾" % GROUP_MARK)
            k = j + 1
            while k < n and BOARD_ENTRY_RE.match(lines[k]):
                k += 1
            lo = i - 1 if i - 1 >= 0 and lines[i - 1].strip() == "" else i
            drop.update(range(lo, k))
            i = k
        else:
            i += 1

    stripped_nums = {int(BOARD_ENTRY_RE.match(lines[idx]).group(1))
                     for idx in drop if BOARD_ENTRY_RE.match(lines[idx])}

    # 全文声明普查：path 号位必须 == id 号位；块外散件（既不在 #509 块也不
    # 是 board_1）重插后会双声明，loud fail 让人先归并
    for pnum, inum in BOARD_DECL_RE.findall(text):
        if pnum != inum:
            fail("告示牌声明 path/id 号位错位：board/%s.swf 挂 id=board_%s" % (pnum, inum))
    declared_all = {int(pnum) for pnum, _ in BOARD_DECL_RE.findall(text)}
    outside = declared_all - stripped_nums - {1}
    if outside:
        fail("告示牌条目声明在 #509 块外散落（board_%s）——先人工归并进块再跑"
             % sorted(outside))

    kept = [ln for idx, ln in enumerate(lines) if idx not in drop]

    # 重建块内容 = todo 非豁免全件（数字升序；board_1 留叙事组不重插）
    entries = [rel for rel in todo
               if rel not in EXEMPTIONS
               and int(rel.rsplit("/", 1)[-1][:-4]) != 1]
    block = [""]
    block += ["    <!-- %s：nc_data.php <boards> 段（:5974-6014）35 条各条" % GROUP_MARK,
              "         asset_id 经 assets 表解出的",
              "         module/ui/farm/diy/board/<n>.swf 非豁免全件（board_1 在上方",
              "         issue #8 叙事组）——告示牌页格子（BoardRenderItem →",
              "         MaterialProxy.loadBillBoard，// issue #509 换 LocalSwfLoader",
              "         走本地库）与农场左侧木牌（BackgroundModel DECOR_BILLBOARD",
              "         分支）两条消费链都按 GetCropID.idToBoardUrl 取同一 URL。",
              "         库 id board_<n>（纯数字文件名与 diy/、flower/ 撞库——board_1",
              "         先例目录前缀消歧，映射侧 shim/LocalSwfLoader.libraryIdForUrl",
              "         的 diy/board/ 特判）。豁免 1 件：90019 部署包无文件（boards",
              "         90019（nc_data.php:5995）→ asset 4227（:2293），原版这一格",
              "         同样 404 没有图），证据见 test/BoardAssetReconcileTest.hx",
              "         豁免登记。不 preload：原版为运行期按需网络加载。与",
              "         assets/legacy-assets.txt 同 commit 增删，生成器",
              "         tools/gen_board_libs.py（幂等，重跑只补差集） -->"]
    for rel in entries:
        num = rel.rsplit("/", 1)[-1][:-4]
        block.append('    <library path="assets/legacy/source/core/%s" id="board_%s" />'
                     % (rel, num))

    if BOARD1_LINE not in kept:
        fail("libraries.xml 缺 board_1 锚行（issue #8 叙事组）——先核对锚行形状")
    at = kept.index(BOARD1_LINE) + 1
    kept[at:at] = block

    out = "\n".join(kept)
    if kept and kept[-1] != "":
        out += "\n"
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(out)
    entry_nums = {int(rel.rsplit("/", 1)[-1][:-4]) for rel in entries}
    return len(entry_nums - stripped_nums)


def main():
    todo = extract_board_swfs()
    # 提取域 sanity：35 条（对账门不变式 1 的计数钉同源；变了说明配置或
    # 提取逻辑变了，先人工裁决）
    if len(todo) != 35:
        fail("boards 提取数 %d != 35（nc_data.php <boards> 段普查数）——配置或"
             "提取逻辑变了，先核对" % len(todo))
    if set(EXEMPTIONS) - set(todo):
        fail("豁免登记有条目不在提取结果里（%s）——登记朽坏或提取域漂移"
             % str(sorted(set(EXEMPTIONS) - set(todo))))
    nonexempt = [rel for rel in todo if rel not in EXEMPTIONS]
    # 部署包缺文件核对：非豁免件必须在（豁免件不在是 missing 的前提）
    for rel in nonexempt:
        if not os.path.exists(os.path.join(DEPLOY_CORE, rel)):
            fail("非豁免件 %s 在部署包缺失——要么补文件要么扩豁免（须重写对账门"
                 "计数钉并附普查证据），不要静默跳过" % rel)

    n_manifest = update_manifest(nonexempt)
    n_libraries = update_libraries(nonexempt)
    print("gen_board_libs: 提取 %d 件（豁免 %d 件：90019 missing）"
          % (len(todo), len(EXEMPTIONS)))
    print("gen_board_libs: assets/legacy-assets.txt 补 %d 行" % n_manifest)
    print("gen_board_libs: libraries.xml 新增声明 %d 条" % n_libraries)
    print("gen_board_libs: 完成（幂等：重跑零 diff）")


if __name__ == "__main__":
    main()
