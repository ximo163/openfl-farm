# -*- coding: utf-8 -*-
"""作物生长档符号 shim 全族生成器（issue #181，一次性工具）。

为什么存在：作物本体的类名通道——Crop.setState 自家分支走
RSLManager.requestClass(this._cropName + "_" + this._classStep, …)
（Crop.hx:108 = Crop.as:74-124，_cropName="Crop_"+cId 见 Settings.getCropName
Settings.hx:188-190），而 openfl 的 ApplicationDomain.hasDefinition 即
Type.resolveClass，只认编译期类表。此前全仓库只有 Crop_1_0/Crop_1_6（公共
枯苗/枯死档）与 Crop_2_1/2/3（#8 手写，uid=1 快照唯一作物 cId=2）5 个 shim，
其余作物的生长档类名恒 miss → RSLLoader._urls 去重吞掉二次加载、
onCropLoaded 永不回调：真机地里看不见作物本体、「可摘」标记（LandItemRender
独立部件）照常出现——2026-12-04 所有者 APK 实测的对照实验（种子 0 档可见、
≥1 档作物不可见）与差集逐档吻合：0 档在无 m0 作物上走公共分支 Crop_1_0
（已存在），≥1 档走自家分支 Crop_<cId>_<n>（全族缺位）。CI 场景只种过
cId=2，从未暴露。

与 #139 种子族的关键差异（本 issue 核心）：**三元组必须按数据推导，不能按
文件名脑补**。种子族「文件名即类名」的捷径在这里不成立——
  - 类名域：遍历 nc_data.php 的 crops 表（行形如 :6021），对每个 cId 按
    setState/getCropUrl 的分支逻辑枚举可达类名：
      · classStep ∈ {0,1,2,3,6}：3/4/5 折叠进 3（Crop.hx:89-93），4 档类名
        不可达；
      · 0 档自家 ⟺ m0 可解、6 档自家 ⟺ m4 可解（specialGrow 判据即
        getAssetUrl(m0/m4) 真假，GetCropID.hx:464-488）；「列了键但 assets
        表无该条目」按无该档处理（cId=454 的 m0="9712"，nc_data.php:6410）；
      · 1/2/3 档恒自家（else 支不带 specialGrow 条件）。
  - 库：getCropUrl 先折叠（2<step<6→3、6→4，GetCropID.hx:161-162）再取
    asset_id.m<n> 经 assets 表解 src；缺档回退 cropUrl+publicCropPrefix+n
    +".swf"（nc_addon.php:94-95，即公共库 Crop_1_<n>.swf）。6 档类名配 _4
    库（Crop_1_6 配 Crop_1_4 先例形态）；回退条目库与类名不同名。
  - **目录有文件 ≠ 可达**：allcrops 目录的 Crop_2_0.swf/Crop_2_4.swf 因
    cId=2 无 m0/m4 而不可达，不登记。
  - 符号名用 tools/dump_swf.php 逐库实测 SymbolClass 导出（fish_10 教训）。
    导出里找不到与类名同名的符号时**不编**：原版 Flash 同样拿不到这些类，
    跳过即等价原版行为；条目列入本脚本输出的「异常清单」，PR 说明附全文。
    （2026-12-05 首跑实测 34 条异常，逐条分组原因见 test/
    CropStageLibrariesTest.hx 的 ANOMALIES 注释——本脚本复跑应得同一集合，
    对账门逐条断言。）

生成物（幂等，可重跑；已有条目跳过不重写）：
  1. src/Crop_<cId>_<step>.hx——@:keep 类 + ctor 里
     SymbolClass.bind(this, "<库 id>", "<实测符号名>")，模板 src/Crop_2_1.hx。
     已有手写 shim（Crop_1_0/Crop_1_6/Crop_2_1/2/3）保留不覆盖，只对账。
  2. assets/legacy-assets.txt 追加缺行（按库去重——公共回退库被多条目共享）。
  3. libraries.xml 追加缺 <library> 声明（不 preload：原版按需网络加载，
     2790 库全量预载会改启动行为）。
  4. src/shim/SymbolClass.hx 的 dceAnchor 表追加缺类引用（-dce full 下零
     引用的 @:keep shim 不进产物，表现与没翻译一样）。

2/3 必须同 commit 生效（libraries.xml 指向的文件不存在时构建红）；四件套
逐条对账的门是 test/CropStageLibrariesTest.hx（先于本脚本写好，红→绿即
issue #181 的完成形态）。

用法：python3 tools/gen_crop_stage_shims.py    （仓库根，幂等重跑只补差集）
"""

