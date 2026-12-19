# -*- coding: utf-8 -*-
"""牧场素材族帧脚本补偿登记 + 五族入库三件套生成器（issue #249）。

为什么存在：issue #249 的第 2/4 步——五族 swf 入库（清单行 + libraries.xml
声明同 commit 生效）与实义帧脚本按 #58 符号 shim 惯例补偿。登记数据量大
（1622 行）且全部来自机械提取的权威数据，手抄必然抄错；本脚本按
test/fixtures/pasture-frame-scripts.json（write-tests 阶段对 1139 个候选
swf 的 DoABC 全量提取产物，逐行 cite = 字节码 op 流原文）生成登记表，并按
test/PastureMaterialLibrariesTest.hx 同款枚举（部署目录是权威清单）补齐
入库三件套的缺行。

生成物（幂等，可重跑）：
  1. src/shim/PastureFrameScriptRegistry.hx——1622 行登记**整体重写**。
     行内注释照抄 fixture 的 cite 字段（脚本体出处）。actions 串形态即
     FrameScriptAction 构造表达式原文：门禁测试
     test/shim/PastureFrameScriptCompensationTest.hx 的 actionString 用同
     一套拼写逐行比对，串形态只承载同一性语义。
     分块形状（issue #265）：rows() 不再返回单体巨型数组字面量——1622
     项单函数字面量被 hxcpp 编成一个巨型 .cpp 函数，android armv7 debug
     的 clang-17 编译时段错误（signal 11 → obj 缺失链接红，实证
     android CI run 50293582526；web/eval/html5 不走 cpp 全绿，cpp typer
     扫描也绿——类型没错，是编译器资源崩）。改成 rows() 纯 concat 若干
     chunkN() 分块函数（每块 ≤ CHUNK_TARGET 行，边界纯机械切分，登记
     行序与内容和单体版逐字节一致）。
  2. assets/legacy-assets.txt 追加缺行（五族分组注释；已有行跳过）。
  3. libraries.xml 追加缺 <library> 声明（不 preload：原版按需网络加载；
     a6291_1 的 preload 是 V1 探路遗留的唯一既有例外，本脚本跳过已声明
     id，不会碰它）。

2/3 必须同 commit 生效（libraries.xml 指向的文件不存在时构建红）；入库
对账门 test/PastureMaterialLibrariesTest.hx，登记门
test/shim/PastureFrameScriptCompensationTest.hx（1622 行四元组精确匹配，
#58 完成标准 3 同款：删一条登记即红）。接线（一次性手写，不归本脚本）：
FrameScriptCompensation.entriesFor 合查 pastureEntries ← rows()。

用法：python3 tools/gen_pasture_frame_registry.py    （仓库根，幂等重跑）
"""

import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEPLOY = os.path.join(ROOT, "legacy", "deploy", "QFarmFlash", "source", "core", "module")
FIXTURE = os.path.join(ROOT, "test", "fixtures", "pasture-frame-scripts.json")

# 入库族（与 test/PastureMaterialLibrariesTest.hx 的 ingestList 同一枚举：
# 三个目录全收 + 六个单件 + wild 目录减四模块）。path 相对
# legacy/deploy/QFarmFlash/，id = 文件名去 .swf。
INGEST_DIRS = [
    "mc/farm/product",  # 293：ProductContainer getMaterial("Product"+id)
    "mc/farm/aswf",     # 594：Animal.hx:413 getMaterial("Animal_"+type+"_"+d)
    "mc/farm/hunter",   # 13：Pasturelands.hx:705 Hunter_<id>
]
INGEST_SINGLES = [
    "mc/farm/intel/intel_134.swf",            # mc_main.php:36 + GrassCutter Grass_<bg>
    "mc/main/upgrade_v_1.swf",               # mc_main.php:30 + AniScene Upgrade<level>
    "mc/main/task_v_1.swf",                  # mc_main.php:29 + MainCommand.hx:2344
    "mc/main/title_v_7.swf",                 # mc_main.php:25 启动物料
    "mc/main/updateDen/updataDen_v_7.swf",    # mc_main.php:112 + ResearchWin
    "mc/main/updateDen/firstIn_v_2.swf",     # mc_main.php:112 + ResearchFirstOpen
]
WILD_DIR = "mc/farm/wild"
WILD_EXCLUDED_MODULES = [
    "WildShell_v_33.swf", "WildScene_v_25.swf", "ToolScene_v_24.swf", "WildShellNc_v_5.swf",
]

