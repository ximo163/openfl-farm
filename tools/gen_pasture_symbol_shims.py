# -*- coding: utf-8 -*-
"""牧场符号 shim 族生成器（issue #305 implement）。

门（test/shim/SymbolShimCoverageTest.hx）扩面后 mc/wild 树反射字面量全量
枚举：115 个独立符号无 shim（noClass）+ MaoPaoFlag/Navigate 有类无锚
（noAnchor）。本生成器把这两类一次收口，外加白名单登记的运行时前缀
逐号族（Tool_/CursorTool_/Food/CursorTool2x/CursorTool3x/Hunter_/Grass_/
Upgrade——条目理由里写明「implement 建逐号 shim」的部分）：

  1. 逐符号建 shim（照 src/CanPickIcon.hx / src/ToolArrow.hx /
     src/VipIcon.hx 三形态：sprite→MovieClip+bind、button→SimpleButton+
     bindButton（#9）、bitmap→BitmapData+bindBitmap（#124））。
  2. 生成 src/shim/DceAnchorPasture.hx 分块（-dce full 下零引用的
     @:keep 类不进产物——锚机制见 SymbolClass.hx:65-72；分块不并单数组，
     #215 巨型 TU 防洪，DceAnchorDogs 先例），MaoPaoFlag/Navigate 两个
     既有 farm 侧绑定类同块补锚（write-tests 阶段的既定动作：「两个有
     类无锚补锚」）。
  3. SymbolClass.hx 合并循环补一行 DceAnchorPasture.entries()。

绑定库裁决（原版行为就是需求）：mc 侧 MaterialLib.searchClass 按
materialArray 先到先得 → mc_main.php moduleList 序 farmui1_v_42 →
farmui2_v_44 → commonui_v_12 → wild_ui_v_10 → title_v_7，moduleList2
（task_v_1/upgrade_v_1/hunter/intel_134…）后到。多库同导符号绑
moduleList 先者：GoldBigIcon（farmui1 vs task_v_1）、ITips1/ErrorTips
（farmui1 vs commonui/wild_ui）、CursorShouHuoAll（commonui vs wild_ui，
wild 副本的帧脚本登记行随之休眠——原版同样解析不到它）、RightButton/
LeftButton（farmui1 vs wild_ui_scene_v_6/wild_ui_tools_v_3）。

命名/包规则：
  - 符号名首字母小写（cbSkin 等 10 件）→ Haxe 类名首字母大写 +
    @:native("原名") 回键（canPickIcon 先例，仅限 getMaterial/getClass
    直查符号形态——本单 10 件全部直查，cites 逐件核实）。
  - test/ 树已有同名假面类（scan_module_paths 跨树重复模块路径门，
    2026-12-23 实测 11 件）→ 落 mcSym 包 + @:native 改键（对照
    wild.com.shell 大写包段钉名先例；write-tests 头注把 Tool_5_101 也
    列进撞名集——实测 test/ 并无 Tool_5_101 假面、真正撞名的是
    Tool_2_34，本表按实测走，PR 说明记录勘误）。
  - 其余 root 包、类名 = 符号名（仓库惯例，门靠文件路径解析）。

帧脚本/九宫格：绑定漏斗（SymbolClass.attach）自动挂
FrameScriptCompensation/PastureFrameScriptRegistry（#249 已把 1139 个
候选 swf 的 DoABC 提取干净：updataDen_v_7 的 researchItem/researching、
intel_134 的 Grass_134、upgrade_v_1 的 Upgrade1/Upgrade2、wild_ui_v_10
的 SellCrystalForm 登记行随本批 shim 的 bind 变为可达；farmui1/farmui2/
commonui/title/task/Fertilizer/h_* 导出表内零 DoABC，无可补偿），
Scale9Skin.compensate 同漏斗自动跑——符号侧零额外代码。

幂等：重跑整体重写同内容。用法（仓库根）：
    python3 -I tools/gen_pasture_symbol_shims.py
"""
import os
import sys
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

# 零依赖 swf 导出表探针（本仓 tools/，RECT 跳过等坑见其头注）——
# 符号定义 tag 类型（DefineSprite/DefineButton2/DefineBits*）的唯一权威
import probe_symbol_types as probe

LEGACY = os.path.join("legacy", "deploy", "QFarmFlash")

# 库 → 部署包路径（libraries.xml 已全部声明，本单不动资产面）。
# dict 序 = 绑定检索序：mc_main.php moduleList 先到先得（farmui1 →
# farmui2 → commonui → wild_ui → title），moduleList2（task/upgrade/
# hunter/intel）后到；updataDen/Fertilizer 是按需加载库，无 moduleList
# 撞名符号，排尾不影响裁决
LIBS = {
    "farmui1_v_42": "source/core/module/mc/main/farmui1_v_42.swf",
    "farmui2_v_44": "source/core/module/mc/main/farmui2_v_44.swf",
    "commonui_v_12": "source/core/module/mc/main/commonui_v_12.swf",
    "wild_ui_v_10": "source/core/module/mc/farm/wild/wild_ui_v_10.swf",
    "title_v_7": "source/core/module/mc/main/title_v_7.swf",
    "task_v_1": "source/core/module/mc/main/task_v_1.swf",
    "upgrade_v_1": "source/core/module/mc/main/upgrade_v_1.swf",
    "intel_134": "source/core/module/mc/farm/intel/intel_134.swf",
    "updataDen_v_7": "source/core/module/mc/main/updateDen/updataDen_v_7.swf",
    "Fertilizer_v_7": "source/core/module/ui/tools/Fertilizer_v_7.swf",
}
for _n in (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 16, 17, 18):
    LIBS["h_%d" % _n] = "source/core/module/mc/farm/hunter/h_%d.swf" % _n

# test/ 树同名假面类（2026-12-23 实测）→ mcSym 包 + @:native 改键
COLLISIONS = {
    "Animalnfo", "DataLoading", "ErrorTips", "Grass", "GrassPointNew",
    "HelpAdd", "HouseIcon1", "HouseIcon2", "LExpTitle", "ProductInfo",
    "Tool_2_34",
}

