# -*- coding: utf-8 -*-
"""看门狗矢量符号 shim 双族生成器（issue #301，一次性工具）。

为什么存在：狗素材族是**双符号族**——场景矢量档 FDog<num>（NPC 位看门狗，
DogRender.hx:62 RSLManager.getMaterial("FDog" + this._id)）与小店立绘档
Dog<num>（MaterialProxy.hx:157 ITEM_TYPE_DOG 支 requestClass 的反射名，
URL 键是 "FDog"+id）。两条链都经 ApplicationDomain→Type.resolveClass 反射，
只看编译期类表：仓内无任何 FDog/Dog 开头 shim 类时 resolveClass 恒 null——
狗静默消失，不崩、不留痕（issue #301 故障形态）。本脚本照
gen_seed_shims.py 先例按配置链机械生成全族并接好四件套，让反射名命中。

家族域的权威是**配置文件**而非目录（nc_data.php:7525-7559 dog_info 29 条：
FDog1-7/10/12-18（缺 8/9/11/19/21）/20/22/23/90-100；推导逻辑与对账门
test/FDogMaterialLibrariesTest.hx 的 Haxe 版逐字同构，生成器改推导必须
两边同步）：
  - 每条 asset_id.b / asset_id.s 经同文件 <asset id src> 表解出 swf 路径
    （$url/ 前缀 → 部署包 source/core/ 下）；
  - 库 id = swf 文件名去 .swf 逐字（含误拼尾巴：FDog10_v_1_v_1 等；
    FDog20 的 b 档文件名是 Dog20_v_1.swf、FDog18 的 s 档是 Dog18b_v_1.swf——
    文件名不且不必等于反射键，导出符号名才按 dump_swf.php 实测）；
  - 反射键恒等于导出符号名：b 档导出 FDog<num>、s 档导出 Dog<num>
    （58 件全量实测，零例外）。b 档另导出 Dog => char#0 文档类（无人消费，
    写进 shim 头注释不处理）；装饰狗 id 跨位（DogRender.hx:34-36
    >Consts.DECOR_DOG_BASE_ID 80000 减基值）落回同一序号域，无额外 id。
帧脚本：DogFrameAudit（FrameScriptAudit 克隆）58 件全量清查 addFrameScript
登记 0 条（2026-12-22）——无补偿义务，生成器护栏仍保留（出现 sprite 帧
脚本或导出异常即报错停手）。
swf_code_audit.py 对账零命中：58 件 DoABC 全是 Flash IDE 自动 stub（常量池
无交互 API 引用、无 DefineEditText），按纯素材入库。

生成物（幂等，可重跑；已有条目跳过不重写）：
  1. src/FDog<num>.hx / src/Dog<num>.hx——@:keep 类 + ctor 里
     SymbolClass.bind(this, "<库 id>", "<实测符号名>")，模板 src/Crop_2_Seed.hx。
  2. assets/legacy-assets.txt 追加缺行（FDog100_v_1.swf 的 V1 探路存量行
     不动也不重复）。
  3. libraries.xml 追加缺 <library> 声明（不 preload：原版按需网络加载）
     + 归一化：FDog100_v_1 存量行去 preload="true"（对账门同款要求）。
  4. src/shim/DceAnchorDogs.hx 族锚分块整体重写（58 条不进
     SymbolClass.dceAnchor 单数组——#215 巨型 TU 先例的防洪；块由
     SymbolClass.bindAny 的合并循环消费，引用行由生成器同步维护）。

2/3 必须同 commit 生效（libraries.xml 指向的文件不存在时构建红）；四件套
逐号对账的门是 test/FDogMaterialLibrariesTest.hx（先于本脚本写好，红→绿
即 issue #301 的完成形态）。

用法：python3 tools/gen_dog_shims.py    （仓库根，幂等重跑只补差集）
"""

import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NC_DATA = os.path.join(
    ROOT, "legacy", "deploy", "QFarmFlash", "source", "core", "source", "xml", "mod", "nc_data.php")
DEPLOY_ROOT = os.path.join(ROOT, "legacy", "deploy", "QFarmFlash")
ASSET_PREFIX = "source/core/"
DUMP = ["php", os.path.join(ROOT, "tools", "dump_swf.php")]

