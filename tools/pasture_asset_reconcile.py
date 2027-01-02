# -*- coding: utf-8 -*-
"""牧场素材清单与缺口：脚本对账（issue #514）。

列出牧场会加载的全部地址并对账：已打包 / 缺失 / 撞名 / 部署包里没有
（豁免件带理由单列；带 ?query 的地址进「查询串拦路」节——文件已对账，
但 LocalSwfLoader.libraryIdForUrl 不剥 query，运行期映射落空）。地址来源两路：

  1. 配置：mc_main.php / mc_card.php（PHP heredoc XML）、animal_v_145.xml、
     wild_v_37.xml —— `$url` 是 web_root（legacy/manifest.json：
     legacy/deploy/QFarmFlash/source/core），`module/…` 相对地址同落到
     web_root 下；不带 module/ 前缀的裸相对地址（icon/updataimg/…）也按
     web_root 相对解析（原版宿主页解析同口径）。
  2. 代码模板：src/mc/**、src/wild/**（McAPI.getURL——#248 收编翻译的牧场
     壳/场景模块，wildanimal/weapon/bg 三族）与 src/mc/view/farm/GetCropID.hx
     拼出的地址族（牧场进程消费的是这份——ShopSeedWindow.hx:21 import
     mc.view.farm.GetCropID，Animal.hx/ProductContainer.hx/McAPI.hx 同；
     src/common/GetCropID.hx 是农场 main3 进程的 crop 解析器，其 crops/
     allcrops/farm/dogs 族属农场域、不在牧场账内。每条的出处写在
     TEMPLATES 表的 provenance 里；族成员按部署目录枚举、按配置门判
     可达性——叫声两声道按门驱动：声道 1 sound="1" ∩
     商店在售（animaltype.php），声道 2 「小贴士：」+tip 文本含 4 连空格
     （ShopSeedWindow.hx:470-471 的真门逐句复刻——heredoc 缩进保留在文本
     节点首部使 292/299 过门，6291-6294/1497-1499 这 7 条行内 tip 无缩进
     也无内部 4 连空格、门不开）∩ 在售；盘上不存在的门开件按「部署包里
     没有」报原版 404 缺口，channel 2 的缺位 URL 聚合为一列）。

jpg/png 不入 swf 资产库（只有 .swf 映射 Assets 库；CLAUDE.md 资产节），
它们在原版/移植版里都是绝对 URL 网络加载——与 CGI 同一可达性类别，
单列一节报告。裸 `new Loader()`（FileLoader / mc.view.CropLoader /
MaterialLoaderProxy）走的 swf 同理：网络路径原样保留，已入库的族是
「素材先行」(#249 先例)，消费侧换 LocalSwfLoader 随各消费类的翻译批次。

用法：python3 tools/pasture_asset_reconcile.py
exit 0 = 对账干净（无缺失/无撞名）；exit 1 = 有缺口要补。
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEPLOY = os.path.join(ROOT, "legacy", "deploy", "QFarmFlash", "source", "core")
MOD = os.path.join(DEPLOY, "module")
LIBRARIES_XML = os.path.join(ROOT, "libraries.xml")
MANIFEST_TXT = os.path.join(ROOT, "assets", "legacy-assets.txt")

# ---------------------------------------------------------------------------
# 配置原文（PHP heredoc → XML 文本；$url 是 web_root 占位）
# ---------------------------------------------------------------------------


def heredoc_xml(rel_php):
    """取 PHP 文件第一个 `<<<XML ... XML;` heredoc 里的 XML 原文。"""
    with open(os.path.join(ROOT, "legacy", "deploy", rel_php), encoding="utf-8") as f:
        txt = f.read()
    m = re.search(r"<<<XML\r?\n(.*?)\r?\nXML;", txt, re.S)
    return m.group(1)


MC_MAIN = heredoc_xml("QFarmFlash/source/core/source/xml/mod/mc_main.php")
MC_CARD = heredoc_xml("QFarmFlash/source/core/source/xml/mod/mc_card.php")
MC_DATA = heredoc_xml("QFarmFlash/source/core/source/xml/mod/mc_data.php")


def cfg_text(xml, tag):
    """<tag>文本体</tag> 首个命中的文本（flopSWF / vipReturnButton 等）。"""
    m = re.search(r"<%s>(.*?)</%s>" % (tag, tag), xml, re.S)
    return m.group(1).strip() if m else None


# ---------------------------------------------------------------------------
# 库声明 / 同步清单 / libraryIdForUrl 语义复刻（src/shim/LocalSwfLoader.hx）
# ---------------------------------------------------------------------------


def load_libraries():
    with open(LIBRARIES_XML, encoding="utf-8") as f:
        xml = f.read()
    lib = {i: p for p, i in re.findall(r'<library path="([^"]+)" id="([^"]+)"', xml)}
    # <assets> 直引数据文件（xml 等）：路径是部署包相对路径
    assets = set(re.findall(r'<assets path="([^"]+)"', xml))
    return lib, assets


def load_manifest_lines():
    with open(MANIFEST_TXT, encoding="utf-8") as f:
        return {ln.strip() for ln in f if ln.strip() and not ln.strip().startswith("#")}


def library_id_for_url(url):
    """URL → 库 id；不映射返回 None。与 LocalSwfLoader.libraryIdForUrl
    **逐句**同款（src/shim/LocalSwfLoader.hx:141-168）：含 module/、取尾段
    文件名（**不剥 ?query/#fragment**——带查询串的文件名过不了 \\.swf$
    判、落 null 走网络路径，这是 shim 的真实行为，对账不得比它宽松）、
    id=去后缀文件名，board_/diy_/snd1_/snd2_ 前缀例外同序（board 特判
    先于 diy）。"""
    if url is None:
        return None
    marker = url.find("module/")
    if marker == -1:
        return None
    tail = url[marker + len("module/"):]
    filename = tail.rsplit("/", 1)[-1]
    if not re.search(r"\.swf$", filename, re.I):
        return None
    lid = filename[:-4]
    if "diy/board/" in tail:
        lid = "board_" + lid
    elif "ui/farm/diy/" in tail:
        lid = "diy_" + lid
    if "sound/animal/1/" in tail:
        lid = "snd1_" + lid
    if "sound/animal/2/" in tail:
        lid = "snd2_" + lid
    return lid


def deploy_exists(addr):
    """地址 → 部署包内是否存在。$url 是 web_root（source/core）；地址里的
    module/ 是 web_root 下的真实目录，deploy 落点是 source/core/module/…。"""
    rel = addr.split("?", 1)[0].split("#", 1)[0]
    if "://" in rel:  # 外网地址（appimg CDN 等）不在部署包域
        return None
    if rel.startswith("$url/"):
        rel = rel[len("$url/"):]
    if rel.startswith("module/"):
        rel = rel[len("module/"):]
    return os.path.exists(os.path.join(MOD, rel))


def manifest_rel(addr):
    """地址 → assets/legacy-assets.txt 行形（source/core/module/… 全路径：
    module/ 是 web_root 下的真实目录名，不剥）。"""
    rel = addr.split("?", 1)[0]
    rel = rel[len("$url/"):] if rel.startswith("$url/") else rel
    return "source/core/" + rel


# ---------------------------------------------------------------------------
# 配置地址清单（每条 provenance = 配置出处）
# ---------------------------------------------------------------------------

CONFIG_ADDRS = []  # (addr, kind, provenance)；kind: swf/jpg/xml/dir/cfg


def add(addr, provenance, kind=None):
    if addr is None:
        return
    if kind is None:
        kind = ("xml" if re.search(r"\.xml$", addr, re.I) else
                "jpg" if re.search(r"\.(jpg|png)$", addr, re.I) else
                "swf" if addr.endswith(".swf") or ".swf?" in addr else "cfg")
    CONFIG_ADDRS.append((addr, kind, provenance))


for m in re.finditer(r'<material url="([^"]+)"', MC_MAIN):
    add(m.group(1), "mc_main.php moduleList main <material>（Loading 链）")
for m in re.finditer(r'<module name="([^"]+)" url="([^"]+)"', MC_MAIN):
    name, url = m.groups()
    # moduleList 主文件（main）与 moduleList2 各模块；hunter/wildanimal/
    # wildaweapon 三个是目录前缀（尾带 /，成员由代码模板族拼出）
    add(url, "mc_main.php moduleList%s <module name=%s>" % (
        "2" if name in ("task", "upgrade", "hunter", "drop9", "wildanimal",
                        "wildaction", "wildaweapon", "intel", "mouse") else "",
        name),
        "dir" if url.endswith("/") else None)
m = re.search(r'<wild url="([^"]+)" loader="([^"]+)"', MC_MAIN)
if m:
    add(m.group(1), "mc_main.php wild@url（数据配置，<assets> 直引）", "xml")
    add(m.group(2), "mc_main.php wild@loader（main_swfs：WildShell_v_33）")
m = re.search(r'<updataDen url="([^"]+)" firstOpen="([^"]+)" shareImg="([^"]+)"', MC_MAIN)
if m:
    add(m.group(1), "mc_main.php updataDen@url（ResearchWin.hx:685-691）")
    add(m.group(2), "mc_main.php updataDen@firstOpen（ResearchFirstOpen.hx:63）")
    add(m.group(3), "mc_main.php updataDen@shareImg（shareHandler 传参图）", "jpg")
add(cfg_text(MC_MAIN, "flopSWF"), "mc_main.php <flopSWF>（翻牌活动窗）")
add(cfg_text(MC_MAIN, "vipReturnButton"), "mc_main.php <vipReturnButton>（VIP 回归横幅）", "jpg")
m = re.search(r'<magicalBaby uiUrl="([^"]+)"', MC_MAIN)
if m:
    add(m.group(1), "mc_main.php magicalBaby@uiUrl（appimg CDN，2012 已过期）")
m = re.search(r'<levelup url="([^"]+)" picUrl="([^"]+)"', MC_MAIN)
if m:
    add(m.group(1), "mc_main.php levelup@url（升级窗素材）")
    add(m.group(2), "mc_main.php levelup@picUrl（升级分享图）", "jpg")
# activity_list 各 <activity>@src（外部联合活动模块；wildAdvanture 的
# WildAdvMain_v_9 在 main_swfs 名单——豁免账）
for a in re.finditer(r'<activity\b([^>]*)>', MC_MAIN):
    attrs = dict(re.findall(r'(\w+)="([^"]*)"', a.group(1)))
    if attrs.get("src"):
        add(attrs["src"], "mc_main.php activity_list <activity id=%s> @src"
            "（外部联合活动模块）" % attrs.get("id", ""))
for c in re.finditer(r'<card id="([^"]+)"[^>]*src="([^"]+)"', MC_CARD):
    add(c.group(2), "mc_card.php card id=%s（Master2.loadCardXML 并入 INI → "
                   "idToCardSrc → MaterialLoaderProxy.loadMaterial）" % c.group(1))

# wild_v_37.xml（wild@url 下发的场景配置；animal_v_145.xml 见下——内容零资产
# URL，只作为地址源逐一对账）
with open(os.path.join(MOD, "mc", "farm", "wild", "wild_v_37.xml"), encoding="utf-8") as f:
    WILD_XML = f.read()
for r in sorted(set(re.findall(r'[\w./$-]+\.swf', WILD_XML))):
    add(r, "wild_v_37.xml 引用（牧场野场景模块/物料）")

# animal_v_145.xml（#513 牧场启动链的静态动物配置：McFlashVars.hx:85
# animalConfig_url_qz flashvar → Master2 启动拉取；部署包实文件
# module/mc/xml/animal_v_145.xml，libraries.xml <assets> 直引不拷贝；
# 内容零 swf/jpg 引用——本行对账「配置文件本体也是被加载的地址」）
add("module/mc/xml/animal_v_145.xml",
    "McFlashVars.hx:85 animalConfig_url_qz（#513 启动链静态动物配置；内容零资产 URL）",
    "xml")

# mcloader 入口加载条（#512）：flashvar loadingUrl 下发，Loading.loadBar 拉取
add("module/loading2_v_3.swf",
    "mc.htm:42 flashvar loadingUrl（common/view/Loading.loadBar，#512 入库）")

# ---------------------------------------------------------------------------
# 代码模板族（src/mc/** 拼地址；出处 = 文件:行；成员按部署目录枚举）
# ---------------------------------------------------------------------------

# 门数据：mc_data.php 动物配置（声道 1 的 sound 门、声道 2 的 tip 门、
# getAnimalURL 的 ?v= 拼接门）
ANIMAL_SOUND = {}
ANIMAL_TIP = {}
ANIMAL_V = {}
for m in re.finditer(r"<animal\b([^>]*)>(.*?)</animal>", MC_DATA, re.S):
    attrs = dict(re.findall(r'(\w+)="([^"]*)"', m.group(1)))
    tip = re.search(r"<tip>(.*?)</tip>", m.group(2), re.S)
    ANIMAL_SOUND[attrs["id"]] = attrs.get("sound", "")
    # getTipInfo 的文本是整段文本节点原样（GetCropID.hx:866 textOf 拼接全部
    # 非元素子件——haxe Xml.parse 保留空白，见 GetCropID.hx:540 PORT-NOTE）；
    # 声道 2 门 = ("小贴士："+tip).indexOf("    ")（ShopSeedWindow.hx:470-471
    # 逐句），heredoc 缩进保留在文本首部使 292/299 过门——6291-6294/1497-1499
    # 这 7 条行内 tip（无首部缩进、无内部 4 连空格）门不开
    ANIMAL_TIP[attrs["id"]] = tip.group(1) if tip else None
    # v 属性存在（值 0/1/2/3 皆算）→ getAnimalURL 拼 ?v=<v>（GetCropID.hx:279-283）
    ANIMAL_V[attrs["id"]] = attrs.get("v")

# 商店在售动物：mymc.php mod=cgi_get_animals 按服务器 $animaltype 全表
# （config/mc/animaltype.php，行首 # 注释的条目下架）下发——叫声 URL 的
# 构造域（ShopSeedWindow 是唯一叫声消费方，商店瓦点开才有本窗）
SHOP_ANIMALS = set()
with open(os.path.join(DEPLOY, "config", "mc", "animaltype.php"), encoding="utf-8") as f:
    for ln in f:
        if ln.strip().startswith("#"):
            continue
        m = re.search(r'"cId"\s*=>\s*(\d+)', ln)
        if m:
            SHOP_ANIMALS.add(m.group(1))

# 叫声门开 id 集（URL 构造域；ShopSeedWindow.hx:432 / :470-471 两道门，
# 两门都是运行期真公式的逐句复刻）
CH1_GATED = {i for i, s in ANIMAL_SOUND.items() if s == "1"} & SHOP_ANIMALS
CH2_GATED = {i for i, t in ANIMAL_TIP.items()
             if t is not None and ("小贴士：" + t).find("    ") != -1} & SHOP_ANIMALS


def list_dir(rel_dir, suffix=".swf"):
    d = os.path.join(MOD, rel_dir)
    return sorted(f for f in os.listdir(d) if f.endswith(suffix)) if os.path.isdir(d) else []


TEMPLATES = []


def template(rel_fmt, provenance, gate=None, members=None, kind="swf"):
    TEMPLATES.append({"fmt": rel_fmt, "provenance": provenance, "gate": gate,
                      "members": members, "kind": kind})


# swf 族——成员按部署目录枚举、按门判可达
template("farm/product/p<cId>.swf",
         "ProductContainer.hx:409（getMaterial('Product'+id) 的 url 族）",
         members=["mc/farm/product/" + f for f in list_dir("mc/farm/product")])
template("farm/aswf/a<cId>_<stage>.swf(?v=)",
         "GetCropID.hx:281/283 getAnimalURL（Animal.hx:413 getMaterial；v≠0 追加 ?v=）",
         members=["mc/farm/aswf/" + f for f in list_dir("mc/farm/aswf")])
template("main/sound/animal/1/s<cId>.swf",
         "ShopSeedWindow.hx:760 onSoundClick（门：mc_data sound=\"1\"——"
         "idToSound==1 才显 SoundIcon，:432；商店在售才开本窗）",
         gate=lambda f: ANIMAL_SOUND.get(f[1:-4], "") == "1",
         members=["mc/main/sound/animal/1/s%s.swf" % i for i in sorted(CH1_GATED)])
template("main/sound/animal/2/s<cId>.swf",
         "ShopSeedWindow.hx:509 onSoundClick2（门：\"小贴士：\"+getTipInfo 的 "
         "indexOf(\"    \")——heredoc 缩进保留在文本节点首部，292/299 过门；"
         "6291-6294/1497-1499 行内 tip 门不开）",
         gate=lambda f: ANIMAL_TIP.get(f[1:-4]) is not None
         and ("小贴士：" + ANIMAL_TIP[f[1:-4]]).find("    ") != -1,
         members=["mc/main/sound/animal/2/" + f for f in list_dir("mc/main/sound/animal/2")])
template("farm/diy/z<1|2|3>_<id>_<lv>[_ok|_ing].swf",
         "GetCropID.hx:118-178 idToDiyUrl2（Pasture.hx:230-256 itemsChange → "
         "DiyScene.setDIYUrl:500-522 → FileLoader 队列）",
         members=["mc/farm/diy/" + f for f in list_dir("mc/farm/diy") if f.endswith(".swf")])
template("farm/animal/a<cId>b_s.swf",
         "GetCropID.hx:380 getShopIconUrl param4（CropItem.hx:150 cType==6 限购件）",
         members=["mc/farm/animal/" + f for f in list_dir("mc/farm/animal") if f.endswith("b_s.swf")])
template("farm/hunter/h_<id>.swf",
         "Pasturelands.hx:705 requestClass（moduleList2 hunter url 前缀拼 h_<id>.swf）",
         members=["mc/farm/hunter/" + f for f in list_dir("mc/farm/hunter")])
# 野战素材族（src/wild——#248 收编翻译的牧场壳/场景模块经 McAPI.getURL 拼址；
# 素材已按 #249 素材先行入库，消费侧翻译随 wild 批次）
template("farm/wild/wildanimal_<id>.swf",
         "McAPI.hx:167-169 getURL(\"wildanimal\")（src/wild/com/shell/stage/"
         "WildAnimal.hx:69 requestClass；moduleList2 wildanimal 目录前缀）",
         members=["mc/farm/wild/" + f for f in list_dir("mc/farm/wild")
                  if re.match(r"wildanimal_\d+\.swf$", f)])
template("farm/wild/weapon<id>.swf",
         "McAPI.hx:171-173 getURL(\"wildaweapon\")（WildAnimal.hx:151 requestClass"
         "命中武器；moduleList2 wildaweapon 目录前缀）",
         members=["mc/farm/wild/" + f for f in list_dir("mc/farm/wild")
                  if re.match(r"weapon\d+\.swf$", f)])
template("farm/wild/bg.swf",
         "WildScene_v_25 WildStage.as:277 _bglder.load（#248 翻译批次，素材已 "
         "#249 先行入库）",
         members=["mc/farm/wild/bg.swf"])
# 死路/单件 swf
template("main/animal/a<cId>.swf",
         "MainCommand.hx:1277 getCropsMaterial（module/mc/main/animal/ 部署包不存在）",
         members=["mc/main/animal/"], kind="dead")
template("main/plan.swf",
         "Master2.hx:353 houseDataChange（窝棚升级浮层；部署包无此件）",
         members=["mc/main/plan.swf"], kind="dead")
template("mc/kfc_mc.swf", "MyIconBar.hx:209 loadAdvertiseIcon（部署包无此件）",
         members=["mc/kfc_mc.swf"], kind="dead")
template("mc/hpActivityRes.swf", "MyIconBar.hx:216（hp 活动位；部署包无此件）",
         members=["mc/hpActivityRes.swf"], kind="dead")
template("main/windows/flopGift.swf", "GetCropID.hx:213 getFlopUrl（#249 排除件）",
         members=["mc/main/windows/flopGift.swf"], kind="excluded")
template("main/outswf/help.swf",
         "HelpWindow.hx:54（LEAK：自带交互 AS3，#248 专项立项，暂不入库）",
         members=["mc/main/outswf/help.swf"], kind="excluded")
template("ui/361.swf",
         "NPContainer.hx:79 / NPCView.hx:84（a361 活动窗 6/26/2012-7/1/2012 已永久关闭，URL 不会被构造）",
         members=["ui/361.swf"], kind="gated_dead")
# jpg/png 模板族（网络加载，不入 swf 库——issue 第 4 点）
template("farm/animal/a<cId>.jpg / a<cId>b.jpg / a<cId>p.jpg / a<cId>e(.png|_b.png)",
         "GetCropID.hx:189-191 / :296-300 / :369-401 getShopIconUrl·getWareHouseIconUrl"
         "·动物信息 e 变体（MaterialLoaderProxy 裸 Loader）",
         kind="jpg")
template("farm/VipAnimal/<VipSeedBuyBg.jpg|VipSeedTabBg.jpg|vipUser.png|normalUser.png|VipIcon.png>",
         "ShopSeedWindow.hx:210 / ShopSeedTile.hx:358-365 / FruitItem.hx:198（normalUser.png 与 VipSeedBuyBg.jpg 部署包缺件）",
         kind="jpg")
template("farm/wild/pic/<id>_<n>.jpg / <id>_<s>_<n>.jpg",
         "GetCropID.hx:95-99 getWildIcon + MaterialLoaderProxy.hx:121-125 getWildIcon",
         kind="jpg")
template("farm/hunter/h_<id>.jpg", "MaterialLoaderProxy.hx:91-95 loadHunter（GetCropID.hx:259 "
         "param2 时 jpg→png 变体）",
         kind="jpg")
template("farm/icon/<s><id>.png", "GetCropID.hx:401-405 getAnimalInfoIconUrl",
         kind="jpg")
template("farm/diy/z1_<id>_1_shop.jpg",
         "GetCropID.hx:523-529 getShopDiyUrl（MaterialLoaderProxy.hx:115-118 loadBg）",
         kind="jpg")
template("farm/diy/<up_p|up_w><n>.jpg|.png",
         "窝/棚升级预览图 pic1/pic2：UpgradeWindow.hx:213-215、DenShedItemRender.hx:101-102"
         "/:116-118、UpdataDen.hx:331-335（level≤8 .jpg 否则 .png，pic2 恒 .png）",
         kind="jpg")
template("farm/tools/prop_<cId>.jpg",
         "PackItem.hx:152（道具包图；module/mc/farm/tools/ 目录部署包整体不存在）",
         kind="jpg")

# ---------------------------------------------------------------------------
# 豁免账（不入库但非缺失：逐件理由；与 test/PastureAssetReconcileTest 同源）
# ---------------------------------------------------------------------------

EXEMPT = {
    # main_swfs 反编译名单（牧场 wild 族归翻译批次，入库随批次；WildShellNc_v_5 已在库）
    "Master2_v_142.swf": "主程序代码 swf：本移植即其翻译本体（main_swfs 名单）",
    "mc/farm/wild/WildShell_v_33.swf": "main_swfs 反编译名单（#248），入库随牧场 wild 批次；农场侧同位壳 WildShellNc_v_5 已在库",
    "mc/farm/wild/WildScene_v_25.swf": "main_swfs 反编译名单（#248），入库随牧场 wild 批次",
    "mc/farm/wild/ToolScene_v_24.swf": "main_swfs 反编译名单（#248），入库随牧场 wild 批次",
    "wildAdv/WildAdvMain_v_9.swf": "main_swfs 反编译名单（activity_list wildAdvanture 活动模块，#248 牧场 wild 批次）",
    # #249 消费对账钉死的排除件（PastureMaterialLibrariesTest 负断言）
    "mc/main/windows/flopGift.swf": "#249 排除（活动切割模块：WindowLayer 反射链恒 null；负断言钉死）",
    "mc/main/windows/flopGift_v_5.swf": "#249 排除（flopSWF 配置指件，活动切割模块不可达；负断言钉死）",
    "mc/main/windows/nokia_v_0.swf": "#249 排除（INI.data.nokia 配置缺位 + NokiaIcon 未翻；负断言钉死）",
    "mc/farm/enemy/mouse.swf": "#249 排除（moduleList2 mouse 指件；原版死功能零消费点；负断言钉死）",
    "mc/main/hunter_v_1.swf": "#249 排除（moduleList2 hunter 同名模块件；真身族是 farm/hunter/h_N；负断言钉死）",
    "mc/main/tmptitle_v_0.swf": "#249 排除（全树零引用；负断言钉死）",
    "mc/main/tmptitle_v_5.swf": "#249 排除（全树零引用；负断言钉死）",
    "mc/main/updateDen/updataDen_v_4.swf": "#249 排除（mc_main.php:112 只指 v_7/v_2，死副本；负断言钉死）",
    "mc/main/updateDen/firstIn_v_0.swf": "#249 排除（死副本；负断言钉死）",
    "mc/farm/wild/submodule/Hallow_v_0.swf": "#249 排除（万圣节活动件零引用；负断言钉死）",
    "mc/farm/wild/submodule/hallowAnimal_v_0.swf": "#249 排除（万圣节活动件零引用；负断言钉死）",
    # #514 本单裁决的豁免
    "ui/361.swf": "NPContainer/NPCView 广告位：mc_main.php:128 a361 活动窗 6/26/2012-7/1/2012 已永久关闭，URL 不会被构造",
    "mc/module/pasturefirecraker2012_v_0.swf": "全树（配置+反编译+src）零引用死件",
    "mc/hunter/h_18.swf": "mc/hunter/ 目录全树零引用（真身族 = farm/hunter/，moduleList2 hunter url 前缀）",
    # 叫声道 1 的 3 件盘上门关件（sound="0"）不在本账：模板族按门生成，
    # 盘上多余件在主流程按 ANIMAL_SOUND 逐件报「部署盘多余件」
}


def exempt_reason(addr):
    """地址 → 豁免理由（键形兼容 $url/module/、module/、裸 mc/… 三种前缀写法）。"""
    rel = addr.split("?", 1)[0]
    for cand in (rel,
                 re.sub(r"^\$url/", "", rel),
                 re.sub(r"^module/", "", re.sub(r"^\$url/", "", rel)),
                 re.sub(r"^module/", "", rel)):
        if cand in EXEMPT:
            return EXEMPT[cand]
    return None


# ---------------------------------------------------------------------------
# 主流程
# ---------------------------------------------------------------------------


def main():
    lib, assets_decls = load_libraries()
    manifest = load_manifest_lines()
    st = {"ok": [], "missing": [], "collision": [], "absent": [], "exempt": [], "query": []}

    def classify(addr, provenance, kind):
        if kind in ("jpg", "dir", "cfg"):
            return
        if kind == "xml":
            direct = "legacy/deploy/QFarmFlash/" + manifest_rel(addr)
            if direct in assets_decls:
                st["ok"].append((addr, provenance + " —— <assets> 直引 %s" % direct))
            else:
                st["missing"].append((addr, provenance + " —— <assets> 未声明 %s" % direct))
            return
        exists = deploy_exists(addr)
        reason = exempt_reason(addr)
        if reason:
            st["exempt"].append((addr, provenance + " —— " + reason))
            return
        if exists is None:
            st["absent"].append((addr, provenance + " —— 外网地址，非部署包域"))
            return
        if not exists:
            st["absent"].append((addr, provenance + " —— 部署包里没有（原版同样 404）"))
            return
        raw = addr if "module/" in addr else "$url/module/" + addr
        lid = library_id_for_url(raw)
        if lid is None:
            if "?" in raw or "#" in raw:
                # 查询串拦路：libraryIdForUrl 不剥 ?query（逐句复刻），带
                # ?v= 的 URL 过不了 \.swf$ 判——底层文件可能已打包，但运行期
                # 映射落空、LocalSwfLoader 落回网络路径（既有缺口，报告单列）
                base_lid = library_id_for_url(re.split(r"[?#]", raw, maxsplit=1)[0])
                state = ("库已打包 id=%s" % base_lid) if base_lid in lib else (
                    "底层库未声明 id=%s" % base_lid if base_lid else "库映射域外")
                st["query"].append((addr, provenance
                                    + " —— 带查询串，libraryIdForUrl 不剥 query→映射落空走网络路径（%s）"
                                    % state))
                return
            st["exempt"].append((addr, provenance + " —— 库映射域外（非 module/ 下 .swf 形态）"))
            return
        if lid not in lib:
            st["missing"].append((addr, provenance + " —— 期望库 id=%s 未声明" % lid))
            return
        path = lib[lid]
        if path != "assets/legacy/" + manifest_rel(addr):
            st["collision"].append((addr, provenance + " —— library path 与同步落点不符：%s" % path))
            return
        if manifest_rel(addr) not in manifest:
            st["missing"].append((addr, provenance + " —— legacy-assets.txt 缺行：%s" % manifest_rel(addr)))
            return
        st["ok"].append((addr, provenance))

    # 1) 配置地址
    for addr, kind, prov in CONFIG_ADDRS:
        classify(addr, prov, kind)

    # 2) 代码模板族
    for t in TEMPLATES:
        if t["members"] is None:
            continue  # jpg 模板族只在报告节列出
        for m in t["members"]:
            if t["kind"] == "dead":
                st["absent"].append(("module/" + m, t["provenance"] + " —— 部署包里没有（原版同样 404）"))
                continue
            if t["kind"] in ("excluded", "gated_dead"):
                st["exempt"].append(("module/" + m if not m.startswith("module/") else m,
                                     t["provenance"]))
                continue
            if t["gate"] is not None and not t["gate"](os.path.basename(m)):
                st["exempt"].append(("module/" + m, t["provenance"].split("（")[0]
                                     + "（门不开：本件不在门内）"))
                continue
            classify("$url/module/" + m if "module/" not in m else m, t["provenance"], "swf")

    # 叫声道 1：盘上门关件（sound="0"）按配置逐件报部署盘多余——不入库但
    # 在盘上，对账要可见（299 动物里 3 件，其余门关动物的 1/sNNNN.swf 盘上
    # 根本不存在，连多余件都不是）
    for f in list_dir("mc/main/sound/animal/1"):
        cid = f[1:-4]
        if ANIMAL_SOUND.get(cid) != "1":
            st["exempt"].append(("$url/module/mc/main/sound/animal/1/" + f,
                                 "ShopSeedWindow.hx:760 onSoundClick（门不开：mc_data "
                                 "sound=\"%s\"≠1，SoundIcon 不显，:432）—— 部署盘多余件"
                                 % ANIMAL_SOUND.get(cid, "")))
    # 叫声道 2：门开 291（真门 tip∩在售）、盘上仅 56 件——其余 235 个 URL
    # 原版即 404（服务器按 $animaltype 全表下发，动物在售即有本窗），聚合一列
    ch2_disk = {f[1:-4] for f in list_dir("mc/main/sound/animal/2")}
    ch2_absent = CH2_GATED - ch2_disk
    st["absent"].append(("module/mc/main/sound/animal/2/s<cId>.swf（%d 个 URL 聚合）" % len(ch2_absent),
                         "ShopSeedWindow.hx:509 onSoundClick2 —— 门开（tip 含 4 连空格）%d 头 ∩ 商店在售，"
                         "盘上仅 56 件：其余 %d 个 s<cId> 原版同样 404（animaltype.php 在售"
                         "全表下发，缺件不造）" % (len(CH2_GATED), len(ch2_absent))))
    # aswf 族查询串聚合：248/299 动物带 v 属性 → getAnimalURL 两档全拼 ?v=
    # （GetCropID.hx:279-283）——RSLManager→LocalSwfLoader 映射落空
    with_v = {i for i, v in ANIMAL_V.items() if v is not None}
    st["query"].append(("farm/aswf/a<cId>_<stage>.swf?v=<v>（%d/594 件运行期 URL 聚合）"
                        % (len(with_v) * 2),
                        "GetCropID.hx:279-283 getAnimalURL（Animal.hx:416 → RSLManager.hx:202 "
                        "LocalSwfLoader）—— %d/299 动物带 v 属性，两档各拼 ?v=；594 件库已打包"
                        "（#249），但带查询串的 %d 个 URL 映射落空走网络路径（既有缺口）"
                        % (len(with_v), len(with_v) * 2)))

    # 报告
    print("== 牧场素材清单与缺口对账（issue #514）==\n")
    print("【已打包】%d 件" % len(st["ok"]))
    for a, p in sorted(st["ok"])[:8]:
        print("    %s  (%s)" % (a, p))
    if len(st["ok"]) > 8:
        print("    …等，共 %d 件" % len(st["ok"]))
    print("\n【豁免】%d 件（逐件理由）" % len(st["exempt"]))
    for a, p in sorted(st["exempt"]):
        print("    %s  %s" % (a, p))
    print("\n【缺失】%d 件（须补进 legacy-assets.txt + libraries.xml 同一改动）" % len(st["missing"]))
    for a, p in sorted(st["missing"]):
        print("    %s  %s" % (a, p))
    print("\n【撞名】%d 件" % len(st["collision"]))
    for a, p in sorted(st["collision"]):
        print("    %s  %s" % (a, p))
    print("\n【部署包里没有】%d 件（原版同样 404，移植版不造件）" % len(st["absent"]))
    for a, p in sorted(st["absent"]):
        print("    %s  %s" % (a, p))
    print("\n【查询串拦路】%d 项（文件已打包/已对账，但运行期 URL 带 ?query，"
          "LocalSwfLoader.libraryIdForUrl 不剥 query——映射落空走网络路径，"
          "既有缺口、随消费批次另立项）" % len(st["query"]))
    for a, p in st["query"]:
        print("    %s  %s" % (a, p))
    print("\n【jpg/png（网络加载，不入 swf 库）】")
    print("    均为绝对 URL（getSwfUrl() = INI folder.url 前缀）网络加载，与 CGI 同一")
    print("    可达性类别：android 走系统网络栈按绝对地址可取（位图 Loader 直显，")
    print("    无 swf 运行时解析问题）。模板族：")
    for t in TEMPLATES:
        if t["kind"] == "jpg":
            print("    - %s  (%s)" % (t["fmt"], t["provenance"]))
    print("    部署包缺件（原版 404，越界项，不补）：")
    for a in ("farm/VipAnimal/normalUser.png", "farm/VipAnimal/VipSeedBuyBg.jpg",
              "module/mc/icon/levelUp.jpg", "module/mc/farm/tools/share/levelUp.jpg",
              "icon/updataimg/share.jpg", "module/ui/icons/levelUp.jpg（农场侧）",
              "farm/tools/prop_<cId>.jpg（PackItem.hx:152，目录整体缺失）"):
        print("    - %s" % a)
    bad = bool(st["missing"] or st["collision"])
    print("\n结论: %s" % ("FAIL —— 有缺失/撞名待补" if bad else "OK —— 对账干净"))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