# 门全量枚举的 115 个独立符号（run 1 失败报告原文，noClass 清单）——
# 覆盖断言用：表里缺一个即硬失败
GATE_WORKLIST = """ActivityIcon AddAnimation AlertWindowTitle Animalnfo BB BBButton
ButtonDecorate2 ButtonMill ButtonSeed ButtonTheft BuyFoodTitle BuyFoodWindowTitle
BuyTinItemTitle CancelViewTitle CandoMC Clock15 Cursor CursorClearBB CursorDonate
CursorFlapper CursorFly CursorShouHuoAll DataLoading DefaultHead DenUpDate DiyLine
DiySubscript DiyUsedIcon DiyUsedIcon2 DiyWindowTitle DiyWindowTitle2 DonateButton
DonateTitle DragArea ErrorTips FlapperButton FloatingWindowBg FloatingWindowBg2
FlyButton FlyContent FlyDead FlyMC FoodTips Gaojia GoldBigIcon Grass GrassPointNew
HTips1 HTips2 HelpAdd House HouseIcon1 HouseIcon2 HouseTip ITips1 Icon_No LExpTitle
LeftButton MCLogo MaterialLoadError MaterialLoading Mucao MucaoGoumai NewIcon
NoticeWindowTitle ProductInfo ProfileWindowTitle ResearchMsgForm RightButton
ScrollBarIcon ScrollBarSkin ScrollDownSkin ScrollUpSkin SeedNormalBtnSelectedSkin
SellCropWindowTitle SellCrystalForm SellCubWindowTitle ShengChanButton
ShopSeedWindowTitle ShopWindowTitle ShouHuoAllButton SoundIcon SoundIcon2
SpecialFeedCanEnd SpecialFeedEnd SpecialFeedFlag Status_b Status_g Status_p
Status_t StepperBg TaskWindowTitle Tool_5_101 ToolsButton UpdataDenMainBox
UpdataDenTile UpdataDenTool WareHouseWindowTitle WarehouseForm2 WhistleButton
WhistleButton2 WhistleList WhistleWindowTitle WindowLine WorkPoint cbSkin cbSkin2
monthBeginArrow pengPaiZi researchAnimationBack researchAnimationFront researchItem
researching up_jiantou woPaiZi""".split()
assert len(GATE_WORKLIST) == 115

# 白名单登记的逐号族（CursorTool_ 条理由写八件、导出实测 11 件——
# CursorTool_4_3/4_18/4_72 三件条目漏计，本表按导出表全建，PR 说明勘误）
FAMILY_WORKLIST = (
    ["Tool_4_40", "Tool_4_3", "Tool_4_18", "Tool_4_72", "Tool_5_102"]
    + ["Tool_7_%d" % n for n in (1, 2, 3, 4, 30, 31, 32, 33, 34, 35)]
    + ["Tool_10_%d" % n for n in (11, 12, 15, 16)]
    + ["Tool_12_%d" % n for n in (40, 41, 42, 43)]
    + ["Tool_2_34"]
    + ["CursorTool_4_3", "CursorTool_4_18", "CursorTool_4_72"]
    + ["CursorTool_7_%d" % n for n in (1, 2, 3, 4, 30, 31, 32, 33)]
    + ["Food1", "Food1Big"]
    + ["CursorTool21", "CursorTool22", "CursorTool23", "CursorTool27"]
    + ["CursorTool30", "CursorTool31", "CursorTool32", "CursorTool33"]
    + ["Grass_134", "Upgrade1", "Upgrade2"]
    + ["Hunter_%d" % n for n in (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 16, 17, 18)]
)

# 既有类只补锚（不建文件）：
#   MaoPaoFlag —— src/MaoPaoFlag.hx（farmui_full_v_40 char#232，#58）；
#     mc 侧消费 src/mc/view/farm/DiyScene.hx:692 getMaterial("MaoPaoFlag")
#   Navigate —— src/Navigate.hx（farmui_full_v_40 char#215）；
#     mc 侧消费 src/mc/view/farm/land/Pasturelands.hx:146 getMaterial("Navigate")
# 注意：farmui1_v_42/commonui_v_12 也导出这两个符号（probe 实测），既有类
# 绑 farm 库——mc 侧拿到 farm 素材是既有撞名现状（@:native 注册键全局唯一，
# 一类不可两库），同 task1-9/task_v_1 撞名一族，裁决归续单（见 PR 说明）。
ANCHOR_ONLY = [
    ("MaoPaoFlag", "src/mc/view/farm/DiyScene.hx:692 getMaterial(\"MaoPaoFlag\")"),
    ("Navigate", "src/mc/view/farm/land/Pasturelands.hx:146 getMaterial(\"Navigate\")"),
]