ASSET_RE = re.compile(r'<asset id="(\d+)" src="([^"]+)"/>')
DOG_INFO_RE = re.compile(r"<dog_info[^>]*>\s*<!\[CDATA\[([\s\S]*?)\]\]>")
EXPORT_RE = re.compile(r"^    (\S+) => char#(\d+)$", re.M)
SPRITE_SCRIPT_RE = re.compile(r"^  sprite#\d+\(parent \S+\) 脚本帧: .*$", re.M)
FAMILY_SIZE = 29


def fail(msg):
    sys.stderr.write("gen_dog_shims: %s\n" % msg)
    sys.exit(1)


def enumerate_family():
    """逐号 {num, b/s 各自的 lib/sym/asset}；权威清单 = nc_data.php 的
    dog_info CDATA × asset 表（与 test/FDogMaterialLibrariesTest.hx 的
    enumerateDogFamily 逐字同构——改推导必须两边同步）。"""
    import json
    text = open(NC_DATA, encoding="utf-8", errors="replace").read()
    assets = dict(ASSET_RE.findall(text))
    m = DOG_INFO_RE.search(text)
    if not m:
        fail("dog_info CDATA 段不存在")
    info = json.loads(m.group(1)).get("dog_info")
    if info is None:
        fail("dog_info 键缺失")
    if len(info) != FAMILY_SIZE:
        fail("dog_info 条数 %d != %d（家族定义变更——先人工核对再改生成器与对账门）"
             % (len(info), FAMILY_SIZE))
    rows = []
    for entry in info:
        num = entry["id"][len("FDog"):]
        row = {"num": num, "fdog": "FDog" + num, "dog": "Dog" + num}
        for key in ("b", "s"):
            aid = str(entry["asset_id"][key])
            src = assets.get(aid)
            if src is None:
                fail("dog %s 的 asset_id.%s=%s 在 asset 表查无条目" % (entry["id"], key, aid))
            if src.startswith("$url/"):
                src = src[len("$url/"):]
            deploy_rel = ASSET_PREFIX + src
            filename = deploy_rel[deploy_rel.rindex("/") + 1:]
            lib = filename[:-len(".swf")]
            row[key + "Lib"] = lib
            row[key + "Asset"] = deploy_rel
        rows.append(row)
    rows.sort(key=lambda r: int(r["num"]))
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


def pairs_of(family):
    """摊平成逐档列表 [(num, sym, lib, asset, kind)]，kind in {b, s}：
    b 档反射键 FDog<num>、s 档反射键 Dog<num>。"""
    out = []
    for row in family:
        out.append((row["num"], row["fdog"], row["bLib"], row["bAsset"], "b"))
        out.append((row["num"], row["dog"], row["sLib"], row["sAsset"], "s"))
    return out


def shim_source(num, sym, lib, asset, kind, char, extras, sprite_scripts):
    """模板 src/Crop_2_Seed.hx；符号名/异常按 dump 实测写进头注释。"""
    which = ("场景矢量档：NPC 位看门狗 DogRender.hx:62 的 "
             "RSLManager.getMaterial(\"FDog\" + this._id) 反射构造"
             if kind == "b" else
             "小店立绘档：MaterialProxy.hx:157 ITEM_TYPE_DOG 支 "
             "requestClass(\"Dog\" + id, setDog) 反射构造（URL 键 "
             "\"FDog\"+id 经 GetCropID.idToDogUrl 查 asset_id.s）")
    lines = ["package;", "",
             "import openfl.display.MovieClip;",
             "import shim.SymbolClass;", "",
             "// 狗 %s 号素材（%s" % (num, asset)]
    lines.append("// 的 SymbolClass 导出符号 %s=>char#%s，dump_swf.php 实测；纯资产 +"
                 % (sym, char))
    lines.append("// IDE stub 级 ABC，Crop_2_Seed 同族先例）。%s。" % which)
    lines.append("// 库 id 是 swf 文件名去 .swf 逐字（%s）——与反射键未必同形" % lib)
    lines.append("//（FDog18/FDog20 族文件名错位先例），符号名才按导出表绑定。")
    lines.append("// shim 缺席时 Type.resolveClass 恒 null——看门狗/店铺预览静默")
    lines.append("// 消失、不崩不留痕（issue #301 故障形态）。原版按需网络加载后")
    lines.append("// 反射构造；移植版类编译期即注册（requestClass 走 getClass 短路），")
    lines.append("// 素材库由 SymbolClass.bind 按需拉起。")
    if extras:
        lines.append("// 该 swf 另有额外导出（%s）——无人消费：两条反射链只查本名"
                     % "、".join("%s=>char#%s" % e for e in extras))
        lines.append("// 符号（issue #301 首跑实测）。")
    if sprite_scripts:
        lines.append("// ⚠ sprite 帧脚本：%s——须按 frame-scripts.md 登记补偿（本族"
                     % sprite_scripts)
        lines.append("// 首跑实测零例（DogFrameAudit 58 件 addFrameScript 登记 0 条），")
        lines.append("// 此行为生成器护栏，出现即人工复核）。")
    lines.append("// 机械生成：tools/gen_dog_shims.py（issue #301）。")
    lines += ["@:keep",
              "class %s extends MovieClip {" % sym, "\tpublic function new() {",
              "\t\tsuper();",
              '\t\tSymbolClass.bind(this, "%s", "%s");' % (lib, sym),
              "\t}", "}"]
    return "\n".join(lines) + "\n"


