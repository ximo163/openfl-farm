# -*- coding: utf-8 -*-
"""种子符号 shim 全族生成器（issue #139，一次性工具）。

为什么存在：种子物料链的类名通道——MaterialProxy 对 ITEM_TYPE_SEED 走
RSLManager.requestClass(getSeedName(cId)="Crop_<cId>_Seed", setCrop, …)
（MaterialProxy.hx:120 = MaterialProxy.as:126-130），而 openfl 的
ApplicationDomain.hasDefinition 即 Type.resolveClass，只认编译期类表。
此前全仓库只有 Crop_2_Seed（#9/#111）与 Crop_7_Seed（#124）两个先例条目，
其余 760 个 id 的类名恒 miss → RSLLoader._urls 去重吞掉二次加载、setCrop
永不回调：背包种子瓦「加载中」卡死、点击被 PackItem.onChildClick 守卫
吞掉（issue #139 归因，已验证）。本脚本按部署包权威清单机械生成全族并接
好三处登记，让 requestClass 的 getClass 短路成立。

权威清单 = legacy/deploy/QFarmFlash/source/core/module/ui/allcrops/ 的
Crop_<id>_Seed.swf 全族（762 个，2026-12-03 本脚本首跑实测：id 全部 <2000、
最大 1208，与 nc/mod/repertory_getuserseed.php:11 背包种子 $key<2000 过滤
一致）。symbol 名以 tools/dump_swf.php 对每个 swf 的 SymbolClass 实测导出
为准，不按命名约定脑补（fish_10 教训）：全族实测都有与类名同名的导出
（零例外）；个别 swf 另有**额外**导出（Crop_584/857/858/859/861 带
Crop_193/250_Seed 残影、Crop_1006/1007/1010 带中文名素材符号、
Crop_1011/1013/1014 无 qzone.ui.Crop IDE stub）——额外符号无人消费（按
库名+符号名取用，MaterialProxy 只查 Crop_<cId>_Seed），如实写进对应
shim 的文件头注释，不做处理。

生成物（幂等，可重跑；已有条目跳过不重写）：
  1. src/Crop_<id>_Seed.hx——@:keep 类 + ctor 里
     SymbolClass.bind(this, "Crop_<id>_Seed", "<实测符号名>")，模板
     src/Crop_2_1.hx。已有手写 shim（Crop_2_Seed/Crop_7_Seed）保留不覆盖
     （issue #139 重叠提示：去重保留其一）。
  2. assets/legacy-assets.txt 追加缺行。
  3. libraries.xml 追加缺 <library> 声明（不 preload：原版按需网络加载，
     762 库全量预载会改启动行为）。
  4. src/shim/SymbolClass.hx 的 dceAnchor 表追加缺类引用（-dce full 下零
     引用的 @:keep shim 不进产物，表现与没翻译一样）。

2/3 必须同 commit 生效（libraries.xml 指向的文件不存在时构建红）；四处
逐 id 对账的门是 test/SeedMaterialLibrariesTest.hx（先于本脚本写好，红→绿
即 issue #139 的完成形态）。

用法：python3 tools/gen_seed_shims.py    （仓库根，幂等重跑只补差集）
"""

import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ALLCROPS_DIR = os.path.join(
    ROOT, "legacy", "deploy", "QFarmFlash", "source", "core", "module", "ui", "allcrops")
ASSET_REL_DIR = "source/core/module/ui/allcrops"  # 相对 legacy/deploy/QFarmFlash/
DUMP = ["php", os.path.join(ROOT, "tools", "dump_swf.php")]

NAME_RE = re.compile(r"^Crop_(\d+)_Seed\.swf$")
EXPORT_RE = re.compile(r"^    (\S+) => char#(\d+)$", re.M)
SPRITE_SCRIPT_RE = re.compile(r"^  sprite#\d+\(parent \S+\) 脚本帧: .*$", re.M)


def fail(msg):
    sys.stderr.write("gen_seed_shims: %s\n" % msg)
    sys.exit(1)


def enumerate_family():
    """(id, className) 升序；权威清单 = 部署包 allcrops 目录（issue #139）。"""
    rows = []
    for name in os.listdir(ALLCROPS_DIR):
        m = NAME_RE.match(name)
        if m:
            rows.append((int(m.group(1)), "Crop_%s_Seed" % m.group(1)))
    rows.sort()
    return rows