# 消费点引述（逐件照移植代码实测行，cites.txt 2026-12-23）。运行时拼名族
# 引拼名行；独立符号引直查行。
C = {
    "ActivityIcon": 'src/mc/view/main/window/shop/CropItem.hx:176 MaterialLib.getMaterial("ActivityIcon")',
    "AddAnimation": 'src/mc/view/main/head/AddMoneyFloating.hx:35 MaterialLib.getMaterial("AddAnimation")',
    "AlertWindowTitle": 'src/mc/view/common/AlertWindow.hx:52 MaterialLib.getClass("AlertWindowTitle")',
    "Animalnfo": 'src/mc/view/farm/land/AnimalInfo.hx:63 MaterialLib.getMaterial("Animalnfo")',
    "BB": 'src/mc/view/farm/BBScene.hx:174 MaterialLib.getMaterial("BB")',
    "BBButton": 'src/mc/view/farm/toolBar/Tool_ClearBB.hx:16 MaterialLib.getMaterial("BBButton") as SimpleButton',
    "ButtonDecorate2": 'src/mc/view/main/head/HeadToolBar.hx:154 MaterialLib.getMaterial("ButtonDecorate2")（isOfType Sprite 探测）',
    "ButtonMill": 'src/mc/view/main/head/HeadToolBar.hx:125 MaterialLib.getMaterial("ButtonMill")（isOfType MovieClip 探测）',
    "ButtonSeed": 'src/mc/view/farm/toolBar/Tool_Pack.hx:16 MaterialLib.getMaterial("ButtonSeed") as SimpleButton',
    "ButtonTheft": 'src/mc/view/farm/toolBar/Tool_Theft.hx:16 MaterialLib.getMaterial("ButtonTheft") as SimpleButton',
    "BuyFoodTitle": 'src/mc/view/main/window/shop/ShopToolWindow.hx:77 MaterialLib.getClass("BuyFoodTitle")',
    "BuyFoodWindowTitle": 'src/mc/view/farm/packBar/BuyFoodWindow.hx:66 MaterialLib.getClass("BuyFoodWindowTitle")',
    "BuyTinItemTitle": 'src/mc/view/farm/animals/HunterFoodWindow.hx:42 MaterialLib.getClass("BuyTinItemTitle")',
    "CancelViewTitle": 'src/mc/view/main/window/shop/PreviewBackWindow.hx:31 MaterialLib.getClass("CancelViewTitle")',
    "CandoMC": 'src/mc/view/farm/animals/AnimalManager.hx:85 MaterialLib.getMaterial("CandoMC")',
    "Clock15": 'src/mc/view/farm/land/ClockOperateFloating.hx:47 MaterialLib.getMaterial("Clock15")',
    "Cursor": 'src/mc/view/farm/toolBar/Tool_Arrow.hx:16 MaterialLib.getMaterial("Cursor") as SimpleButton',
    "CursorClearBB": 'src/mc/view/main/cursor/Cursor_ClearBB.hx:20 MaterialLib.getMaterial("CursorClearBB")',
    "CursorDonate": 'src/mc/view/main/cursor/Cursor_Donate.hx:20 MaterialLib.getMaterial("CursorDonate")',
    "CursorFlapper": 'src/mc/view/main/cursor/Cursor_Flapper.hx:20 MaterialLib.getMaterial("CursorFlapper")',
    "CursorFly": 'src/mc/view/main/cursor/Cursor_Fly.hx:20 MaterialLib.getMaterial("CursorFly")',
    "CursorShouHuoAll": 'src/mc/view/main/cursor/Cursor_ShouHuoAll.hx:20 MaterialLib.getMaterial("CursorShouHuoAll")',
    "DataLoading": 'src/mc/view/common/DataLoading.hx:26 MaterialLib.getMaterial("DataLoading")',
    "DefaultHead": 'src/mc/view/main/head/PersonInfo.hx:166 MaterialLib.getMaterial("DefaultHead")',
    "DenUpDate": 'src/mc/view/farm/DiyScene.hx:742 MaterialLib.getMaterial("DenUpDate")',
    "DiyLine": 'src/mc/view/main/window/diy/DiyItem.hx:56 MaterialLib.getMaterial("DiyLine")',
    "DiySubscript": 'src/mc/view/main/window/diy/diy/CurrentDiy.hx:80 MaterialLib.getMaterial("DiySubscript")',
    "DiyUsedIcon": 'src/mc/view/main/window/diy/DiyItem.hx:154 MaterialLib.getMaterial("DiyUsedIcon")',
    "DiyUsedIcon2": 'src/mc/view/main/window/diy/HunterItem.hx:123 MaterialLib.getMaterial("DiyUsedIcon2")',
    "DiyWindowTitle": 'src/mc/view/main/window/shop/ShopDiyWindow.hx:96 MaterialLib.getClass("DiyWindowTitle")',
    "DiyWindowTitle2": 'src/mc/view/main/window/diy/DiyWindow.hx:51 MaterialLib.getClass("DiyWindowTitle2")',
    "DonateButton": 'src/mc/view/farm/toolBar/Tool_Donate.hx:16 MaterialLib.getMaterial("DonateButton") as SimpleButton',
    "DonateTitle": 'src/mc/control/DonateAnimalCommand.hx:106 MaterialLib.getClass("DonateTitle")',
    "DragArea": 'src/mc/view/farm/land/Pasturelands.hx:161 MaterialLib.getMaterial("DragArea")',
    "ErrorTips": 'src/mc/view/main/window/shop/ErrorText.hx:37 MaterialLib.getMaterial("ErrorTips")',
    "FlapperButton": 'src/mc/view/farm/toolBar/Tool_Flapper.hx:16 MaterialLib.getMaterial("FlapperButton") as SimpleButton',
    "FloatingWindowBg": 'src/mc/control/MainCommand.hx:815 MaterialLib.getMaterial("FloatingWindowBg")',
    "FloatingWindowBg2": 'src/mc/control/MainCommand.hx:4025 MaterialLib.getMaterial("FloatingWindowBg2")',
    "FlyButton": 'src/mc/view/farm/toolBar/Tool_Fly.hx:16 MaterialLib.getMaterial("FlyButton") as SimpleButton',
    "FlyContent": 'src/mc/view/farm/InsectScene.hx:114 MaterialLib.getMaterial("FlyContent")',
    "FlyDead": 'src/mc/view/farm/InsectScene.hx:343 MaterialLib.getMaterial("FlyDead")',
    "FlyMC": 'src/mc/view/farm/animals/Fly.hx:31 MaterialLib.getMaterial("FlyMC")',
    "FoodTips": 'src/mc/view/farm/land/ProductInfo.hx:122 MaterialLib.getMaterial("FoodTips")',
    "Gaojia": 'src/mc/view/main/window/shop/ShopToolWindow.hx:257 MaterialLib.getMaterial("Gaojia")',
    "GoldBigIcon": 'src/mc/view/common/MaterialProxy.hx:200 setChildObject("GoldBigIcon")（内部走 getMaterial）',
    "Grass": 'src/mc/view/farm/land/GrassCutter.hx:115 lib.getMaterial("Grass")',
    "GrassPointNew": 'src/mc/view/farm/land/GrassCutter.hx:126 lib.getMaterial("GrassPointNew")',
    "HTips1": 'src/mc/view/farm/land/ProductInfo.hx:136 MaterialLib.getMaterial("HTips1")',
    "HTips2": 'src/mc/view/farm/land/ProductInfo.hx:149 MaterialLib.getMaterial("HTips2")',
    "HelpAdd": 'src/mc/view/farm/InsectScene.hx:283 MaterialLib.getMaterial("HelpAdd")',
    "House": 'src/mc/view/farm/land/House.hx:31 lib.getMaterial("House")',
    "HouseIcon1": 'src/mc/view/farm/packBar/PackItem.hx:90 MaterialLib.getMaterial("HouseIcon1")',
    "HouseIcon2": 'src/mc/view/farm/packBar/PackItem.hx:92 MaterialLib.getMaterial("HouseIcon2")',
    "HouseTip": 'src/mc/view/farm/land/HouseTip.hx:19 MaterialLib.getMaterial("HouseTip")',
    "ITips1": 'src/mc/view/farm/land/ProductInfo.hx:131 MaterialLib.getMaterial("ITips1")',
    "Icon_No": 'src/mc/view/farm/ToolBar.hx:281 MaterialLib.getMaterial("Icon_No")',
    "LExpTitle": 'src/mc/view/main/task/LevelAndExperience.hx:32 MaterialLib.getClass("LExpTitle")',
    "LeftButton": 'src/module/Master2.hx:203 MaterialLib.getClass("LeftButton")（LipiUI DecSkin 槽）',
    "MCLogo": 'src/mc/control/ToolCommand.hx:216 MaterialLib.getMaterial("MCLogo")',
    "MaterialLoadError": 'src/mc/view/common/MaterialLoaderProxy.hx:135 MaterialLib.getMaterial("MaterialLoadError")',
    "MaterialLoading": 'src/mc/view/common/MaterialLoaderProxy.hx:55 MaterialLib.getMaterial("MaterialLoading")',
    "Mucao": 'src/mc/view/farm/packBar/SelectWindow.hx:207 MaterialLib.getMaterial("Mucao")',
    "MucaoGoumai": 'src/mc/view/farm/packBar/BuyFoodWindow.hx:126 MaterialLib.getMaterial("MucaoGoumai")',
    "NewIcon": 'src/mc/view/farm/toolBar/Tool_Tools.hx:27 MaterialLib.getMaterial("NewIcon")',
    "NoticeWindowTitle": 'src/mc/view/main/leftInfo/PostWindow.hx:25 MaterialLib.getClass("NoticeWindowTitle")',
    "ProductInfo": 'src/mc/view/farm/animals/HunterInfo.hx:62 MaterialLib.getMaterial("ProductInfo")',
    "ProfileWindowTitle": 'src/mc/view/main/window/profile/ProfileWindow.hx:51 MaterialLib.getClass("ProfileWindowTitle")',
    "ResearchMsgForm": 'src/mc/view/farm/research/ResearchAnimalWin.hx:246 MaterialLib.getMaterial("ResearchMsgForm")',
    "RightButton": 'src/module/Master2.hx:202 MaterialLib.getClass("RightButton")（LipiUI IncSkin 槽）',
    "ScrollBarIcon": 'src/module/Master2.hx:197 MaterialLib.getClass("ScrollBarIcon")（LipiUI BarIcon 槽）',
    "ScrollBarSkin": 'src/module/Master2.hx:198 MaterialLib.getClass("ScrollBarSkin")（LipiUI BarSkin 槽）',
    "ScrollDownSkin": 'src/module/Master2.hx:200 MaterialLib.getClass("ScrollDownSkin")（LipiUI DownSkin 槽）',
    "ScrollUpSkin": 'src/module/Master2.hx:199 MaterialLib.getClass("ScrollUpSkin")（LipiUI UpSkin 槽）',
    "SeedNormalBtnSelectedSkin": 'src/mc/view/main/window/shop/ShopSeedTile.hx:87 MaterialLib.getClass("SeedNormalBtnSelectedSkin")',
    "SellCropWindowTitle": 'src/mc/view/main/window/warehouse/SellCropWindow.hx:71 MaterialLib.getClass("SellCropWindowTitle")',
    "SellCrystalForm": 'src/mc/view/main/window/warehouse/SellCrystalWindow.hx:96→:97 var 赋值间接 getMaterial（round 2 间接形态）',
    "SellCubWindowTitle": 'src/mc/view/main/window/warehouse/SellAllCubWin.hx:56 MaterialLib.getClass("SellCubWindowTitle")',
    "ShengChanButton": 'src/mc/view/farm/toolBar/Tool_ShengChan.hx:17 MaterialLib.getMaterial("ShengChanButton") as SimpleButton',
    "ShopSeedWindowTitle": 'src/mc/view/farm/research/ResearchAnimalWin.hx:78 MaterialLib.getClass("ShopSeedWindowTitle")',
    "ShopWindowTitle": 'src/mc/view/main/window/shop/ShopWindow.hx:60 MaterialLib.getClass("ShopWindowTitle")',
    "ShouHuoAllButton": 'src/mc/view/farm/toolBar/Tool_ShouHuoAll.hx:17 MaterialLib.getMaterial("ShouHuoAllButton") as SimpleButton',
    "SoundIcon": 'src/mc/view/main/window/shop/ShopSeedWindow.hx:433 MaterialLib.getMaterial("SoundIcon")',
    "SoundIcon2": 'src/mc/view/main/window/shop/ShopSeedWindow.hx:463 MaterialLib.getMaterial("SoundIcon2")',
    "SpecialFeedCanEnd": 'src/mc/view/farm/animals/AnimalManager.hx:398 MaterialLib.getMaterial("SpecialFeedCanEnd")',
    "SpecialFeedEnd": 'src/mc/view/farm/animals/AnimalManager.hx:163 MaterialLib.getMaterial("SpecialFeedEnd")',
    "SpecialFeedFlag": 'src/mc/view/farm/animals/AnimalManager.hx:220 MaterialLib.getMaterial("SpecialFeedFlag")',
    "Status_b": 'src/mc/view/main/friend/Friend.hx:303 MaterialLib.getMaterial("Status_b")',
    "Status_g": 'src/mc/view/main/friend/Friend.hx:276 MaterialLib.getMaterial("Status_g")',
    "Status_p": 'src/mc/view/main/friend/Friend.hx:294 MaterialLib.getMaterial("Status_p")',
    "Status_t": 'src/mc/view/main/friend/Friend.hx:267 MaterialLib.getMaterial("Status_t")',
    "StepperBg": 'src/module/Master2.hx:201 MaterialLib.getClass("StepperBg")（LipiUI BgSkin 槽）',
    "TaskWindowTitle": 'src/mc/view/main/task/Task.hx:73 MaterialLib.getClass("TaskWindowTitle")',
    "Tool_5_101": 'src/mc/view/farm/animals/HunterFoodWindow.hx:59 MaterialLib.getMaterial("Tool_5_101")',
    "ToolsButton": 'src/mc/view/farm/toolBar/Tool_Tools.hx:25 MaterialLib.getMaterial("ToolsButton") as SimpleButton',
    "UpdataDenMainBox": 'src/mc/view/farm/research/ResearchWin.hx:710 lib.getMaterial("UpdataDenMainBox")',
    "UpdataDenTile": 'src/mc/view/farm/UpdataDen.hx:95 MaterialLib.getClass("UpdataDenTile")',
    "UpdataDenTool": 'src/mc/view/farm/research/ResearchWin.hx:1156 lib.getMaterial("UpdataDenTool")',
    "WareHouseWindowTitle": 'src/mc/view/main/window/warehouse/WarehouseWindow.hx:50 MaterialLib.getClass("WareHouseWindowTitle")',
    "WarehouseForm2": 'src/mc/view/main/window/warehouse/SellCubWindow.hx:132→:133 var 赋值间接 getMaterial（round 2 间接形态）',
    "WhistleButton": 'src/mc/view/farm/toolBar/Tool_Whistle.hx:16 MaterialLib.getMaterial("WhistleButton") as SimpleButton',
    "WhistleButton2": 'src/mc/view/farm/toolBar/Tool_Whistle2.hx:16 MaterialLib.getMaterial("WhistleButton2") as SimpleButton',
    "WhistleList": 'src/mc/view/main/window/tool/WhistleToolWindow.hx:203 MaterialLib.getMaterial("WhistleList")',
    "WhistleWindowTitle": 'src/mc/view/main/window/tool/WhistleToolWindow.hx:59 MaterialLib.getClass("WhistleWindowTitle")',
    "WindowLine": 'src/mc/view/farm/packBar/BuyFoodWindow.hx:179 MaterialLib.getMaterial("WindowLine")',
    "WorkPoint": 'src/mc/view/farm/animals/Hunter.hx:187 MaterialLib.getMaterial("WorkPoint")',
    "cbSkin": 'src/mc/view/main/window/shop/ShopToolWindow.hx:262 MaterialLib.getClass("cbSkin")（LipiCheckBox defaultSkin 槽）',
    "cbSkin2": 'src/mc/view/main/window/shop/ShopToolWindow.hx:263 MaterialLib.getClass("cbSkin2")（selectedSkin 槽）',
    "monthBeginArrow": 'src/mc/view/main/leftInfo/MyIconBar.hx:360 MaterialLib.getMaterial("monthBeginArrow")',
    "pengPaiZi": 'src/mc/view/farm/DiyScene.hx:739 MaterialLib.getMaterial("pengPaiZi")',
    "researchAnimationBack": 'src/mc/view/farm/DiyScene.hx:676 MaterialLib.getMaterial("researchAnimationBack")',
    "researchAnimationFront": 'src/mc/view/farm/DiyScene.hx:675 MaterialLib.getMaterial("researchAnimationFront")',
    "researchItem": 'src/mc/view/farm/research/ResearchWin.hx:429 lib.getMaterial("researchItem")',
    "researching": 'src/mc/view/farm/research/ResearchWin.hx:1209 lib.getMaterial("researching")',
    "up_jiantou": 'src/mc/view/farm/UpdataDen.hx:337 getClass("up_jiantou") → :348 Type.createInstance(cls, [144, 14])',
    "woPaiZi": 'src/mc/view/farm/DiyScene.hx:736 MaterialLib.getMaterial("woPaiZi")',
}