# 单分块函数的行数上限（issue #265）：1622 项单体字面量炸 clang-17 armv7
# debug（signal 11，android CI run 50293582526）——250 是经验起点（1622→
# 7 块，单块 .cpp 函数体量降到约 1/6.5）；若 android CI 仍崩先对半（125）
# 再往上探。块边界纯机械切分：与族段无关，行序全局不动。
CHUNK_TARGET = 250

# fixture cite 的 swf 路径 → 登记表族段头（消费链出处一行；不对账全量见
# test/PastureMaterialLibrariesTest.hx 类头）。
FAMILY_HEADERS = {
    "mc/farm/aswf": "动物库族（Animal.hx:413 getMaterial(\"Animal_\"+type+\"_\"+d)，"
                    "GetCropID.getAnimalURL 按 stage 拼 _0/_1 两档；嵌套 _fla.* 时间轴的 "
                    "mov/stop 自报驱动 Animal.hx:467-468 状态机）",
    "mc/farm/wild": "野战素材族（#248 收编翻译的牧场壳/场景模块物料：weapon1-7 命中/结束上报、"
                    "wildanimal 悬停帧位、wild_ui 气泡族）",
    "mc/farm/hunter": "猎人族（Pasturelands.hx:705 requestClass(\"Hunter_\"+id)，"
                      "h_10 空体不在此列）",
    "mc/farm/intel": "割草族（GrassCutter.hx:149-154 Grass_<userMCBg>，嵌套时间轴回跳循环）",
    "mc/farm/product": "农产品族（ProductContainer.hx num setter + requestClass(\"Product\"+id)："
                       "frame1 stop 防越帧空转、frame2 件数文本 p.num.text = \"X\" + num）",
    "mc/main/updateDen": "研究院提示族（mc_main.php:112 updataDen/firstOpen，ResearchWin.hx:685）",
    "mc/main": "升级动画（AniScene.hx:62 getMaterial(\"Upgrade\"+level)，收尾自报 complete）",
}

def fail(msg):
    sys.stderr.write("gen_pasture_frame_registry: %s\n" % msg)
    sys.exit(1)


def ingest_list():
    """(相对部署包路径, 库 id) 全量，族序 + 族内升序；与测试 ingestList 同枚举。

    测试侧最终 sort 按整路径全局升序，本侧按族分组输出（块内注释可读性），
    集合与测试完全一致——门禁按行精确比对，与行序无关。
    """
    rows = []
    for d in INGEST_DIRS:
        entries = []
        for name in os.listdir(os.path.join(DEPLOY, d)):
            if name.endswith(".swf"):
                entries.append(("source/core/module/%s/%s" % (d, name), name[:-4]))
        entries.sort()
        rows.extend(entries)
    singles = []
    for rel in INGEST_SINGLES:
        stem = os.path.basename(rel)[:-4]
        singles.append(("source/core/module/%s" % rel, stem))
    rows.extend(singles)
    wild = []
    for name in os.listdir(os.path.join(DEPLOY, WILD_DIR)):
        if name.endswith(".swf") and name not in WILD_EXCLUDED_MODULES:
            wild.append(("source/core/module/%s/%s" % (WILD_DIR, name), name[:-4]))
    wild.sort()
    rows.extend(wild)
    return rows