def dump_all(paths):
    """一次起 php 走全部文件，返回 path → {exports: [(name, charId)], sprite_scripts: []}。"""
    proc = subprocess.run(DUMP + paths, cwd=ROOT, capture_output=True)
    if proc.returncode != 0:
        fail("dump_swf.php 失败：%s" % proc.stderr.decode("utf-8", "replace"))
    reports = {}
    cur = None
    for line in proc.stdout.decode("utf-8").splitlines():
        if line.startswith("== "):
            cur = line[3:]
            reports[cur] = {"exports": [], "sprite_scripts": []}
        elif cur is not None:
            if EXPORT_RE.match(line):
                name, char = line.strip().split(" => char#")
                reports[cur]["exports"].append((name, char))
            elif SPRITE_SCRIPT_RE.match(line):
                reports[cur]["sprite_scripts"].append(line.strip())
    return reports


def shim_source(cid, cls, symbol, char, extras, no_stub, sprite_scripts):
    """模板 src/Crop_2_1.hx；符号名/异常按 dump 实测写进头注释。"""
    rel = os.path.relpath(os.path.join(ALLCROPS_DIR, cls + ".swf"), ROOT)
    lines = ["package;", "",
             "import openfl.display.MovieClip;",
             "import shim.SymbolClass;", "",
             "// 作物 %d 号种子小图素材（%s" % (cid, rel)]
    lines.append("// 的 SymbolClass 导出符号 %s=>char#%s，dump_swf.php 实测；纯资产 +"
                  % (symbol, char))
    lines.append("// IDE stub 级 ABC，Crop_2_Seed 同族先例）。消费点：背包种子瓦片/商店")
    lines.append("// 种子瓦/播种光标的 MaterialProxy.setContent →")
    lines.append('// requestClass(getSeedName(%d)="%s", setCrop)'
                 % (cid, cls))
    lines.append("// （MaterialProxy.hx:120）——shim 缺席时 requestClass 的 getClass 恒")
    lines.append("// null、RSLLoader._urls 去重吞掉二次加载，setCrop 永不回调：种子瓦")
    lines.append("// 「加载中」卡死、点击被 PackItem.onChildClick 守卫吞掉（issue #139）。")
    lines.append("// 原版按需网络加载后反射构造；移植版类编译期即注册（requestClass 走")
    lines.append("// getClass 短路），素材库由 SymbolClass.bind 按需拉起（库 id 同名）。")
    if symbol != cls:
        lines.append("// 符号名与类名不一致：按实际导出名 %s 绑定（dump_swf.php 实测）。" % symbol)
    if extras:
        lines.append("// 该 swf 另有额外导出（%s）——无人消费，MaterialProxy 只查本名"
                     % "、".join("%s=>char#%s" % e for e in extras))
        lines.append("// 符号，按需加载以库名+符号名取用，不冲突（issue #139 首跑实测）。")
    if no_stub:
        lines.append("// 本 swf 无 qzone.ui.Crop IDE stub 导出（dump_swf.php 实测，族内")
        lines.append("// 少数；stub 无人翻也不需要——同形状 Crop_1_0 先例）。")
    if sprite_scripts:
        lines.append("// ⚠ sprite 帧脚本：%s——须按 frame-scripts.md 登记补偿（本族首跑"
                     % sprite_scripts)
        lines.append("// 实测零例，此行为生成器护栏，出现即人工复核）。")
    lines.append("// 机械生成：tools/gen_seed_shims.py（issue #139）。")
    lines += ["@:keep",
              "class %s extends MovieClip {" % cls, "\tpublic function new() {",
              "\t\tsuper();",
              '\t\tSymbolClass.bind(this, "%s", "%s");' % (cls, symbol),
              "\t}", "}"]
    return "\n".join(lines) + "\n"