# 拼名族的消费点引述（每符号同一行）
CITE_TOOL = ('运行时拼名：src/mc/view/main/window/shop/ShopTinWindow.hx:337 '
             'MaterialLib.getMaterial("Tool_"+t+"_"+id)'
             '（Tool_12_*/Tool_2_* 另有 PackItem.hx:142/:145——白名单 Tool_/'
             'Tool_12_/Tool_2_ 三条登记的逐号族）')
CITE_CURSORTOOL = ('运行时拼名：src/mc/view/main/cursor/CursorTool.hx:42-43 '
                   'MaterialLib.getMaterial("CursorTool_"+type+"_"+tId)'
                   '（白名单 CursorTool_ 条登记；条目理由写八件、导出全域实测 11 件，'
                   '本表按导出表全建）')
CITE_FOOD = ('运行时拼名：src/mc/view/common/MaterialProxy.hx:82 setTool2 '
             '"Food"+param1、:161 setTool2x "Food"+param1+"Big"（白名单 Food 条登记）')
CITE_CURSORTOOL2X = ('运行时拼名：src/common/view/cursor/CursorTool.hx:52-59 '
                     'Utils.getMaterial("CursorTool2"+fid)（白名单 CursorTool2 条登记）')
CITE_CURSORTOOL3X = ('运行时拼名：src/common/view/cursor/CursorTool.hx:54/:59 '
                     'Utils.getMaterial("CursorTool3"+(fid-ORGANIC_FERTILIZER_ID))（白名单 CursorTool3 条登记）')