import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NC_DATA = os.path.join(
    ROOT, "legacy", "deploy", "QFarmFlash", "source", "core", "source", "xml", "mod", "nc_data.php")
DEPLOY_CORE = os.path.join(ROOT, "legacy", "deploy", "QFarmFlash", "source", "core")
DUMP = ["php", os.path.join(ROOT, "tools", "dump_swf.php")]

# getCropUrl 缺档回退的两段常量（nc_addon.php:94-95）
CROP_URL = "module/ui/allcrops/"
PUBLIC_CROP_PREFIX = "Crop_1_"

EXPORT_RE = re.compile(r"^    (\S+) => char#(\d+)$", re.M)
SPRITE_SCRIPT_RE = re.compile(r"^  sprite#\d+\(parent \S+\) 脚本帧: .*$", re.M)


def fail(msg):
    sys.stderr.write("gen_crop_stage_shims: %s\n" % msg)
    sys.exit(1)


def parse_nc_data():
    """crops 行 + assets id→src 表（ConfigMerger.parseXMLData/parseJSONData 同源形状）。"""
    text = open(NC_DATA, encoding="utf-8", errors="replace").read()
    m = re.search(r'<crops type="json">[ \t\r\n]*<!\[CDATA\[(.*?)\]\]>', text, re.S)
    if not m:
        fail("nc_data.php 里找不到 <crops type=\"json\"> 的 CDATA 载荷")
    rows = json.loads(m.group(1))["crops"]
    assets = {}
    for mm in re.finditer(r'<asset id="([0-9]+)" src="([^"]+)"/>', text):
        assets[mm.group(1)] = mm.group(2)
    return rows, assets


def resolvable_src(assets, asset_id, key):
    """GetCropID.getAssetUrl 语义：键缺位/表里无条目/src 空 → 档缺（None）。"""
    if not isinstance(asset_id, dict):
        return None
    aid = asset_id.get(key)
    if aid is None:
        return None
    return assets.get(str(aid)) or None


def derive_entries(rows, assets):
    """(cId, step, className, library, webRel) 五元组全集，按 (cId, step) 排序。

    推导规则与出处见文件头：0 档 ⟺ m0 可解；1/2/3 档恒自家、缺档回退公共库；
    6 档 ⟺ m4 可解、URL 取 m4（getCropUrl 的 6→4 折叠已在档位映射里）。webRel
    是 web_root（deploy/QFarmFlash/source/core）相对路径；legacy-assets.txt 行
    形态 = "source/core/" + webRel。
    """
    entries = []
    for row in rows:
        cid = int(row["id"])
        aid = row.get("asset_id")

        def webrel(src):
            if not src.startswith("$url/"):
                fail("asset src 不带 $url/ 前缀（web_root 映射失效）：%s" % src)
            return src[len("$url/"):]

        m0 = resolvable_src(assets, aid, "m0")
        if m0:
            entries.append((cid, 0, webrel(m0)))
        for step in (1, 2, 3):
            u = resolvable_src(assets, aid, "m%d" % step)
            entries.append((cid, step,
                            webrel(u) if u else CROP_URL + PUBLIC_CROP_PREFIX + str(step) + ".swf"))
        m4 = resolvable_src(assets, aid, "m4")
        if m4:
            entries.append((cid, 6, webrel(m4)))
    out = []
    for cid, step, web in entries:
        if not web.endswith(".swf"):
            fail("生长档 asset 不是 .swf 路径：%s" % web)
        lib = web.rsplit("/", 1)[-1][:-len(".swf")]
        out.append({
            "cid": cid,
            "step": step,
            "className": "Crop_%d_%d" % (cid, step),
            "library": lib,
            "webRel": web,
        })
    out.sort(key=lambda e: (e["cid"], e["step"]))
    return out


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