def write_shims(family, reports):
    written, kept, bad = [], [], []
    for cid, cls in family:
        path = os.path.join(ALLCROPS_DIR, cls + ".swf")
        rep = reports.get(os.path.abspath(path))
        if rep is None:
            bad.append((cls, "dump 无报告"))
            continue
        exports = rep["exports"]
        own = [e for e in exports if e[0] == cls]
        if len(own) != 1:
            bad.append((cls, "SymbolClass 缺同名导出：%s" % exports))
            continue
        extras = [e for e in exports if e[0] != cls and e[0] != "qzone.ui.Crop"]
        no_stub = not any(e[0] == "qzone.ui.Crop" for e in exports)
        symbol, char = own[0]

        shim_path = os.path.join(ROOT, "src", cls + ".hx")
        if os.path.exists(shim_path):
            # 重叠条目去重保留其一（issue #139 重叠提示）：手写 shim 不覆盖，
            # 只对账 bind 的符号名与实测一致
            content = open(shim_path, encoding="utf-8").read()
            if ('SymbolClass.bind(this, "%s", "%s")' % (cls, symbol)) not in content:
                bad.append((cls, "既有 shim 的 bind 与实测导出不符：%s" % content))
            else:
                kept.append(cls)
            continue
        with open(shim_path, "w", encoding="utf-8") as fh:
            fh.write(shim_source(cid, cls, symbol, char, extras, no_stub,
                                 rep["sprite_scripts"]))
        written.append(cls)
    return written, kept, bad


def update_manifest(family):
    """assets/legacy-assets.txt 末尾追加缺行（分组注释 + 升序）。"""
    path = os.path.join(ROOT, "assets", "legacy-assets.txt")
    lines = open(path, encoding="utf-8").read().splitlines()
    present = set(l.strip() for l in lines if l.strip() and not l.startswith("#"))
    missing = [(cid, cls) for cid, cls in family
               if "%s/%s.swf" % (ASSET_REL_DIR, cls) not in present]
    if not missing:
        return 0
    block = ["", "# 种子物料链全族（issue #139）：背包种子瓦/商店种子瓦/播种光标的",
             "# MaterialProxy ITEM_TYPE_SEED 路由 requestClass(getSeedName(cId)= ",
             "# \"Crop_<cId>_Seed\")——全族一次建齐（762 个，repertory_getuserseed.php:11",
             "# 背包种子 $key<2000 的完整域；此前只有 Crop_2_Seed/Crop_7_Seed 两个先例，",
             "# 其余 id 的种子瓦「加载中」卡死、点击被 PackItem 守卫吞掉，issue #139）。",
             "# 同名 shim src/Crop_<id>_Seed.hx + SymbolClass.dceAnchor 锚 + libraries.xml",
             "# 声明三件套由 tools/gen_seed_shims.py 机械生成（上面两个先例行不重复）："]
    block += ["%s/%s.swf" % (ASSET_REL_DIR, cls) for _, cls in missing]
    with open(path, "a", encoding="utf-8") as fh:
        fh.write("\n".join(block) + "\n")
    return len(missing)


def update_libraries(family):
    """libraries.xml </project> 前插入缺声明（不 preload）。"""
    path = os.path.join(ROOT, "libraries.xml")
    text = open(path, encoding="utf-8").read()
    declared = set(re.findall(r'<library\b[^>]*\bid="([^"]+)"', text))
    missing = [(cid, cls) for cid, cls in family if cls not in declared]
    if not missing:
        return 0
    block = ["    <!-- 种子物料链全族（issue #139）：allcrops 目录 Crop_<id>_Seed.swf 全族",
             "         762 个（repertory_getuserseed.php:11 背包种子 $key<2000 过滤的完整",
             "         域）。MaterialProxy 对 ITEM_TYPE_SEED 走",
             "         requestClass(getSeedName(cId)=\"Crop_<cId>_Seed\")——openfl 的",
             "         ApplicationDomain.hasDefinition 即 Type.resolveClass，只认编译期",
             "         类表：缺哪个 id 的同名 shim（src/Crop_<id>_Seed.hx，",
             "         SymbolClass.dceAnchor 锚住），那个 id 的背包种子瓦就停在「加载中」",
             "         且点击被 PackItem 守卫吞掉。素材库由 SymbolClass.bind 按需拉起",
             "         （库 id 同名）。不 preload：原版为运行期按需网络加载。",
             "         Crop_2_Seed（V3c 组）/Crop_7_Seed（新手礼包组）两行已在，不重复。",
             "         与 assets/legacy-assets.txt 同 commit 增删 -->"]
    block += ['    <library path="assets/legacy/%s/%s.swf" id="%s" />'
              % (ASSET_REL_DIR, cls, cls) for _, cls in missing]
    if text.count("</project>") != 1:
        fail("libraries.xml 的 </project> 锚不唯一")
    text = text.replace("</project>", "\n".join(block) + "\n\n</project>")
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)
    return len(missing)