CITE_HUNTER = ('运行时拼名：src/mc/view/farm/land/Pasturelands.hx:176-179 '
               'MaterialLib.getMaterial("Hunter_"+id)（白名单 Hunter_ 条登记的 13 件逐号族）')
CITE_GRASS = ('运行时拼名：src/mc/view/farm/land/GrassCutter.hx:149-154 '
              'lib.getClass("Grass_"+userMCBg) 探测、命中即 getMaterial 同名'
              '（白名单 Grass_ 条：全域唯一导出 Grass_134，非 134 号走 '
              'RSLManager.requestClass 回补支原样）')
CITE_UPGRADE = ('运行时拼名：src/mc/view/farm/AniScene.hx:62 '
                'MaterialLib.getMaterial("Upgrade"+reclaimType)（reclaimType 只取 1/2，'
                'AniScene.hx:55-59 映射；白名单 Upgrade 条登记）')

FAMILY_CITES = {}
for _n in ("Tool_4_40", "Tool_4_3", "Tool_4_18", "Tool_4_72", "Tool_5_102",
           "Tool_7_1", "Tool_7_2", "Tool_7_3", "Tool_7_4", "Tool_7_30",
           "Tool_7_31", "Tool_7_32", "Tool_7_33", "Tool_7_34", "Tool_7_35",
           "Tool_10_11", "Tool_10_12", "Tool_10_15", "Tool_10_16",
           "Tool_12_40", "Tool_12_41", "Tool_12_42", "Tool_12_43", "Tool_2_34"):
    FAMILY_CITES[_n] = CITE_TOOL