def classify(entries):
    """按 dump 实测把条目分成正常/异常两族。

    异常判据（满足其一即跳过、不建 shim——原版 Flash 同样拿不到类）：
      1. 库文件在部署包里不存在（asset 条目悬空）；
      2. 库的 SymbolClass 导出里没有与类名同名的符号（零导出/换名导出/
         公共回退库导出的是公共类名 Crop_1_<n>）。
    返回 (normal, anomalies)；anomalies 元素 (className, 原因)。
    """
    libs = sorted(set(e["webRel"] for e in entries))
    paths = [os.path.join(DEPLOY_CORE, web) for web in libs]
    reports = dump_all(paths)
    normal, anomalies = [], []
    for e in entries:
        full = os.path.join(DEPLOY_CORE, e["webRel"])
        if not os.path.exists(full):
            anomalies.append((e, "asset 条目悬空：%s 在部署包里不存在" % e["webRel"]))
            continue
        rep = reports.get(full)
        if rep is None:
            fail("dump 无报告：%s（gen_crop_stage_shims 内部错误）" % full)
        own = [x for x in rep["exports"] if x[0] == e["className"]]
        if len(own) != 1:
            if not rep["exports"]:
                why = "库零导出（swf 在、SymbolClass 空）"
            else:
                why = "导出里没有与类名同名的符号（实际导出：%s）" % "、".join(
                    "%s=>char#%s" % x for x in rep["exports"])
            anomalies.append((e, why))
            continue
        e = dict(e)
        e["symbol"], e["char"] = own[0]
        e["exports"] = rep["exports"]
        e["sprite_scripts"] = rep["sprite_scripts"]
        normal.append(e)
    return normal, anomalies


def shim_source(e):
    """模板 src/Crop_2_1.hx；符号名/异常按 dump 实测写进头注释。"""
    rel = os.path.join("legacy", "deploy", "QFarmFlash", "source", "core", e["webRel"])
    cls, lib = e["className"], e["library"]
    lines = ["package;", "",
             "import openfl.display.MovieClip;",
             "import shim.SymbolClass;", "",
             "// 作物 %d 号第 %d 档生长素材（%s" % (e["cid"], e["step"], rel)]
    lines.append("// 的 SymbolClass 导出符号 %s=>char#%s，dump_swf.php 实测；纯资产 +"
                 % (e["symbol"], e["char"]))
    lines.append("// IDE stub 级 ABC，Crop_2_1 同族先例）。消费点：Crop.setState 自家分支")
    lines.append('// requestClass("%s", onCropLoaded, getCropUrl(%d, step))'
                 % (cls, e["cid"]))
    lines.append("// （Crop.hx:108 = Crop.as:74-124）——shim 缺席时 requestClass 的 getClass")
    lines.append("// 恒 null、RSLLoader._urls 去重吞掉二次加载，onCropLoaded 永不回调：")
    lines.append("// 地里看不见作物本体、「可摘」标记照常（issue #181 真机症状）。原版按需")
    lines.append("// 网络加载后反射构造；移植版类编译期即注册（requestClass 走 getClass 短路），")
    lines.append("// 素材库由 SymbolClass.bind 按需拉起。")
    if lib != cls:
        if e["step"] == 6:
            lines.append("// 库 id 与类名不同名：第 6 档类名配 getCropUrl 的 6→4 折叠库（GetCropID.")
            lines.append("// hx:161-162，Crop_1_6 配 Crop_1_4 先例）。")
        else:
            lines.append("// 库 id 与类名不同名：asset_id 缺 m%d 档、URL 回退公共库（GetCropID."
                         % e["step"])
            lines.append("// hx:163-168 + nc_addon.php:94-95）。")
    extras = [x for x in e["exports"] if x[0] != cls and x[0] != "qzone.ui.Crop"]
    no_stub = not any(x[0] == "qzone.ui.Crop" for x in e["exports"])
    if extras:
        lines.append("// 该 swf 另有额外导出（%s）——无人消费，Crop.setState 只查本名符号"
                     % "、".join("%s=>char#%s" % x for x in extras))
        lines.append("// （issue #181 首跑实测）。")
    if no_stub:
        lines.append("// 本 swf 无 qzone.ui.Crop IDE stub 导出（dump_swf.php 实测，族内少数）。")
    if e["sprite_scripts"]:
        lines.append("// ⚠ sprite 帧脚本：%s——须按 frame-scripts.md 登记补偿（生成器护栏，"
                     % e["sprite_scripts"])
        lines.append("// 出现即人工复核）。")
    lines.append("// 机械生成：tools/gen_crop_stage_shims.py（issue #181）。")
    lines += ["@:keep",
              "class %s extends MovieClip {" % cls, "\tpublic function new() {",
              "\t\tsuper();",
              '\t\tSymbolClass.bind(this, "%s", "%s");' % (lib, e["symbol"]),
              "\t}", "}"]
    return "\n".join(lines) + "\n"