def update_dce_anchor(family):
    """SymbolClass.hx 的 dceAnchor 数组尾插入缺类引用（既有名跳过——含注释提及）。"""
    path = os.path.join(ROOT, "src", "shim", "SymbolClass.hx")
    text = open(path, encoding="utf-8").read()
    missing = [cls for _, cls in family
               if not re.search(r"(?<![A-Za-z0-9_])" + re.escape(cls)
                                + r"(?![A-Za-z0-9_])", text)]
    if not missing:
        return 0
    anchor = "\n\t\t\t];"
    if text.count(anchor) != 1:
        fail("SymbolClass.hx 的 dceAnchor 收尾锚不唯一（\\n\\t\\t\\t]; 出现 %d 次）"
             % text.count(anchor))
    # 数组字面量跨行元素之间要逗号：既有末条目（如 Crop_7_Seed）没有尾逗号，
    # 往后追加前先补上；重跑时末行已带尾逗号则不动
    head = text[:text.index(anchor)]
    last_nl = head.rindex("\n")
    last_line = head[last_nl + 1:]
    if not last_line.rstrip().endswith(","):
        text = head[:last_nl + 1] + last_line.rstrip() + "," + text[len(head):]
    block = ["\t\t\t\t// #139 种子物料链全族：allcrops 目录 Crop_<id>_Seed.swf 762 个",
             "\t\t\t\t// （repertory_getuserseed.php:11 背包种子 $key<2000 的完整域）。",
             "\t\t\t\t// MaterialProxy ITEM_TYPE_SEED 经 requestClass(getSeedName(cId))",
             "\t\t\t\t// 反射构造（MaterialProxy.hx:120），编译期零引用，必须锚进来",
             "\t\t\t\t// ——缺哪个 id 的 shim，那个 id 的背包种子瓦就停在「加载中」且",
             "\t\t\t\t// 点击被 PackItem 守卫吞掉（issue #139）。Crop_2_Seed（上文",
             "\t\t\t\t// 作物分档组）/Crop_7_Seed（#124 礼包组）是先行条目，不重复；",
             "\t\t\t\t// 三件套对账门 test/SeedMaterialLibrariesTest.hx，生成器",
             "\t\t\t\t// tools/gen_seed_shims.py"]
    per_line = 6
    for i in range(0, len(missing), per_line):
        chunk = missing[i:i + per_line]
        block.append("\t\t\t\t" + ", ".join(chunk) + ",")
    block.append("\t\t\t];")
    text = text.replace(anchor, "\n" + "\n".join(block), 1)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)
    return len(missing)


def main():
    family = enumerate_family()
    if not family:
        fail("allcrops 目录里没有 Crop_<id>_Seed.swf（部署包缺失？）")
    reports = dump_all([os.path.join(ALLCROPS_DIR, cls + ".swf") for _, cls in family])
    written, kept, bad = write_shims(family, reports)
    manifest_added = update_manifest(family)
    libraries_added = update_libraries(family)
    anchored = update_dce_anchor(family)

    print("gen_seed_shims: 全族 %d 个" % len(family))
    print("  新建 shim：%d 个" % len(written))
    print("  既有保留：%d 个（%s）"
          % (len(kept), ("、".join(kept[:8]) + (" ……" if len(kept) > 8 else "")) or "无"))
    print("  legacy-assets.txt 追加：%d 行（共应 %d 行，既有 %d）"
          % (manifest_added, len(family), len(family) - manifest_added))
    print("  libraries.xml 追加：%d 条（共应 %d 条，既有 %d）"
          % (libraries_added, len(family), len(family) - libraries_added))
    print("  dceAnchor 追加：%d 个类引用" % anchored)
    if bad:
        print("!! 对账不符 %d 个：" % len(bad))
        for cls, why in bad:
            print("    %s: %s" % (cls, why))
        sys.exit(1)
    print("ok")


if __name__ == "__main__":
    main()