for _n in ("CursorTool_4_3", "CursorTool_4_18", "CursorTool_4_72",
           "CursorTool_7_1", "CursorTool_7_2", "CursorTool_7_3", "CursorTool_7_4",
           "CursorTool_7_30", "CursorTool_7_31", "CursorTool_7_32", "CursorTool_7_33"):
    FAMILY_CITES[_n] = CITE_CURSORTOOL
for _n in ("Food1", "Food1Big"):
    FAMILY_CITES[_n] = CITE_FOOD
for _n in ("CursorTool21", "CursorTool22", "CursorTool23", "CursorTool27"):
    FAMILY_CITES[_n] = CITE_CURSORTOOL2X
for _n in ("CursorTool30", "CursorTool31", "CursorTool32", "CursorTool33"):
    FAMILY_CITES[_n] = CITE_CURSORTOOL3X
for _n in ("Hunter_1", "Hunter_2", "Hunter_3", "Hunter_4", "Hunter_5", "Hunter_6",
           "Hunter_7", "Hunter_8", "Hunter_9", "Hunter_10", "Hunter_16",
           "Hunter_17", "Hunter_18"):
    FAMILY_CITES[_n] = CITE_HUNTER
FAMILY_CITES["Grass_134"] = CITE_GRASS
FAMILY_CITES["Upgrade1"] = CITE_UPGRADE
FAMILY_CITES["Upgrade2"] = CITE_UPGRADE

# 多库同导的绑定裁决注（moduleList 先到先得，逐件写进 shim 头）
ADJUDICATIONS = {
    "GoldBigIcon": "多库同导（task_v_1 亦导）：按 mc_main.php moduleList 先到绑 farmui1_v_42。",
    "ITips1": "多库同导（commonui_v_12 亦导）：moduleList 先到绑 farmui1_v_42。",
    "ErrorTips": "多库同导（wild_ui_v_10 亦导）：moduleList 先到绑 farmui1_v_42。",
    "CursorShouHuoAll": "多库同导（wild_ui_v_10 亦导，其帧脚本登记行 CursorShouHuoAll#1 随之休眠——"
        "原版同样解析不到 wild 副本）：moduleList 先到绑 commonui_v_12。",
    "RightButton": "多库同导（wild_ui_scene_v_6/wild_ui_tools_v_3 亦导）：消费链是 Master2 LipiUI "
        "皮肤槽（farmui1_v_42 材料），绑 farmui1_v_42。",
    "LeftButton": "多库同导（wild_ui_scene_v_6/wild_ui_tools_v_3 亦导）：同 RightButton 绑 farmui1_v_42。",
}

# 消费者 cast 钉死的按钮符号（probed kind 必须一致——防探针/tag 误判带错基类）
EXPECTED_BUTTONS = {
    "BBButton", "ButtonSeed", "ButtonTheft", "Cursor", "FlapperButton",
    "FlyButton", "ShengChanButton", "DonateButton", "ToolsButton",
    "ShouHuoAllButton", "WhistleButton", "WhistleButton2",
    "RightButton", "LeftButton",
}

# 白名单条目名（门 hygiene：这些名字出现同名类即「陈旧登记」红——
# 生成的类名全带号/大写改键，永不与之相撞；此处只做防御性断言）
WHITELIST_EXACT = {
    "task", "FDog", "com.qzone.ui", "module.Main", "Animal_", "Product",
    "Hunter_", "Grass_", "Tool_", "Tool_12_", "Tool_2_", "Upgrade",
    "Sound_1_", "Sound_2_", "cusor_tanabata", "Dog", "FishFood_",
    "CursorTool2", "CursorTool3", "Cursor_FishFood_", "CursorTool_", "Seed",
    "Food", "Wild_Animal_", "WildMaoPaoFlag", "WildPowerBar2",
    "Wild_Animal_Num_txt", "Wild_Animal_Back_txt", "FightFlag",
}


def load_exports():
    """probe 全库导出表 → {lib: {symbol: (kind, charId)}}。"""
    exports = {}
    for lib, rel in LIBS.items():
        path = os.path.join(LEGACY, rel)
        if not os.path.exists(path):
            raise SystemExit("FATAL: 库文件不存在 %s（%s）" % (lib, path))
        raw = open(path, "rb").read()
        body = raw[:8] + zlib.decompress(raw[8:]) if raw[:1] == b"C" else raw
        kinds, names = probe.walk(body)
        table = {}
        for name, cid in names.items():
            code = kinds.get(cid)
            if code == probe.TAG_SPRITE:
                kind = "sprite"
            elif code in probe.TAG_BUTTON:
                kind = "button"
            elif code in probe.TAG_BITMAP:
                kind = "bitmap"
            else:
                raise SystemExit("FATAL: %s 的 %s 定义 tag 不可判定（char#%d tag %s）"
                                 % (lib, name, cid, code))
            table[name] = (kind, cid)
        exports[lib] = table
    return exports


def bindings_table(exports):
    """(符号, 库, cite, adjudication) 全表——绑定库 = moduleList 序先到
    先得（与原版 MaterialLib.searchClass 的 _materialArray 首中语义同形；
    LIBS dict 序即检索序）。断言每符号至少一个宿主。"""
    table = []
    for sym in sorted(set(GATE_WORKLIST) | set(FAMILY_WORKLIST)):
        lib = None
        for cand in LIBS:
            if sym in exports[cand]:
                lib = cand
                break
        if lib is None:
            raise SystemExit("FATAL: %s 在全部候选库均无导出" % sym)
        cite = FAMILY_CITES.get(sym) or C[sym]
        table.append((sym, lib, cite, ADJUDICATIONS.get(sym, "")))
    return table


def haxe_name(symbol):
    """符号名 → Haxe 类名：小写首字母仅首字母大写（canPickIcon 先例）。"""
    return symbol[0].upper() + symbol[1:]


def haxe_package(symbol):
    return "mcSym" if symbol in COLLISIONS else None


def native_key(symbol):
    if symbol in COLLISIONS or haxe_name(symbol) != symbol:
        return symbol
    return None


def class_path(symbol):
    pkg = haxe_package(symbol)
    name = haxe_name(symbol)
    return (pkg + "." + name) if pkg else name


def file_relpath(symbol):
    pkg = haxe_package(symbol)
    name = haxe_name(symbol)
    return os.path.join("src", *( [pkg] if pkg else [] ), name + ".hx")


def _is_cjk(ch):
    return ord(ch) > 0x2E7F