def write_shims(normal):
    written, kept, bad = [], [], []
    for e in normal:
        cls = e["className"]
        shim_path = os.path.join(ROOT, "src", cls + ".hx")
        if os.path.exists(shim_path):
            # 手写 shim（Crop_1_0/Crop_1_6/Crop_2_1/2/3）保留不覆盖，只对账
            # bind 三元组与实测一致
            content = open(shim_path, encoding="utf-8").read()
            if ('SymbolClass.bind(this, "%s", "%s")' % (e["library"], e["symbol"])) not in content:
                bad.append((cls, "既有 shim 的 bind 与推导三元组/实测导出不符"))
            else:
                kept.append(cls)
            continue
        with open(shim_path, "w", encoding="utf-8") as fh:
            fh.write(shim_source(e))
        written.append(cls)
    return written, kept, bad


def needed_libs(normal):
    """非异常条目用到的 (library, webRel) 去重集，按 (数字 cId, step) 序。

    公共回退库被多条目共享（cId=120/2001-2008 的 27 条与 cId=1 的正常条目
    同库），登记按库去重。
    """
    seen = {}
    for e in normal:
        seen.setdefault(e["library"], e["webRel"])
    def key(item):
        lib, _ = item
        m = re.match(r"^Crop_(\d+)_(\d+)$", lib)
        return (int(m.group(1)), int(m.group(2))) if m else (10 ** 9, lib)
    return sorted(seen.items(), key=key)


def update_manifest(libs):
    """assets/legacy-assets.txt 末尾追加缺行（分组注释 + 升序）。"""
    path = os.path.join(ROOT, "assets", "legacy-assets.txt")
    lines = open(path, encoding="utf-8").read().splitlines()
    present = set(l.strip() for l in lines if l.strip() and not l.startswith("#"))
    missing = [(lib, web) for lib, web in libs if "source/core/" + web not in present]
    if not missing:
        return 0
    block = ["", "# 作物生长档全族（issue #181）：Crop.setState 自家分支经",
             "# requestClass(\"Crop_<cId>_<档>\") 按需加载作物本体素材——全族按数据推导",
             "# 一次建齐（nc_data.php crops 表 × asset_id.m0/m1/m2/m3/m4 经 assets 表解 src，",
             "# 折叠 3/4/5→3、6→4；0 档 ⟺ m0 可解、6 档 ⟺ m4 可解、1/2/3 档恒自家缺档回退",
             "# 公共库）。目录有文件 ≠ 可达：以 asset_id 为准。同名 shim src/Crop_<cId>_<档>.hx",
             "# + SymbolClass.dceAnchor 锚 + libraries.xml 声明三件套由",
             "# tools/gen_crop_stage_shims.py 机械生成（dump_swf.php 实测异常的条目跳过：",
             "# 原版 Flash 同样拿不到这些类；公共回退库多 cId 共享，按库去重）："]
    block += ["source/core/" + web for _, web in missing]
    with open(path, "a", encoding="utf-8") as fh:
        fh.write("\n".join(block) + "\n")
    return len(missing)


def update_libraries(libs):
    """libraries.xml </project> 前插入缺声明（不 preload）。"""
    path = os.path.join(ROOT, "libraries.xml")
    text = open(path, encoding="utf-8").read()
    declared = set(re.findall(r'<library\b[^>]*\bid="([^"]+)"', text))
    missing = [(lib, web) for lib, web in libs if lib not in declared]
    if not missing:
        return 0
    block = ["    <!-- 作物生长档全族（issue #181）：Crop.setState 自家分支",
             "         requestClass(this._cropName + \"_\" + this._classStep)（Crop.hx:108）",
             "         只认编译期类表——缺哪个 shim（src/Crop_<cId>_<档>.hx，SymbolClass.",
             "         dceAnchor 锚住），那个作物 ≥1 档的本体就不可见（真机「可摘标记在、",
             "         作物看不见」）。可达三元组按 nc_data.php crops 表 + assets 表推导",
             "         （目录有文件 ≠ 可达）：0 档 ⟺ m0 可解、6 档 ⟺ m4 可解且配 _4 库",
             "         （6→4 折叠）、1/2/3 档恒自家缺档回退公共库 Crop_1_<n>.swf。素材库",
             "         由 SymbolClass.bind 按需拉起。不 preload：原版为运行期按需网络",
             "         加载。dump 实测异常条目（悬空/零导出/换名/公共回退）不登记——原版",
             "         同样拿不到这些类。与 assets/legacy-assets.txt 同 commit 增删 -->"]
    block += ['    <library path="assets/legacy/source/core/%s" id="%s" />' % (web, lib)
              for lib, web in missing]
    if text.count("</project>") != 1:
        fail("libraries.xml 的 </project> 锚不唯一")
    text = text.replace("</project>", "\n".join(block) + "\n\n</project>")
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)
    return len(missing)