def write_shims(pairs, reports):
    written, kept, bad = [], [], []
    for num, sym, lib, asset, kind in pairs:
        path = os.path.join(DEPLOY_ROOT, asset)
        if not os.path.exists(path):
            bad.append((sym, "部署包无文件：%s" % asset))
            continue
        rep = reports.get(os.path.abspath(path))
        if rep is None:
            bad.append((sym, "dump 无报告"))
            continue
        exports = rep["exports"]
        own = [e for e in exports if e[0] == sym]
        if len(own) != 1:
            bad.append((sym, "SymbolClass 缺反射键导出 %s（实有：%s）"
                        % (sym, "、".join("%s=>char#%s" % e for e in exports) or "无")))
            continue
        if rep["sprite_scripts"]:
            bad.append((sym, "出现 sprite 帧脚本（护栏）：%s" % rep["sprite_scripts"]))
            continue
        # b 档另导出 Dog => char#0 文档类（Flash IDE 文档类命名，无人消费）；
        # 除反射键与此外的全归 extras
        extras = [e for e in exports if e[0] != sym and not (e[0] == "Dog" and e[1] == "0")]
        symbol, char = own[0]

        shim_path = os.path.join(ROOT, "src", sym + ".hx")
        if os.path.exists(shim_path):
            content = open(shim_path, encoding="utf-8").read()
            if ('SymbolClass.bind(this, "%s", "%s")' % (lib, symbol)) not in content:
                bad.append((sym, "既有 shim 的 bind 与实测导出不符：%s" % content))
            else:
                kept.append(sym)
            continue
        with open(shim_path, "w", encoding="utf-8") as fh:
            fh.write(shim_source(num, sym, lib, asset, kind, char, extras, []))
        written.append(sym)
    return written, kept, bad


def update_manifest(pairs):
    """assets/legacy-assets.txt 末尾追加缺行（分组注释 + 逐档排序；
    FDog100_v_1.swf 的 V1 探路存量行已在，不重行）。"""
    path = os.path.join(ROOT, "assets", "legacy-assets.txt")
    lines = open(path, encoding="utf-8").read().splitlines()
    present = set(l.strip() for l in lines if l.strip() and not l.startswith("#"))
    missing = []
    seen = set()
    for num, sym, lib, asset, kind in pairs:
        if asset in present or asset in seen:
            continue
        seen.add(asset)
        missing.append(asset)
    if not missing:
        return 0
    block = ["", "# 看门狗矢量符号双族（issue #301）：nc_data.php:7525-7559 dog_info 29 条",
             "# 的 asset_id.b（场景矢量档，反射键 FDog<num>）/asset_id.s（小店立绘档，",
             "# 反射键 Dog<num>）经 asset 表解出的 58 件 swf——DogRender.hx:62 与",
             "# MaterialProxy.hx:156-159 两条运行时拼名反射链缺 shim 即狗静默消失。",
             "# 同名 shim src/FDog<num>.hx 与 src/Dog<num>.hx + src/shim/DceAnchorDogs.hx",
             "# 族锚分块 + libraries.xml 声明四件套由 tools/gen_dog_shims.py 机械生成",
             "#（FDog100_v_1.swf 的 V1 探路存量行在上文，不重复）："]
    block += missing
    with open(path, "a", encoding="utf-8") as fh:
        fh.write("\n".join(block) + "\n")
    return len(missing)