# 断行机会：CJK 字/中文标点/空格之后（ASCII 词内不折；FDog 头注同款观感）
_BREAK_AFTER = set(" （）、：；。，")


def wrap_comment(text, width=74, indent=""):
    """注释折行：CJK 记宽 2、ASCII 记宽 1，断点只落在 CJK/标点/空格后。"""
    s = text.replace("\n", " ")
    lines = []
    while True:
        w = 0
        i = 0
        while i < len(s):
            cw = 2 if _is_cjk(s[i]) else 1
            if w + cw > width:
                break
            w += cw
            i += 1
        if i >= len(s):
            lines.append(s)
            break
        j = i
        while j > 0 and not (_is_cjk(s[j - 1]) or s[j - 1] in _BREAK_AFTER):
            j -= 1
        if j == 0:  # 单个超宽 ASCII 记号（路径一类），硬折
            j = i if i > 0 else 1
        lines.append(s[:j].rstrip())
        s = s[j:].lstrip()
    pad = (indent + "// ") if indent else "// "
    return "\n".join(pad + ln for ln in lines)


TAG_NAMES = {"sprite": "DefineSprite 剪辑符号", "button": "DefineButton2 按钮符号",
             "bitmap": "DefineBits 位图符号"}
KIND_BASE = {"sprite": ("MovieClip", "bind"), "button": ("SimpleButton", "bindButton"),
             "bitmap": ("BitmapData", "bindBitmap")}


def shim_source(symbol, lib, kind, cid, cite, adjudication):
    name = haxe_name(symbol)
    pkg = haxe_package(symbol)
    base, bindfn = KIND_BASE[kind]
    notes = []
    notes.append("%s —— %s.swf 的 SymbolClass 导出符号（char#%d，%s%s）。" % (
        symbol, lib, cid, TAG_NAMES[kind],
        "：AnimateButtonSymbol.__constructor 往实例写四态，基类 SimpleButton、"
        "走 bindButton（#9；MovieClip 基类在 js 上炸 set_downState）" if kind == "button"
        else "，像素直拷路径（VipIcon 同款纯符号绑定）" if kind == "bitmap"
        else "，纯符号绑定（CanPickIcon 先例）"))
    notes.append("消费点 " + cite + "（issue #305 普查枚举）。")
    if adjudication:
        notes.append(adjudication)
    notes.append(
        "MaterialLib.searchClass → ApplicationDomain.hasDefinition → "
        "Type.resolveClass 只看编译期类表：shim 缺席即恒 null、素材静默空白"
        "（issue #289 故障形态本体）。原版 Loader 装载 swf 即注册符号类；"
        "移植版类编译期注册，素材库由 SymbolClass.%s 按需拉起（帧脚本/九宫格"
        "补偿随 attach 漏斗自动挂，见该 shim 头注）。" % bindfn)
    if symbol in COLLISIONS:
        notes.append(
            "PORT-NOTE: 类落 mcSym 包而非 root——test/ 树已有同名假面类"
            "（test/%s.hx，eval 单测素材假面），root 包模块路径撞名"
            "（scan_module_paths 跨树重复模块路径门）；@:native(\"%s\") 把 js "
            "运行时注册键改回原符号名，反射调用点一字不动（CanPickIcon 改键 + "
            "wild.com.shell 大写包段钉名先例）。" % (name, symbol))
    elif native_key(symbol):
        notes.append(
            "PORT-NOTE: 原符号名小写开头（%s）——Haxe 跨模块引用小写类是编译错，"
            "等价物：类名首字母大写 %s，@:native(\"%s\") 把 js 运行时注册键改回原符号名"
            "（canPickIcon→CanPickIcon 先例；eval 单测不解析显示符号、cpp/android 门"
            "只编译不跑场景，均不受影响）。" % (symbol, name, symbol))
    if kind == "bitmap":
        notes.append(
            "位图类签名照消费点实参（[144, 14]）作宽高缺省参——原 swf 无脚本类，"
            "Flash 的 new 无视传入宽高、以图像天然像素为准；底传 0 全透明，"
            "像素由 bindBitmap 从库图 copyPixels。")
    head = "package %s;\n\n" % pkg if pkg else "package;\n\n"
    head += "import openfl.display.%s;\nimport shim.SymbolClass;\n\n" % base
    head += wrap_comment(" ".join(notes)) + "\n"
    head += "// 机械生成：tools/gen_pasture_symbol_shims.py（issue #305）——勿手改。\n"
    native = '@:native("%s")\n' % symbol if native_key(symbol) else ""
    if kind == "bitmap":
        body = (
            "@:keep\nclass %s extends BitmapData {\n"
            "\tpublic function new(param1:Int = 144, param2:Int = 14) {\n"
            "\t\tsuper(param1, param2, true, 0);\n"
            "\t\tSymbolClass.bindBitmap(this, \"%s\", \"%s\");\n"
            "\t}\n}\n" % (name, lib, symbol))
    else:
        body = (
            "@:keep\nclass %s extends %s {\n"
            "\tpublic function new() {\n"
            "\t\tsuper();\n"
            "\t\tSymbolClass.%s(this, \"%s\", \"%s\");\n"
            "\t}\n}\n" % (name, base, bindfn, lib, symbol))
    return head + native + body


LIB_SOURCES = {
    "farmui1_v_42": "mc_main.php moduleList", "farmui2_v_44": "mc_main.php moduleList",
    "commonui_v_12": "mc_main.php moduleList", "wild_ui_v_10": "mc_main.php moduleList",
    "title_v_7": "mc_main.php moduleList", "task_v_1": "mc_main.php moduleList2",
    "upgrade_v_1": "mc_main.php moduleList2", "intel_134": "mc_main.php moduleList2",
}
LIB_SOURCES.update({("h_%d" % n): "mc_main.php moduleList2 hunter/" for n in
                    (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 16, 17, 18)})
LIB_SOURCES["updataDen_v_7"] = "研究窗按需加载链（ResearchWin/UpdataDen）"
LIB_SOURCES["Fertilizer_v_7"] = "farm 侧工具库（common CursorTool 消费链）"