def fixture_rows():
    with open(FIXTURE, encoding="utf-8") as fh:
        doc = json.load(fh)
    rows = doc["rows"]
    if len(rows) != 1622:
        fail("fixture 行数 %d ≠ 1622（write-tests 钉死的权威数据变了，先对账）" % len(rows))
    seen = set()
    for r in rows:
        key = (r["libraryId"], r["symbol"], r["frame"])
        if key in seen:
            fail("fixture (lib,symbol,frame) 键重复：%r" % (key,))
        seen.add(key)
        # cite 作行内注释：反斜杠、*/、换行都会破注释；libraryId/symbol 作
        # 双引号串字面量：内含引号/反斜杠会破串。actions 串里引号是构造
        # 实参的正常形态，不在此查（write-tests 已序列化校验拼写）。
        if chr(92) in r["cite"] or "*/" in r["cite"] or "\n" in r["cite"] or "\r" in r["cite"]:
            fail("cite 含注释不安全字符：%r" % r["cite"])
        for s in (r["libraryId"], r["symbol"]):
            if chr(92) in s or '"' in s:
                fail("字段含引号/反斜杠，不能逐字入 Haxe：%r" % s)
        for s in list(r["actions"]) + [r["cite"]]:
            if chr(92) in s:
                fail("action/cite 含反斜杠（emit 会引入非法转义）：%r" % s)
    return rows


def family_of(cite):
    """cite 前缀的 swf 部署路径 → 族键（目录段）。"""
    return cite.split()[0].rsplit("/", 1)[0]