def update_libraries(pairs):
    """libraries.xml </project> 前插入缺声明（不 preload）+ FDog100_v_1 存量
    行去 preload=\"true\" 归一（原版按需网络加载；对账门同款要求）。"""
    path = os.path.join(ROOT, "libraries.xml")
    text = open(path, encoding="utf-8").read()
    libs = []
    seen = set()
    for num, sym, lib, asset, kind in pairs:
        if lib in seen:
            continue
        seen.add(lib)
        libs.append((lib, asset))

    # 归一化：本族任何存量行带 preload="true" 的去掉（FDog100_v_1 的 V1 探路
    # 残留——原版按需网络加载，preload 白拉会改启动行为）
    normalized = 0
    for lib, asset in libs:
        pat = re.compile(
            r'(<library path="assets/legacy/%s" id="%s") preload="true" />' % (re.escape(asset), re.escape(lib)))
        text, n = pat.subn(r"\1 />", text)
        normalized += n

    declared = set(re.findall(r'<library\b[^>]*\bid="([^"]+)"', text))
    missing = [(lib, asset) for lib, asset in libs if lib not in declared]
    if missing:
        block = ["    <!-- 看门狗矢量符号双族（issue #301）：dog_info 29 条的 b/s 双档 58 件 swf",
                 "         （nc_data.php:7525-7559 × asset 表；FDog100_v_1 上行已在，去 preload",
                 "         归一——原版按需网络加载）。库 id 是 swf 文件名去 .swf 逐字（含误拼尾巴",
                 "         与 18/20 号文件名错位：导出名 FDog<num>/Dog<num> 才是反射键）。",
                 "         DogRender.hx:62/MaterialProxy.hx:157 反射构造（Type.resolveClass 只看",
                 "         编译期类表），shim src/FDog<num>.hx 与 src/Dog<num>.hx 在",
                 "         src/shim/DceAnchorDogs.hx 族锚分块锚住；缺哪个即狗静默消失（issue #301）。",
                 "         素材库由 SymbolClass.bind 按需拉起。与 assets/legacy-assets.txt 同 commit 增删 -->"]
        block += ['    <library path="assets/legacy/%s" id="%s" />' % (asset, lib)
                  for lib, asset in missing]
        if text.count("</project>") != 1:
            fail("libraries.xml 的 </project> 锚不唯一")
        text = text.replace("</project>", "\n".join(block) + "\n\n</project>")
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)
    return len(missing), normalized