def dce_chunk(table):
    groups = []
    by_lib = {}
    for sym, lib, _cite, _adj in table:
        by_lib.setdefault(lib, []).append(class_path(sym))
    for lib in LIBS:
        if lib not in by_lib:
            continue
        paths = by_lib[lib]
        groups.append("\t\t\t\t// ==== %s（%s，%s，%s） ====" % (
            lib, LIBS[lib], len(paths), LIB_SOURCES[lib]))
        for i in range(0, len(paths), 4):
            groups.append("\t\t\t\t" + ", ".join(paths[i:i + 4]) + ",")
    anchor_note = (
        "\t\t\t\t// ==== 既有类补锚（src/MaoPaoFlag.hx、src/Navigate.hx——"
        "farmui_full_v_40 绑定，#58/#9 期产物；门 noAnchor 两笔收口。"
        "farmui1_v_42/commonui_v_12 亦导同名符号（probe 实测），@:native 注册键"
        "全局唯一一类不可两库——mc 侧拿到 farm 素材是既有撞名现状，同 task_v_1/"
        "task_v_2 撞名一族，裁决归续单） ====")
    groups.append(anchor_note)
    groups.append("\t\t\t\tMaoPaoFlag, Navigate,")
    body = "\n".join(groups)
    src = """package shim;

// 牧场符号 shim 族 dce 锚块（issue #305，tools/gen_pasture_symbol_shims.py
// 整体重写——勿手改）：mc/wild 反射字面量普查产物 176 个素材 shim
//（门 noClass 115 独立符号 + 白名单登记逐号族 61）+ 2 笔既有类补锚
//（MaoPaoFlag/Navigate——src/ 既有 farmui_full_v_40 绑定类，此前缺锚，
// -dce full 下零编译期引用不进产物、反射恒 null）。锚机制与
// SymbolClass.dceAnchor / DceAnchorDogs 同形：本块 entries() 的返回值被
// bindAny 合并循环消费（启动链必达），锚数组字面量在「被调用的方法体」里
// 才进 -dce full 产物；族内 shim 各自 @:keep 保命。eval 是「无资源」环境，
// 整类按同款条件编译排除。不并进 SymbolClass.dceAnchor 单数组——#215
// 巨型 TU 防洪（种子/狗族锚独立分块先例）。
#if !eval
class DceAnchorPasture {

\tprivate static var anchor:Array<Class<Dynamic>>;

\tpublic static function entries():Array<Class<Dynamic>> {
\t\tif (anchor == null) {
\t\t\tanchor = [
%s
\t\t\t];
\t\t}
\t\treturn anchor;
\t}
}
#end
""" % body
    return src


WIRE_NEEDLE = "\t\t\t\tDceAnchorDogs.entries()\n\t\t\t]) {"
WIRE_NEW = (
    "\t\t\t\tDceAnchorDogs.entries(),\n"
    "\t\t\t\t// #305 牧场符号 shim 族（机械生成 178 条：mc/wild 反射字面量"
    "普查全量——独立符号 115 + 白名单逐号族 61 + MaoPaoFlag/Navigate 补锚，"
    "见该块头注）\n"
    "\t\t\t\tDceAnchorPasture.entries()\n\t\t\t]) {")


def wire_symbolclass():
    path = "src/shim/SymbolClass.hx"
    src = open(path, encoding="utf-8").read()
    if "DceAnchorPasture.entries()" in src:
        return "wired（已接线，跳过）"
    if WIRE_NEEDLE not in src:
        raise SystemExit("FATAL: SymbolClass.hx 接线锚点找不到（合并循环尾部改过？）")
    src = src.replace(WIRE_NEEDLE, WIRE_NEW, 1)
    open(path, "w", encoding="utf-8").write(src)
    return "wired"


def main():
    os.chdir(os.path.join(HERE, ".."))
    exports = load_exports()
    table = bindings_table(exports)

    work = set(GATE_WORKLIST) | set(FAMILY_WORKLIST)
    have = set(sym for sym, _lib, _c, _a in table)
    missing = work - have
    extra = have - work
    if missing:
        raise SystemExit("FATAL: 门工作单覆盖不全，缺：%s" % sorted(missing))
    if extra:
        raise SystemExit("FATAL: 表有工作单外条目：%s" % sorted(extra))
    if len(table) != 176:
        raise SystemExit("FATAL: 表规模 %d ≠ 176（115+61）" % len(table))

    # 防御：生成的类名不撞白名单条目名（撞上即 hygiene 陈旧登记红）
    for sym, _lib, _c, _a in table:
        if class_path(sym) in WHITELIST_EXACT:
            raise SystemExit("FATAL: %s 与白名单条目同名（hygiene 会红）" % sym)

    for sym, lib, cite, adjudication in table:
        kind, cid = exports[lib][sym]
        if sym in EXPECTED_BUTTONS and kind != "button":
            raise SystemExit("FATAL: %s 消费者 cast SimpleButton 但 tag 是 %s" % (sym, kind))
        if kind == "bitmap" and sym != "up_jiantou":
            raise SystemExit("FATAL: %s 是位图但 shim 模板宽高缺省只对 up_jiantou 核实过" % sym)
        if sym == "up_jiantou" and kind != "bitmap":
            raise SystemExit("FATAL: up_jiantou 应是位图符号（消费点 [144,14] 构造）")
        path = file_relpath(sym)
        content = shim_source(sym, lib, kind, cid, cite, adjudication)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, "w", encoding="utf-8").write(content)

    open("src/shim/DceAnchorPasture.hx", "w", encoding="utf-8").write(dce_chunk(table))
    wire_state = wire_symbolclass()

    counts = {}
    for sym, lib, _c, _a in table:
        counts[lib] = counts.get(lib, 0) + 1
    kinds = {}
    for sym, lib, _c, _a in table:
        k = exports[lib][sym][0]
        kinds[k] = kinds.get(k, 0) + 1
    print("符号 shim %d 个（sprite %d / button %d / bitmap %d）：" % (
        len(table), kinds.get("sprite", 0), kinds.get("button", 0), kinds.get("bitmap", 0)))
    for lib in LIBS:
        if lib in counts:
            print("  %-14s %d" % (lib, counts[lib]))
    mc = sum(1 for sym, _lib, _c, _a in table if haxe_package(sym))
    nat = sum(1 for sym, _lib, _c, _a in table if native_key(sym))
    print("mcSym 撞名避让 %d 个（@:native 改键共 %d）" % (mc, nat))
    print("DceAnchorPasture.hx：178 锚（176 shim + MaoPaoFlag/Navigate）")
    print("SymbolClass.hx：%s" % wire_state)


if __name__ == "__main__":
    main()