def write_registry(rows):
    """src/shim/PastureFrameScriptRegistry.hx 整体重写（幂等由「整体重写」保证）。"""
    fam_counts = {}
    for r in rows:
        f = family_of(r["cite"])
        fam_counts[f] = fam_counts.get(f, 0) + 1

    # issue #265 分块：行序全局不动，纯机械切成 ≤ CHUNK_TARGET 行的块，
    # rows() 只做 concat——单体巨型字面量炸 clang-17 armv7（见 CHUNK_TARGET 注）。
    chunks = [rows[i:i + CHUNK_TARGET] for i in range(0, len(rows), CHUNK_TARGET)]

    lines = []
    a = lines.append
    a("package shim;")
    a("")
    a("import shim.FrameScriptCompensation.FrameScriptAction;")
    a("import shim.FrameScriptCompensation.FrameScriptEntry;")
    a("")
    a("/**")
    a(" * 牧场素材族帧脚本补偿登记（issue #249，%d 行）——机械生成，勿手改：" % len(rows))
    a(" * 数据源 test/fixtures/pasture-frame-scripts.json（write-tests 阶段对")
    a(" * 1139 个候选 swf 的 DoABC 全量提取产物），逐行 cite 字段（字节码 op")
    a(" * 流原文）照抄为行内注释——脚本体出处随行钉住。")
    a(" *")
    a(" * 行 = (libraryId, symbolKey, frame, actions) 四元组，frame 1 基（原版")
    a(" * addFrameScript 的 0 基实参 + 1，与 frameN 方法名 N 恒一致）；actions")
    a(" * 串形态即 FrameScriptAction 构造表达式原文（门禁测试的 actionString 序列化")
    a(" * 用同一套拼写逐行比对——串形态只承载同一性语义，行为正确性由 cite")
    a(" * 字节码原文与测试注释的人读核验保证）。")
    a(" *")
    a(" * 接线：FrameScriptCompensation.entriesFor 合查本表（pastureEntries ←")
    a(" * rows()；SymbolClass.attach → addFrameScript 回挂，机制与农场侧 #58 登记")
    a(" * 完全同款）。嵌套 _fla.* 时间轴符号不经 SymbolClass.bind，其登记行要等")
    a(" * 对应符号 shim/树遍历接线立项时才被查到（frame-scripts.md「符号立项时")
    a(" * 随符号补」约定），登记先行是 #249 收口的完成形态。")
    a(" *")
    a(" * 分流出处（三类不登记，逐类见测试头注）：空体（h_10 唯一）、")
    a(" * Security.allowDomain 平台原语（product/aswf 主轴 174 行）、mouse.swf")
    a(" * 死功能与 mc/submodule 16 件（class 级 AS3 归 main_swfs 收编裁决）。")
    a(" *")
    a(" * 分块形状（issue #265）：rows() 只做 concat，登记行分在 %d 个 chunkN()" % len(chunks))
    a(" * 函数里（每块 ≤ %d 行，边界纯机械切分——行序与内容和单体版逐字节" % CHUNK_TARGET)
    a(" * 一致，逐行 cite 注释随行保留）。原 rows() 单体返回 1622 项数组字面量，")
    a(" * hxcpp 把它编成一个巨型 .cpp 函数，android armv7 debug 下 clang-17 编译")
    a(" * 段错误（signal 11 → obj 缺失、链接红，android CI run 50293582526 实证；")
    a(" * web/eval/html5 不走 cpp 全绿、cpp typer 扫描也绿——类型没错，是编译器")
    a(" * 资源崩）。250 是经验起点：若 android CI 仍崩，对半后再试（生成器")
    a(" * CHUNK_TARGET 一处改）。")
    a(" *")
    a(" * 重跑：python3 tools/gen_pasture_frame_registry.py（本文件整体重写；")
    a(" * assets/legacy-assets.txt 与 libraries.xml 只补差集）。")
    a(" */")
    a("class PastureFrameScriptRegistry {")
    a("")
    a("\tpublic static function rows():Array<FrameScriptEntry> {")
    if len(chunks) == 1:
        a("\t\treturn chunk1();")
    else:
        a("\t\treturn chunk1()")
        for ci in range(1, len(chunks)):
            end = ";" if ci == len(chunks) - 1 else ""
            a("\t\t\t.concat(chunk%d())%s" % (ci + 1, end))
    a("\t}")
    fam = None
    row_index = 0
    for ci, chunk_rows in enumerate(chunks):
        a("")
        a("\t// ---- 分块 %d/%d（登记行 %d-%d） ----"
          % (ci + 1, len(chunks), row_index + 1, row_index + len(chunk_rows)))
        a("\tprivate static function chunk%d():Array<FrameScriptEntry> {" % (ci + 1))
        a("\t\treturn [")
        for r in chunk_rows:
            row_index += 1
            f = family_of(r["cite"])
            if f != fam:
                fam = f
                a("")
                a("\t\t\t// ==== %s：%s（%d 行） ===="
                  % (f, FAMILY_HEADERS.get(f, "【族头缺失，生成器补 FAMILY_HEADERS】"), fam_counts[f]))
            a("\t\t\t{")
            a("\t\t\t\t// %s" % r["cite"])
            a('\t\t\t\tlibraryId: "%s", symbolKey: "%s", frame: %d,'
              % (r["libraryId"], r["symbol"], r["frame"]))
            a("\t\t\t\tactions: [%s]" % ", ".join(r["actions"]))
            a("\t\t\t},")
        a("\t\t];")
        a("\t}")
    a("}")
    path = os.path.join(ROOT, "src", "shim", "PastureFrameScriptRegistry.hx")
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")
    return len(rows)


def manifest_group(rel_stem_pairs):
    """入库族 → (组注释, [(asset,id)…]) 的输出分组（族序与 ingest_list 一致）。"""
    groups = []
    for d in INGEST_DIRS:
        head = {
            "mc/farm/product": "# mc/farm/product 农产品瓦（293 件）：ProductContainer.hx "
                               "requestClass(\"Product\"+id)",
            "mc/farm/aswf": "# mc/farm/aswf 动物库（594 件 = 297 动物 × _0/_1 两档，a6291_1 已在"
                            "清单不重复）：Animal.hx:413 getMaterial(\"Animal_\"+type+\"_\"+d)",
            "mc/farm/hunter": "# mc/farm/hunter 猎人瓦（13 件）：Pasturelands.hx:705 "
                              "requestClass(\"Hunter_\"+id)",
        }[d]
        groups.append((head, [p for p in rel_stem_pairs
                              if p[0].startswith("source/core/module/%s/" % d)]))
    singles = [p for p in rel_stem_pairs
               if any(p[0] == "source/core/module/%s" % s for s in INGEST_SINGLES)]
    groups.append(("# 六个单件：intel_134（GrassCutter Grass_<bg>）/ upgrade_v_1（AniScene）"
                   "/ task_v_1（MainCommand.hx:2344）/ title_v_7（mc_main.php:25 启动物料）"
                   "/ updataDen_v_7 + firstIn_v_2（mc_main.php:112）", singles))
    wild = [p for p in rel_stem_pairs if p[0].startswith("source/core/module/mc/farm/wild/")]
    groups.append(("# mc/farm/wild 野战素材（20 件，四模块 WildShell/WildScene/ToolScene/"
                   "WildShellNc 随 #248 各自批次不入）：mc_main.php:32-35 四 module 行 + "
                   "wild_v_37.xml 场景物料，消费方是 #248 收编翻译的牧场壳/场景模块", wild))
    return groups