def update_dce_anchor(pairs):
    """src/shim/DceAnchorDogs.hx 族锚分块整体重写（幂等——内容不变时字节
    相同）；SymbolClass.hx 合并循环补 DceAnchorDogs.entries() 引用。"""
    syms = []
    for num, sym, lib, asset, kind in pairs:
        if sym not in syms:
            syms.append(sym)

    lines = ["package shim;", "",
             "// 看门狗矢量符号双族 dce 锚块（issue #301，tools/gen_dog_shims.py 整体",
             "// 重写——勿手改）：FDog<num> 场景矢量档 + Dog<num> 小店立绘档共 %d 个" % len(syms),
             "// 素材 shim（nc_data.php:7525-7559 dog_info 29 条 × asset_id.b/s 双档）。",
             "// 锚机制与 SymbolClass.dceAnchor / DceAnchorCropStage 同形：本块 entries()",
             "// 的返回值被 SymbolClass.bindAny 的合并循环消费（启动链必达），锚数组",
             "// 字面量在「被调用的方法体」里才进 -dce full 产物；族内 shim 各自 @:keep",
             "// 保命。eval 是「无资源」环境，整类按同款条件编译排除（dog 族行为测试",
             "// 走编译期假面 FDog9999，见 test/module/mainScene/npc/widgets/DogRenderTest.hx",
             "// 头注）。不并进 SymbolClass.dceAnchor 单数组——#215 巨型 TU 先例的防洪",
             "//（种子族先例：族锚独立分块）。",
             "#if !eval",
             "class DceAnchorDogs {", "",
             "\tprivate static var anchor:Array<Class<Dynamic>>;", "",
             "\tpublic static function entries():Array<Class<Dynamic>> {",
             "\t\tif (anchor == null) {",
             "\t\t\tanchor = ["]
    per_line = 6
    for i in range(0, len(syms), per_line):
        chunk = syms[i:i + per_line]
        lines.append("\t\t\t\t" + ", ".join(chunk) + ",")
    lines += ["\t\t\t];",
              "\t\t}",
              "\t\treturn anchor;",
              "\t}",
              "}",
              "#end"]
    content = "\n".join(lines) + "\n"
    anchor_path = os.path.join(ROOT, "src", "shim", "DceAnchorDogs.hx")
    prev = None
    if os.path.exists(anchor_path):
        prev = open(anchor_path, encoding="utf-8").read()
    written = 0
    if prev != content:
        with open(anchor_path, "w", encoding="utf-8") as fh:
            fh.write(content)
        written = 1

    # SymbolClass.hx 合并循环补引用（CardsGame/QuickShoot 同款形状）
    sc_path = os.path.join(ROOT, "src", "shim", "SymbolClass.hx")
    sc = open(sc_path, encoding="utf-8").read()
    linked = 0
    if not re.search(r"(?<![A-Za-z0-9_])DceAnchorDogs\.entries\(\)", sc):
        needle = "\t\t\t\t// #246 快速拍照/健康模式族（手写 5 条：两控制器休眠交付\n\t\t\t\t// 零引用 + 入口壳 + 2 个素材符号 shim，见该块头注）\n\t\t\t\tDceAnchorQuickShoot.entries()"
        if sc.count(needle) != 1:
            fail("SymbolClass.hx 的 QuickShoot 合并锚不唯一/不存在（块结构变了？）")
        sc = sc.replace(needle, needle + ",\n"
                        + "\t\t\t\t// #301 看门狗矢量符号双族（机械生成 58 条：FDog<num> 场景矢量\n"
                        + "\t\t\t\t// 档 + Dog<num> 小店立绘档——狗静默消失的反射名实体，见该块头注）\n"
                        + "\t\t\t\tDceAnchorDogs.entries()", 1)
        linked = 1
        with open(sc_path, "w", encoding="utf-8") as fh:
            fh.write(sc)
    return written, linked


def main():
    family = enumerate_family()
    pairs = pairs_of(family)
    reports = dump_all(sorted(set(os.path.join(DEPLOY_ROOT, asset)
                                  for num, sym, lib, asset, kind in pairs)))
    written, kept, bad = write_shims(pairs, reports)
    manifest_added = update_manifest(pairs)
    libraries_added, preload_normalized = update_libraries(pairs)
    anchor_written, anchor_linked = update_dce_anchor(pairs)

    print("gen_dog_shims: 家族 %d 号 × b/s 双档 = %d 档（%d 个 shim 名）"
          % (len(family), len(pairs), len(set(sym for _, sym, _, _, _ in pairs))))
    print("  新建 shim：%d 个" % len(written))
    print("  既有保留：%d 个（%s）"
          % (len(kept), ("、".join(kept[:8]) + (" ……" if len(kept) > 8 else "")) or "无"))
    print("  legacy-assets.txt 追加：%d 行" % manifest_added)
    print("  libraries.xml 追加：%d 条；preload 归一：%d 处" % (libraries_added, preload_normalized))
    print("  DceAnchorDogs.hx：%s；SymbolClass 合并循环引用：%s"
          % ("重写" if anchor_written else "无变化", "补入" if anchor_linked else "已在"))
    if bad:
        print("!! 对账不符 %d 个：" % len(bad))
        for sym, why in bad:
            print("    %s: %s" % (sym, why))
        sys.exit(1)
    print("ok")


if __name__ == "__main__":
    main()