def update_dce_anchor(normal):
    """SymbolClass.hx 的 dceAnchor 数组尾插入缺类引用（既有名跳过——含注释提及）。"""
    path = os.path.join(ROOT, "src", "shim", "SymbolClass.hx")
    text = open(path, encoding="utf-8").read()
    missing = []
    for e in normal:
        cls = e["className"]
        if not re.search(r"(?<![A-Za-z0-9_])" + re.escape(cls) + r"(?![A-Za-z0-9_])", text):
            missing.append(cls)
    if not missing:
        return 0
    anchor = "\n\t\t\t];"
    if text.count(anchor) != 1:
        fail("SymbolClass.hx 的 dceAnchor 收尾锚不唯一（\\n\\t\\t\\t]; 出现 %d 次）"
             % text.count(anchor))
    # 数组字面量跨行元素之间要逗号：既有末条目没有尾逗号，往后追加前先补上；
    # 重跑时末行已带尾逗号则不动
    head = text[:text.index(anchor)]
    last_nl = head.rindex("\n")
    last_line = head[last_nl + 1:]
    if not last_line.rstrip().endswith(","):
        text = head[:last_nl + 1] + last_line.rstrip() + "," + text[len(head):]
    block = ["\t\t\t\t// #181 作物生长档全族：nc_data.php crops 表 × asset_id 推导的",
             "\t\t\t\t// 可达类名全集（0 档 ⟺ m0 可解、6 档 ⟺ m4 可解、1/2/3 档恒自家；",
             "\t\t\t\t// 公共分支 Crop_1_0/Crop_1_6 是先行条目不重复）。Crop.setState 经",
             "\t\t\t\t// requestClass(_cropName + \"_\" + _classStep) 反射构造（Crop.hx:108），",
             "\t\t\t\t// 编译期零引用，必须锚进来——缺哪个 shim，那个作物 ≥1 档的本体就",
             "\t\t\t\t// 不可见（issue #181 真机「可摘、看不见」）。dump 实测异常条目不",
             "\t\t\t\t// 建 shim（原版同样拿不到类）。三件套对账门",
             "\t\t\t\t// test/CropStageLibrariesTest.hx，生成器 tools/gen_crop_stage_shims.py"]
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
    rows, assets = parse_nc_data()
    entries = derive_entries(rows, assets)
    if not entries:
        fail("nc_data.php crops 表推不出任何条目（部署包缺失？）")
    normal, anomalies = classify(entries)
    libs = needed_libs(normal)
    written, kept, bad = write_shims(normal)
    manifest_added = update_manifest(libs)
    libraries_added = update_libraries(libs)
    anchored = update_dce_anchor(normal)

    print("gen_crop_stage_shims: 可达类名 %d 个（%d 行作物）" % (len(entries), len(rows)))
    print("  正常条目：%d 个；异常条目：%d 个（跳过不建 shim——原版同样拿不到类）"
          % (len(normal), len(anomalies)))
    if anomalies:
        print("  【异常清单】（逐条原因，PR 说明附全文）：")
        for e, why in anomalies:
            print("    %s（cId=%d 第 %d 档，库 %s）：%s"
                  % (e["className"], e["cid"], e["step"], e["library"], why))
    print("  新建 shim：%d 个" % len(written))
    print("  既有保留：%d 个（%s）"
          % (len(kept), ("、".join(sorted(kept)[:8]) + (" ……" if len(kept) > 8 else "")) or "无"))
    print("  涉及库（去重）：%d 个" % len(libs))
    print("  legacy-assets.txt 追加：%d 行" % manifest_added)
    print("  libraries.xml 追加：%d 条" % libraries_added)
    print("  dceAnchor 追加：%d 个类引用" % anchored)
    if bad:
        print("!! 对账不符 %d 个：" % len(bad))
        for cls, why in bad:
            print("    %s: %s" % (cls, why))
        sys.exit(1)
    print("ok")


if __name__ == "__main__":
    main()