def update_manifest(ingest):
    path = os.path.join(ROOT, "assets", "legacy-assets.txt")
    with open(path, encoding="utf-8") as fh:
        content = fh.read()
    lines = content.splitlines()
    present = set(l.strip() for l in lines if l.strip() and not l.startswith("#"))
    missing = [p for p in ingest if p[0] not in present]
    if not missing:
        return 0
    block = ["", "# ==== issue #249 牧场素材族入库（五族 926 件；逐件消费链与不入库件"
             "（enemy/mouse、hunter_v_1、tmptitle×2、flopGift×2、nokia_v_0、updataDen_v_4、"
             "firstIn_v_0、Hallow/hallowAnimal、submodule 16）的对账出处，"
             "test/PastureMaterialLibrariesTest.hx 类头；生成器"
             " tools/gen_pasture_frame_registry.py，重跑只补差集）===="]
    for head, pairs in manifest_group(missing):
        if not pairs:
            continue
        block.append(head)
        block.extend(p[0] for p in pairs)
    with open(path, "a", encoding="utf-8") as fh:
        fh.write("\n".join(block) + "\n")
    return len(missing)


def update_libraries(ingest):
    path = os.path.join(ROOT, "libraries.xml")
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    declared = set(re.findall(r'<library\b[^>]*\bid="([^"]+)"', text))
    missing = [p for p in ingest if p[1] not in declared]
    if not missing:
        return 0
    block = ["    <!-- ==== issue #249 牧场素材族入库（五族 926 件，对账出处逐件见",
             "         test/PastureMaterialLibrariesTest.hx 类头；与",
             "         assets/legacy-assets.txt 同 commit 增删，生成器",
             "         tools/gen_pasture_frame_registry.py）==== -->"]
    for head, pairs in manifest_group(missing):
        if not pairs:
            continue
        block.append("    <!-- " + head.lstrip("# ") + " -->")
        block.extend('    <library path="assets/legacy/%s" id="%s" />' % p for p in pairs)
    if text.count("</project>") != 1:
        fail("libraries.xml 的 </project> 锚不唯一")
    text = text.replace("</project>", "\n".join(block) + "\n\n</project>")
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)
    return len(missing)


def main():
    rows = fixture_rows()
    ingest = ingest_list()
    if len(ingest) != 926:
        fail("入库枚举 %d ≠ 926（293+594+13+6+20；部署包或排除口径变了，先对账）" % len(ingest))
    stems = [p[1] for p in ingest]
    dup = sorted({s for s in stems if stems.count(s) > 1})
    if dup:
        fail("入库 stem 撞名（libraries.xml id 必须全局唯一）：%s" % dup)

    n_reg = write_registry(rows)
    n_manifest = update_manifest(ingest)
    n_libraries = update_libraries(ingest)

    fam_counts = {}
    for r in rows:
        fam_counts[family_of(r["cite"])] = fam_counts.get(family_of(r["cite"]), 0) + 1
    print("registry：%d 行（%s）" % (
        n_reg,
        " / ".join("%s %d" % (f, fam_counts[f]) for f in sorted(fam_counts))))
    print("assets/legacy-assets.txt：追加 %d 行" % n_manifest)
    print("libraries.xml：追加 %d 条声明" % n_libraries)


if __name__ == "__main__":
    main()
