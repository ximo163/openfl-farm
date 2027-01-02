package shim;

import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 反射符号覆盖机器门（issue #289：领奖窗经验/金币图标空白 + 同族补齐）。
 *
 * 【被钉的故障形态】真机完成任务领奖窗（TaskOverWindow）里两个「100」上方
 * 的经验/金币图标空白，根因链（issue #289 已核实，可直接采信）：
 * - MaterialProxy.setContent 对 eType "7" 走 setExp →
 *   setChildObjectByMaterialName("ExpIcon")，对 "6" 走 setGold →
 *   setChildObjectByMaterialName("GoldCardsGame")
 *   （legacy/decompiled/main3_v_221/scripts/common/view/MaterialProxy.as:234-238、
 *   :291-295 = src/common/view/MaterialProxy.hx:200-201、:258-259）；
 * - setChildObjectByMaterialName → Utils.getMaterial →
 *   ResourceManager.getClassInstance → ApplicationDomain.hasDefinition/
 *   getDefinition，openfl 9.5.2 的实现就是 Type.resolveClass(name)
 *   （openfl src/openfl/system/ApplicationDomain.hx:93-112）——只看编译期
 *   类表；
 * - 仓内没有名为 ExpIcon/GoldCardsGame 的 Haxe 符号 shim 类 → resolveClass
 *   恒 null → getMaterial null → setChildObject(null) 在 null 门直接 return
 *   → MaterialProxy 宽 0 → TaskOverWindow 的 50/_loc6_.width 得 Infinity，
 *   图标位置空白。同病：PostWindow.hx:65 的 getClass("PostWindowBG")（系统
 *   公告窗背景必然空白）。
 *
 * 【门的设计】（// issue #289【要做什么】4；changed for #305 扫描面扩到
 * src/ 全树含 mc/wild）扫 src/ 全部 .hx，抽出传给 getMaterial/getClass/
 * getClassInstance/setChildObjectByMaterialName/setMaterialByName/
 * setChildObject 的字符串字面量（这六个名字是农场侧 ApplicationDomain
 * 反射链的全部入口；牧场 MaterialLib 注册表路径的解析终点同是
 * ApplicationDomain→Type.resolveClass，openfl 侧不分链——见下方
 * SCAN_METHODS 注释），断言每个字面量满足其一：
 * (a) 有同名类（src/ 下按点转斜杠的文件路径存在，或有类用 @:native("字面量")
 *     改回注册键——canPickIcon/task1 小写符号名与 Update.bigPanel 点号符号名
 *     都靠 @:native，先例 src/CanPickIcon.hx、src/UpdateBigPanel.hx）且该类的
 *     Haxe 类路径在 dceAnchor 锚里（src/shim/SymbolClass.hx 的 dceAnchor 表 +
 *     src/shim/DceAnchor*.hx 分块——零编译期引用的 @:keep shim 不进产物，
 *     反射照样拿 null，机制见 SymbolClass.hx:65-72 头注）；
 * (b) 在本测试的 WHITELIST 里，每条带理由（拼接前缀误报 / 库未入库 / 编译期
 *     直引可达 / #305 新增的逐号 shim 覆盖·规模守卫续单登记·宿主桥留白·
 *     裁决管线缺口——「牧场注册表路径出 scope」理由类随 #305 门扩面作废，
 *     该路本质是同一反射通道）。
 *
 * 【为什么文件文本扫描而非反射】dceAnchor 是 #if !eval（SymbolClass.hx:75-77），
 * 且 shim 在 eval 上编译期零引用不进类型表（SeedMaterialLibrariesTest.hx:46-50
 * 同款论证），Type.resolveClass 在 eval 探不到任何符号 shim——只能照
 * StartupModuleLibrariesTest/SeedMaterialLibrariesTest 的文件扫描先例读文件钉。
 * 扫描器是注释/字符串感知的状态机（stripComments）：shim 类头注释里大量
 * 「经 Utils.getMaterial("X") 反射构造」的引述（src/ToolHoe.hx 等全族）与
 * PastureFrameScriptRegistry.hx 行注里的 getMaterial("Animal_"+…) 出处说明，
 * 不剥注释会把它们误当调用点。
 *
 * 【飞机符号的考证（#289 曾白名单三笔，changed for #302 随入库摘除）】
 *（write-tests 阶段已做，// issue #289【要做什么】3 的「库未入库」分支）：
 * plane_v_0.swf 的
 * SymbolClass 导出表同时含 PlaneAnimation=char#308、PlaneWindow=char#228、
 * LandCropEffect=char#6（php tools/dump_swf.php
 * legacy/deploy/QFarmFlash/source/core/module/ui/plane_v_0.swf 实测）；
 * 该 swf 经 secondList 键 "plane" 按需加载（FarmLandController.as:438
 * requestClass("PlaneWindow",…,getSecondUrl("plane"))，配置出处
 * legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_addon.php:289
 * {"id":"plane","src":"module/ui/plane_v_0.swf"}），但 libraries.xml 与
 * assets/legacy-assets.txt 均无 plane 行（grep 零命中，2026-12-21）——#289 按
 * issue 分流「库未入库」暂白名单登记；changed for #302：库经 #302 整链接入
 *（清单行 + libraries.xml + 三符号 shim + dceAnchor + 帧脚本登记，机器门
 * PlaneMaterialLibrariesTest），三笔白名单随之摘除（见下方 WHITELIST 注）。
 * 三符号在库未入库时的 null 分支行为（onPlaneLoaded reloadAllLands 早退 /
 * playLandEffect 静默 return / onPlaneLoaded 整体 return）本就是原版
 * 「类取不到」的等价路径，调用点逐字照译不改。
 *
 * 【#305 门扩面到 mc/wild 树（changed for #305）】// issue #305 两半结构：
 * 原扫描面排除 src/mc/src/wild（// issue #289 范围），follow-up #287/#296
 * 普查出的缺口全长在被门圈外的树上。本单把 scanAllLiterals 的扫描面扩到
 * 全 src 树（includeMcWild 参数删除——nativeMap 本就全树扫描，只有字面量
 * 扫描面要扩），扩后 2026-12-23 全量实测 276 个不重复字面量（扩前 farm
 * 侧 137 + mc/wild 新增 182 − 跨树同名 43）。
 *
 * 【扩面枚举与逐字面量分流（#305 write-tests 普查产物，全量枚举表 = 主门
 * 失败报告本体）】mc/wild 新增 182 个字面量的归属考证（符号→swf 导出表
 * 逐库 php tools/dump_swf.php 实测，2026-12-23 全量 1235+2 件）：
 * - 56 个已 COVERED（既往批次的 shim+锚在 mc/wild 同样生效——如牧场
 *   窗件/ButtonFarm 族、Update.* 五件（#300 落的 denShedPanel/
 *   denShedRender 在内）、wild.com.Shell.WildShell）；
 * - 约 95 个「已入库库导出的独立符号」无 shim——门扩后必红主体，
 *   implement 逐个补 shim + dceAnchor（量大可生成，对照
 *   tools/gen_seed_shims.py/gen_crop_stage_shims.py 先例）。库归属
 *   （导出实测）：farmui1_v_42 44 件、farmui2_v_44 24 件、title_v_7
 *   18 件、commonui_v_12 10 件、updataDen_v_7 4 件（研究窗族
 *   UpdataDenMainBox/UpdataDenTool/researchItem/researching——
 *   注意 v_4 也导出同名但是不入库死副本，绑定必须指 v_7）、
 *   task_v_1 1 件（TaskWindowTitle），跨库同名件（ITips1/
 *   CursorShouHuoAll/Grass/DragArea/ErrorTips/MaterialLoading/
 *   MaterialLoadError/GoldBigIcon/Icon_No/Tool_5_101）由 implement
 *   按消费链定绑定库；MaoPaoFlag/Navigate 两个有类无锚补锚。
 *   LipiUI 皮肤七件（ScrollBarIcon/ScrollBarSkin/ScrollUpSkin/
 *   ScrollDownSkin/StepperBg/RightButton/LeftButton，
 *   Master2.hx:197-203 经 MaterialLib.getClass 取——原「牧场注册表
 *   路径出 scope」白名单七笔全部摘除（见 WHITELIST 注））：
 *   farmui1_v_42 导出全部七件（dump_swf.php 实测），与同库同通道已
 *   解析的 WindowBg/CloseButton（src/WindowBg.hx、src/CloseButton.hx）
 *   同款补 shim+锚——RightButton/LeftButton 另被 wild_ui_scene_v_6/
 *   wild_ui_tools_v_3 导出，绑 farmui1_v_42（Master2 LipiUI 皮肤
 *   消费链的材料库）。
 *   注意 root 包 test 假面撞名（scan_module_paths 跨树重复模块路径
 *   门）：Animalnfo/ErrorTips/HelpAdd/HouseIcon1/HouseIcon2/
 *   ProductInfo/Grass/GrassPointNew/DataLoading/LExpTitle/
 *   Tool_5_101 在 test/ 有同名假面，implement 的产品 shim 不能落
 *   root 包同名文件——走非 root 包路径 + @:native 改键（对照
 *   wild.com.shell.WildShell 大写包段钉名先例）。
 * - 前缀拼接族白名单登记（// issue #305 分流 2「运行时前缀族」，
 *   拼名实证逐条写在 WHITELIST 条目里）：Hunter_/Grass_/Tool_/Tool_12_/
 *   Tool_2_/Upgrade 六笔按「逐号 shim」支（implement 配套，导出全域
 *   逐号实测）；Animal_/Product 两笔按规模守卫（// issue #305 边界）
 *   登记「逐号族补齐归续单」——Animal_<type>_<d> 全域 1782 个导出
 *   符号（297 种动物 × a<t>_0/a<t>_1 两档 swf——_0 档导
 *   Animal_<t>_1/_2、_1 档导 _3…_6，dump_swf.php 逐库实测）、Product<id> 全域 292 个（product
 *   目录 293 件 swf 中 292 件导出同名符号），远超本单预算，枚举与
 *   考证已在本注释与条目理由钉死。
 * - 裁决缺口/死链白名单登记：Sound_1_/Sound_2_（#86 R12 裁决的
 *   DefineSound 本地化管线缺口，shim 无内容可绑）、cusor_tanabata
 *   （符号实体在部署包不存在——全 1235 件 mc 素材 swf 零导出，
 *   Master2 swf.xml 的 cusor_tanabata 项只进 fla 库不进 swf 导出表，
 *   原版同包同缺）、task 既有条目理由改写（扩面后同条目吸收牧场
 *   TaskLayer.hx:104 命中，task_v_1 与 farm 侧 task_v_2 同导 task1-
 *   task9 撞名——撞名裁决归续单，见条目理由）。
 * - wild 树五独立符号 + 一前缀（FightFlag/WildPowerBar2/WildMaoPaoFlag/
 *   Wild_Animal_Back_txt/Wild_Animal_Num_txt/Wild_Animal_）白名单登记：
 *   调查项 A 结论（// issue #305）——wild 壳消费通道是 _API.getMaterial
 *   （IBeastAPI），BeastAPI.getMaterial 空体（return null）是 #247 编译
 *   契约落地的现状；原版 BeastAPI.as:405-408 的 getMaterial 本是
 *   Utils.getMaterial 一行桥，空体属「wild 宿主桥未接入」的固有留白
 *   而非符号 shim 缺口——符号 shim 建了也到不了消费方，宿主桥接入
 *   （留白收口）归续单。
 * - 调查项 B 结论（// issue #305）：Master2.hx:343-353 houseDataChange
 *   的 GetCropID.getSwfUrl() + "main/plan.swf" 纯 Loader 装载链——
 *   部署包不存在 main/plan.swf（find 全树零命中，2026-12-23；nearest
 *   是农场侧 module/ui/plane_v_0.swf 非同物），「生产素材恒在」注释对
 *   移植不成立的事实结论是素材本就缺席：原版部署态该链同样 404，
 *   移植版 Loader 走本地库映射拿不到库是等价落空，不入库、不 shim，
 *   无扫描命中（plan.swf 链无 getMaterial/getClass 字面量直调）——
 *   纯 Loader 链的机器门归另一类（StartupModuleLibrariesTest 系），
 *   与本门无交集。
 *
 * 【#305 write-tests 阶段预期红】（// issue #305 完成标准）：扩面后
 * mc/wild 无 shim 无白名单的独立符号全量报红（约 95 笔含 LipiUI 七件，
 * 白名单只吸收前缀族/裁决缺口/wild 留白），implement 逐个分流到转绿。
 * 失败报告全量枚举（不截断）——这张表即 issue 要的普查产物。
 *
 * 【间接形态普查（#305 review-tests round 2 驳回点，2026-12-23 全量实
 * 测枚举）】直调扫描器只认 getMaterial("字面量")——issue 点名的
 * WarehouseForm2（SellCubWindow.hx:132 var _loc1_ 赋值 → :133 间接传入）
 * 与 SellCrystalForm（SellCrystalWindow.hx:96→:97）用「字面量赋变量再
 * 间接传入」形态，不产生任何命中穿透门。扫描器扩 scanIndirectLiterals
 *（机制与近似边界见该函数节注）后全量浮出 20 个间接命中（空串哨兵
 * 已滤除）——6 个与既有直调命中同字面量、14 个纯间接新增：
 * - 真实符号缺口（write-tests 必红新增，implement 补 shim+锚）：
 *   WarehouseForm2（commonui_v_12 导出实测 char 级唯一宿主，已入库）、
 *   SellCrystalForm（wild_ui_v_10 导出实测，已入库——注意宿主不在
 *   commonui_v_12，与 WarehouseForm 族不同库）。
 * - 已有 shim+锚自动过门（间接命中浮出即转绿，验证扫描机制本身）：
 *   GoldIcon/QB/RPIcon（farm MoneyIcon.hx:51-53 赋值——farmui1_v_42 与
 *   farmui_full_v_40 双库同导）、HarvestPlusB（HarvestAnimationPlus.hx:63）、
 *   WarehouseForm（SellCropWindow.hx:138——commonui_v_12 与 farmui_full_v_40
 *   双库同导）、RPIcon 在 mc MoneyIcon.hx:63 本就有行内直调命中，间接命中补的是 farm MoneyIcon.hx:53 的 var _loc4_ 赋值链。
 * - 前缀拼名族白名单登记（拼名实证 + 全域导出考证逐条在 WHITELIST 条目）：
 *   Dog/FishFood_/Cursor_FishFood_（逐号 shim 已有覆盖）；CursorTool2/
 *   CursorTool3（farm 侧，实体 CursorTool21-23/27/30-33 在 Fertilizer_v_7，
 *   逐号 shim 归 implement）；CursorTool_/Food（mc 侧，实体 CursorTool_7_*
 *   八件在 farmui2_v_44、Food1/Food1Big 两件同库，逐号 shim 归 implement）；
 *   Seed（实体 Seed<num> 全 6290 件 module swf 导出零命中——部署包不存在，
 *   原版同缺，cusor_tanabata 同款登记）。Animal_/Sound_1_/Sound_2_/
 *   DogFood/DogFoodNull 等 6 个间接命中与既有直调命中同字面量，条目不变
 *   （Sound_1_ 条理由修正：:759 实为 getClass——round 2 次要驳回点）。
 * - 反例确认不误报：MaterialProxy.hx:214 setCard 的 `var _loc1_:String =
 *   ""` 空串哨兵（Settings.getCardName 运行时值随后覆写）被空串滤除，
 *   不产生命中。
 * 扩后实测规模：直调 276 + 纯间接新增 14 = 合并去重后总量 290（另 6 个
 * 间接命中与直调重名不计增量），哨兵补 WarehouseForm2/SellCrystalForm
 * 两笔钉间接通道。
 */
class SymbolShimCoverageTest {
	// 农场侧 ApplicationDomain 反射链的入口方法名（// issue #289【要做什么】4
	// 原文列举）。解析终点都是 Type.resolveClass（只看编译期类表）：
	// Utils.getMaterial/getClass → ResourceManager.getClassInstance/getClass
	//（src/common/misc/Utils.hx:47、:157 → src/com/qzone/qfa/managers/
	// ResourceManager.hx:120、:253）→ ApplicationDomain（openfl 即
	// Type.resolveClass）；RSLManager.getMaterial/getClass 同终点
	//（src/com/qzone/corelib/net/RSLManager.hx:41、:57）；
	// MaterialProxy.setChildObjectByMaterialName/setMaterialByName 内部调
	// Utils.getMaterial（MaterialProxy.hx:304、:471）；setChildObject 形参是
	// DisplayObject 不收字符串字面量，留在词表是防未来误用（issue 原文同款）。
	// 不按接收者过滤：MaterialLib 注册表路径（牧场）等命中由白名单带理由吸收，
	// 扫宽拦窄比扫窄漏报安全（门的目的就是「不许再漏」）。
	static final SCAN_METHODS:Array<String> = [
		"getMaterial", "getClass", "getClassInstance",
		"setChildObjectByMaterialName", "setMaterialByName", "setChildObject"
	];

	// 白名单（// issue #289【要做什么】4(b)：每条必须带理由）。机器门只认
	// 「当前过不了规则 (a)」的条目——规则 (a) 转绿的条目是陈旧登记， hygiene
	// 用例报红提示摘除。
	static final WHITELIST:Array<{name:String, reason:String}> = [
		{
			// changed for #305: 理由扩写——门扩面后本条目同时吸收牧场命中
			//（mc/view/main/TaskLayer.hx:104 的 MaterialLib.getMaterial(
			// "task"+taskId)），原理由只述农场侧，补牧场侧的撞名现状
			name: "task",
			reason: "拼接前缀误报（// issue #289 点名）：WelcomeTaskWindow.hx:139/:197 的 "
				+ "Utils.getMaterial(\"task\" + id) 是运行时拼名，逐号符号 task1-task11 各有 "
				+ "@:native 小写名 shim（src/Task1.hx…Task11.hx）且全部在 dceAnchor（SymbolClass.hx "
				+ "#21 tasks 片分组），农场侧反射名实体有覆盖。changed for #305：门扩面后同字面量 "
				+ "吸收牧场侧命中——TaskLayer.hx:104 的 MaterialLib.getMaterial(\"task\"+taskId) "
				+ "消费的是 task_v_1.swf 导出的 task1-task9（#249 入库；mc 素材导出表 2026-12-23 "
				+ "dump_swf.php 实测 task1…task9 在 mc/main/task_v_1.swf），与 farm 侧 task_v_2 的 "
				+ "task1-task11 同号撞名：@:native 注册键全局唯一，两库符号无法同时有 shim，"
				+ "现状牧场侧解析到的是 farm 侧 shim（错库素材）。撞名裁决（分离注册通道或让位）"
				+ "归续单，本条理由即登记；农场侧覆盖声明不受影响"
		},
		// changed for #301: 理由从「拼接前缀误报」升级为逐号核实结论——issue 完成
		// 标准 3 要求理由与核实结果一致：29 号 58 件 swf 全部在部署包（走逐号入库
		// +shim+dceAnchor 支不登记 deviations），并修正原理由的失实引述
		//（MaterialProxy.hx:156 是赋值不产生扫描命中，该支反射名是 :157 的 "Dog"+id）
		{
			name: "FDog",
			reason: "拼接前缀误报 + 逐号核实结论（// issue #289 点名，#301 write-tests "
				+ "核实）：扫描唯一命中是 DogRender.hx:62 的 RSLManager.getMaterial(\"FDog\" + "
				+ "this._id) 运行时拼名——前缀本身不是类名、永不进编译表，规则 (a) 对该前缀永不"
				+ "转绿，条目永不陈旧（MaterialProxy.hx:156 的 \"FDog\"+currentId 是赋值不是"
				+ "扫描方法直调，不产生命中；该支真正的反射名是 :157 的 \"Dog\"+id）。"
				+ "逐号核实（nc_data.php:7525-7559 dog_info 29 条，asset 表解出的 58 件 "
				+ "b/s 档 swf 全部在部署包 module/ui/dogs/，dump_swf.php 实测 b 档导出 "
				+ "FDog<num>、s 档导出 Dog<num>——swf 在，走「逐号入库+shim+dceAnchor」支"
				+ "不登记 deviations）：反射名实体 FDog<num>/Dog<num> 的覆盖经 "
				+ "FDogMaterialLibrariesTest 逐号钉死"
		},
		{
			name: "com.qzone.ui",
			reason: "拼接前缀误报：LandTile.hx:82/:84/:86/:88 的 "
				+ "Utils.getMaterial(\"com.qzone.ui\" + _loc6_ + \".FarmlandS\") 等四联按地色 "
				+ "（bitsFlag 拼 .red/.black/\"\"）运行时拼名，六色四态 16 个 Farmland 符号 shim "
				+ "全族在 dceAnchor（SymbolClass.hx 锚表头四行），反射名实体有覆盖"
		},
		{
			name: "module.Main",
			reason: "编译期直引可达，不靠 dceAnchor：FarmLite.hx:20 的 import module.Main "
				+ "把类拉进编译图（该处 PORT-NOTE(keep) 说明，@:keep 保裁剪），onMainLoaded 的 "
				+ "getClassInstance(\"module.Main\") 反射可解与锚无关；锚表语义是「零编译期引用"
				+ "的 shim 专用」，直引类不入表"
		},
		{
			// issue #513：牧场启动链 addMain 的反射点，module.Main 的同款直引
			// 形态——module.Master2 已翻译（// issue #93，@:keep 类），FarmWorld
			// 的 import 拉进编译图，锚表是「零编译期引用的 shim 专用」不入表
			name: "module.Master2",
			reason: "编译期直引可达，不靠 dceAnchor（module.Main 同款）：FarmWorld.hx 的 "
				+ "import module.Master2 把类拉进编译图（该处 PORT-NOTE(keep) 说明，@:keep "
				+ "保裁剪——module.Master2 是 // issue #93 已译的 Master2 文档类），addMain 的 "
				+ "getClassInstance(\"module.Master2\") 反射可解与锚无关；锚表语义是「零编译期"
				+ "引用的 shim 专用」，直引类不入表"
		},
		// changed for #305: 摘除 ScrollBarIcon/ScrollBarSkin/ScrollUpSkin/
		// ScrollDownSkin/StepperBg/RightButton/LeftButton 七笔——原理由「牧场
		// 注册表路径出 scope」在门扩面后失效（issue #305 分流 4：出 scope 类
		// 理由按真实状态改写/摘除；MaterialLib 注册表路径的解析终点与农场侧
		// 同是 ApplicationDomain→Type.resolveClass，openfl 侧不分链），且
		// farmui1_v_42 导出全部七件（dump_swf.php 2026-12-23 实测）——库已
		// 入库、同库 WindowBg/CloseButton 有 #86 shim 先例，照「照同款补」支
		// 走 shim+dceAnchor 不留白名单：write-tests 摘除后主门恰红在这七笔，
		// implement 补 shim 转绿
		//
		// —— 以下为 #305 门扩面新增条目（// issue #305 分流 2/3 + 边界规模
		// 守卫；拼名实证与导出考证逐条内嵌）——
		{
			name: "Animal_",
			reason: "运行时拼名（// issue #305 分流 2 规模守卫支）：MaterialLoaderProxy.hx:102 "
				+ "MaterialLib.getMaterial(\"Animal_\"+id+\"_1\") 与 Animal.hx:413 "
				+ "getMaterial(\"Animal_\"+type+\"_\"+d)——反射名实体 Animal_<type>_<d> "
				+ "全域 1782 个导出符号（297 种动物：mc/farm/aswf/a<t>_0.swf 导 Animal_<t>_1/_2、a<t>_1.swf 导 Animal_<t>_3…_6，"
				+ "dump_swf.php 2026-12-23 逐库实测，aswf 全族 #249 已入库）。逐号族补齐"
				+ "（生成器四件套照 gen_seed_shims.py 先例）远超本单预算，按 issue 边界"
				+ "规模守卫登记、归续单；本条即枚举与考证锚点"
		},
		{
			name: "Product",
			reason: "运行时拼名（// issue #305 分流 2 规模守卫支）：ProductContainer.hx:451 "
				+ "MaterialLib.getMaterial(\"Product\"+this._id)——反射名实体 Product<id> "
				+ "全域 292 个导出符号（mc/farm/product/ 目录 293 件 swf 中 292 件导出同名符号，dump_swf.php "
				+ "2026-12-23 逐库实测，product 全族 #249 已入库）。逐号族补齐归续单（同 "
				+ "Animal_ 条规模守卫）；本条即枚举与考证锚点"
		},
		{
			name: "Hunter_",
			reason: "运行时拼名 + 逐号 shim 覆盖（// issue #305 分流 2「逐号 shim」支）："
				+ "Pasturelands.hx:177 MaterialLib.getMaterial(\"Hunter_\"+hunter.id)——"
				+ "反射名实体 Hunter_<id> 全域 13 个（mc/farm/hunter/h_*.swf 各导 Hunter_<num>，"
				+ "mc_main.php:31 hunter module 行 + dump_swf.php 2026-12-23 实测，hunter "
				+ "全族 #249 已入库）；implement 建逐号 shim + dceAnchor（13 件，农场侧 "
				+ "FDog 族先例的小族形态），前缀本体无类永不转绿、条目不陈旧"
		},
		{
			name: "Grass_",
			reason: "运行时拼名 + 逐号 shim 覆盖（// issue #305 分流 2）：GrassCutter.hx:149-154 "
				+ "lib.getClass/getMaterial(\"Grass_\"+mainData.userMCBg)——反射名实体 "
				+ "Grass_<userMCBg> 部署包唯一导出是 intel_134.swf 的 Grass_134（userMCBg "
				+ "非 134 时原版同样无符号，走 :150 的 RSLManager.requestClass 回补支逐字）；"
				+ "implement 建 Grass_134 shim + dceAnchor"
		},
		{
			name: "Tool_",
			reason: "运行时拼名 + 逐号 shim 覆盖（// issue #305 分流 2）：ShopTinWindow.hx:337 "
				+ "MaterialLib.getMaterial(\"Tool_\"+t+\"_\"+id)——反射名实体 Tool_<t>_<id> "
				+ "部署包导出全域 25 件（farmui1_v_42/farmui2_v_44，dump_swf.php 2026-12-23 "
				+ "实测；t×id 数据域超出导出表的号原版同样无符号）；implement 建全 25 件逐号 "
				+ "shim + dceAnchor（Tool_5_101 与 test/ 假面撞 root 包名，非 root 包路径 + "
				+ "@:native 改键——类头注「注意」节）"
		},
		{
			name: "Tool_12_",
			reason: "运行时拼名（同 Tool_ 条族）：PackItem.hx:142 getMaterial(\"Tool_12_\"+id)"
				+ "——拼名落在 Tool_<t>_<id> 同一全域内，覆盖随 Tool_ 条逐号 shim"
		},
		{
			name: "Tool_2_",
			reason: "运行时拼名（同 Tool_ 条族）：PackItem.hx:145 getMaterial(\"Tool_2_\"+id)"
				+ "——拼名落在 Tool_<t>_<id> 同一全域内，覆盖随 Tool_ 条逐号 shim"
		},
		{
			name: "Upgrade",
			reason: "运行时拼名 + 逐号 shim 覆盖（// issue #305 分流 2）：AniScene.hx:62 "
				+ "MaterialLib.getMaterial(\"Upgrade\"+_loc1_)，_loc1_ 按 reclaimType 只取 "
				+ "1/2（AniScene.hx:55-59 映射）——反射名实体全域 Upgrade1/Upgrade2 两件，"
				+ "upgrade_v_1.swf 导出（#249 入库，dump_swf.php 实测）；implement 建两件 "
				+ "shim + dceAnchor"
		},
		{
			name: "Sound_1_",
			reason: "裁决管线缺口（非 shim 缺口，// issue #305 分流 3 同类登记；"
				+ "changed for #305 round 2：修正引述——:759 实为 getClass 不是 getMaterial，"
				+ "该行探测存在性；getMaterial 取用是 :529 经 _loc2_ 间接传入，扫描器扩间接"
				+ "形态后同字面量一并吸收在本条）："
				+ "ShopSeedWindow.hx:759 getClass(\"Sound_1_\"+cId) 探测叫声素材——"
				+ "sound/animal/{1,2}/s*.swf 虽 #249 入库 59 件（legacy-assets.txt "
				+ "2026-12-23 计数），但 #86 R12 裁决：openfl "
				+ "本地化管线（haxelib swf 3.4.0 AnimateLibraryExporter）不导出 DefineSound "
				+ "资产，符号 shim 无声音内容可绑，播放通道由所有者裁决前 shim 无意义"
				+ "（handbook/architecture/pasture-libs.md 音效节）；条目随管线裁决落地摘除"
		},
		{
			name: "Sound_2_",
			reason: "裁决管线缺口（同 Sound_1_ 条）：ShopSeedWindow.hx:508 "
				+ "MaterialLib.getClass(\"Sound_2_\"+cId) 探测——同一 DefineSound 导出缺口，"
				+ "#86 R12 裁决（handbook/architecture/pasture-libs.md 音效节）"
		},
		{
			name: "cusor_tanabata",
			reason: "符号实体部署包不存在（原版同缺）：Cursor_Tanabata.hx:23 "
				+ "MaterialLib.getClass(\"cusor_tanabata\")——mc 素材全 1235 件 swf 导出表"
				+ "零命中（dump_swf.php 2026-12-23 全量），Master2_v_142 swf.xml 的 "
				+ "cusor_tanabata 项是 fla 库元件名、不进 swf SymbolClass/ExportAssets "
				+ "导出表（Master2_v_142.swf 导出表实测无此项）——原版跑这份部署包 "
				+ "getClass 同样 null（随后 new null TypeError 是原版等价崩溃语义，"
				+ "调用点逐字）；CursorClassLib 注册表内无任何选择方（全反编译树零引用），"
				+ "活动资产死件，shim 无源可绑"
		},
		// —— 间接形态命中新增条目（// issue #305 review-tests round 2：
		// 扫描器扩间接形态后浮出的 farm/mc 双侧命中；拼名实证与全域导出
		// 考证逐条内嵌，导出表全部 php tools/dump_swf.php 2026-12-23 实测）——
		{
			name: "Dog",
			reason: "运行时拼名 + 逐号覆盖已有（间接命中——扫描器扩面新增，// issue #305 round 2）："
				+ "MaterialProxy.hx:69 `var _loc2_:String = \"Dog\" + Std.string(_loc1_)` 经 :75 Utils.getMaterial(_loc2_) 与 :157 `_loc10_ = \"Dog\" + Std.string(param2)` 经 requestClass(_loc10_,…) 按需加载——反射名实体 Dog<num> 与 FDog 同族同库（dogs b 档 swf 导出 FDog<num>、s 档导出 Dog<num>，FDog 条逐号核实），逐号 shim src/Dog1.hx…Dog99.hx 与 FDog 族同批在 dceAnchor（#29 dog 片），FDogMaterialLibrariesTest 逐号钉死"
		},
		{
			name: "FishFood_",
			reason: "运行时拼名 + 逐号覆盖已有（间接命中）：MaterialProxy.hx:278 `var _loc2_:String = \"FishFood_\" + _loc1_` 经 :279 Utils.getMaterial(_loc2_)——反射名实体 FishFood_1-4 四件（Fertilizer_v_7.swf 导出表实测全域），逐号 shim src/FishFood_1.hx…FishFood_4.hx 全部在 dceAnchor（SymbolClass.hx Fertilizer 片，与 Cursor_FishFood_1-4 同组）"
		},
		{
			name: "CursorTool2",
			reason: "运行时拼名 + 逐号 shim 覆盖（间接命中，// issue #305 分流 2 同款支）：CursorTool.hx:52 `var _loc3_:String = \"CursorTool2\" + Std.string(_loc2_[1])` 经 :59 Utils.getMaterial(_loc3_)——反射名实体 CursorTool2<fid> 部署包全域 CursorTool21/22/23/27 四件（Fertilizer_v_7 导出实测，已入库）；implement 建四件逐号 shim + dceAnchor，前缀本体无类永不转绿、条目不陈旧"
		},
		{
			name: "CursorTool3",
			reason: "运行时拼名 + 逐号 shim 覆盖（间接命中，同 CursorTool2 条族）：CursorTool.hx:54 `_loc3_ = \"CursorTool3\" + Std.string(… - Consts.ORGANIC_FERTILIZER_ID)`（有机肥减基）经 :59 getMaterial(_loc3_)——反射名实体 CursorTool3<n> 部署包全域 CursorTool30/31/32/33 四件（Fertilizer_v_7 同库导出实测）；implement 与 CursorTool2 族同批建 shim + dceAnchor"
		},
		{
			name: "Cursor_FishFood_",
			reason: "运行时拼名 + 逐号覆盖已有（间接命中）：CursorTool.hx:57 `_loc3_ = \"Cursor_FishFood_\" + Std.string(_loc2_[1])`（ITEM_TYPE_FISHFEED 分支）经 :59 getMaterial(_loc3_)——反射名实体 Cursor_FishFood_1-4 四件（Fertilizer_v_7 导出实测），逐号 shim 全部在 dceAnchor（SymbolClass.hx Fertilizer 片）"
		},
		{
			name: "CursorTool_",
			reason: "运行时拼名 + 逐号 shim 覆盖（间接命中，// issue #305 分流 2）：src/mc/view/main/cursor/CursorTool.hx:42 `_loc2_ = \"CursorTool_\" + type + \"_\" + tId` 经 :43 MaterialLib.getMaterial(_loc2_)——反射名实体 CursorTool_<t>_<tId> 部署包全域 CursorTool_7_1/2/3/4/30/31/32/33 八件（farmui2_v_44 导出实测，已入库）；implement 建八件逐号 shim + dceAnchor（test/CursorTool_1_101.hx 是 CursorToolTest 素材假面不进 src/，root 包撞名规避同 Tool_5_101 条——非 root 包路径 + @:native 改键）"
		},
		{
			name: "Seed",
			reason: "符号实体部署包不存在（原版同缺，cusor_tanabata 同款登记，间接命中）：src/mc/view/common/MaterialProxy.hx:59 `var _loc2_:String = \"Seed\" + Std.string(param1)` 经 :65 getMaterial(_loc2_)、:176 `\"Seed\" + Std.string(param1) + \"Big\"` 经 :182——反射名实体 Seed<num>/Seed<num>Big 在部署包全部 6290 件 module swf 导出表零命中（dump_swf.php 2026-12-23 全量；幼仔图标实体是 mc/farm/animal/a<id>b.jpg 位图链不是 swf 符号）——原版跑这份部署包 getMaterial 同样 null（childObjcet null 即早退，调用点逐字），shim 无源可绑"
		},
		{
			name: "Food",
			reason: "运行时拼名 + 逐号 shim 覆盖（间接命中，// issue #305 分流 2）：src/mc/view/common/MaterialProxy.hx:83 `\"Food\" + param1`（setTool2）与 :161 `\"Food\" + param1 + \"Big\"`（setTool2x）——反射名实体 Food<num>/Food<num>Big 部署包全域 Food1/Food1Big 两件（farmui2_v_44 导出实测，已入库；param1>1 的号原版同样无符号）；implement 建两件 shim + dceAnchor"
		},
		// —— wild 树留白登记（// issue #305 调查项 A 结论：宿主桥未接入的
		// 固有留白，非符号 shim 缺口——证据见类头「调查项」节）——
		{
			name: "Wild_Animal_",
			reason: "宿主桥留白（// issue #305 调查项 A）：WildAnimal.hx:110/:284 "
				+ "_API.getMaterial(\"Wild_Animal_\"+id)——wild 壳消费通道是 IBeastAPI."
				+ "getMaterial，BeastAPI.getMaterial 空体 return null 是 #247 编译契约"
				+ "落地现状（原版 BeastAPI.as:405-408 本是 Utils.getMaterial 一行桥）；"
				+ "符号实体 Wild_Animal_<id> 存在于已入库 wildanimal_*.swf，但 shim 建了"
				+ "也到不了消费方（空桥恒 null）——宿主桥接入归续单，届时本族随桥验收"
		},
		{
			name: "WildMaoPaoFlag",
			reason: "宿主桥留白（同 Wild_Animal_ 条）：FarmStage.hx:56 "
				+ "_cmdAPI.api.getMaterial(\"WildMaoPaoFlag\")——wild_ui_v_10 导出（#249 "
				+ "入库），BeastAPI 空桥不到消费方，宿主桥接入归续单"
		},
		{
			name: "WildPowerBar2",
			reason: "宿主桥留白（同 Wild_Animal_ 条）：WildAnimal.hx:311 "
				+ "_API.getMaterial(\"WildPowerBar2\")——wild_ui_scene_v_6 导出（#249 入库），"
				+ "宿主桥接入归续单"
		},
		{
			name: "Wild_Animal_Num_txt",
			reason: "宿主桥留白（同 Wild_Animal_ 条）：FarmStage.hx:101 "
				+ "_cmdAPI.api.getMaterial(\"Wild_Animal_Num_txt\")——wild_ui_v_10 导出，"
				+ "宿主桥接入归续单"
		},
		{
			name: "Wild_Animal_Back_txt",
			reason: "宿主桥留白（同 Wild_Animal_ 条）：FarmStage.hx:105 "
				+ "_cmdAPI.api.getMaterial(\"Wild_Animal_Back_txt\")——wild_ui_v_10 导出，"
				+ "宿主桥接入归续单"
		},
		{
			name: "FightFlag",
			reason: "宿主桥留白（同 Wild_Animal_ 条）：WildAnimal.hx:393 "
				+ "_API.getMaterial(\"FightFlag\")——wild_ui_v_10 导出，宿主桥接入归续单"
		}
		// changed for #302: 摘除 LandCropEffect/PlaneAnimation/PlaneWindow 三笔——
		// issue #302 把 plane_v_0.swf 整链接入（legacy-assets.txt 行 + libraries.xml
		// 声明 + 三符号 shim + dceAnchor + 帧脚本登记，机器门
		// PlaneMaterialLibrariesTest 钉死），「库未入库」理由随之失效；write-tests
		// 阶段先摘，主门当下恰红在这三笔（shim 尚未建——issue 设计的预期红），
		// implement 落地后同笔转绿
	];

	public function new() {}

	// ---- 扫描器：注释/字符串感知的状态机 ----

	// 剥掉行注释/块注释（字符串内容原样保留）。换行保留——行号按剥后文本数
	// 与源文件一致。EReg 做不到「字符串外的注释」这个上下文，只能手写状态机。
	static function stripComments(text:String):String {
		var out = new StringBuf();
		var i = 0;
		var n = text.length;
		var state = "code"; // code | line | block | dq | sq
		while (i < n) {
			var c = text.charAt(i);
			if (state == "code") {
				if (c == "/" && i + 1 < n && text.charAt(i + 1) == "/") {
					state = "line";
					i += 2;
					continue;
				}
				if (c == "/" && i + 1 < n && text.charAt(i + 1) == "*") {
					state = "block";
					i += 2;
					continue;
				}
				if (c == "\"") {
					state = "dq";
					out.add(c);
					i++;
					continue;
				}
				if (c == "'") {
					state = "sq";
					out.add(c);
					i++;
					continue;
				}
				out.add(c);
				i++;
				continue;
			}
			if (state == "line") {
				if (c == "\n") {
					state = "code";
					out.add(c);
				}
				i++;
				continue;
			}
			if (state == "block") {
				if (c == "*" && i + 1 < n && text.charAt(i + 1) == "/") {
					state = "code";
					i += 2;
					continue;
				}
				if (c == "\n") {
					out.add(c);
				}
				i++;
				continue;
			}
			// dq / sq：字符串内容原样拷贝（含转义对），只在配对引号处出串
			if (c == "\\" && i + 1 < n) {
				out.add(c);
				out.add(text.charAt(i + 1));
				i += 2;
				continue;
			}
			out.add(c);
			if (state == "dq" && c == "\"") {
				state = "code";
			} else if (state == "sq" && c == "'") {
				state = "code";
			}
			i++;
		}
		return out.toString();
	}

	static function lineOf(text:String, pos:Int):Int {
		var line = 1;
		var i = 0;
		while (i < pos && i < text.length) {
			if (text.charAt(i) == "\n") {
				line++;
			}
			i++;
		}
		return line;
	}

	// ---- 间接形态扫描器（changed for #305 review-tests round 2 驳回点）----
	// issue 点名的 WarehouseForm2（SellCubWindow.hx:132）/SellCrystalForm
	//（SellCrystalWindow.hx:96）调用形态是 `var _loc1_:String = "字面量"`
	// 后 `getMaterial(_loc1_)`——直调扫描器只认首参字面量，这两个字面量不
	// 产生任何命中：shim 做不做门都一样绿，正是本单立项要消灭的「门不会拦」
	// 形态。同一形态在 farm 侧同样存在（MoneyIcon.hx:51-58 的 GoldIcon/QB/
	// RPIcon、MaterialProxy.hx 的 Dog/FishFood_ 前缀拼名等），扩面证据枚举
	// 见类头「间接形态普查」节。
	//
	// 设计：手写词法器（word/str/num/sym 四类 token）+ 线性作用域栈。
	// - 作用域：遇 function 关键字置 pending，其后首个 `{`（仓内零 object/
	//   array 字面量默认参——grep `function[^(]*\([^)]*=\s*[\{\[]` 2026-12-23
	//   零命中，该 `{` 即函数体）开新作用域，配对 `}` 收回；查表沿作用域栈
	//   自内向外合并（闭包读外层局部变量的形态由此覆盖——aswf 帧脚本注册
	//   器里 closure 是常态，不设外层查找会漏真命中）。
	// - 赋值归集：`(var )?ident (: Type)? = "字面量"` 记入当前作用域
	//   ident→字面量集（累积制：同 ident 多次赋不同字面量全部保留——分支
	//   条件赋值 `if(c) x="A" else x="B"` 的两个候选都可能流入反射调用，
	//   门宁可多报不可漏报；非字面量赋值不冲刷既有记录，同理）。拼接形态
	//   `= "前缀" + expr` 只取等号后紧邻的首字面量——与直调扫描对
	//   getMaterial("task"+id) 只记前缀的语义一致。
	// - 调用解析：SCAN_METHODS 之一 + ( + 裸标识符（排除 this/cast/null 等
	//   关键字与 ident.foo/ident( 成员链形态）→ 查表命中即产出字面量。
	//   点接收者（MaterialLib.getInstance().getMaterial）是调用常态，不按
	//   接收者过滤（与直调扫描同原则）。
	// - 空串字面量不产出（`var x = ""` 是初始化哨兵不是符号名——
	//   MaterialProxy.hx:214 setCard 的 `var _loc1_:String = ""` 实测）。
	// 近似与边界（写明即约定）：成员变量/参数间接（this._form、param1 传入）
	// 不解析——扫描面无编译期证据，原样的盲区；同函数内 ident 重用（先符号
	// 名后 UI 文案）理论上会误报文案，仓内 2026-12-23 全量实测零实例，真
	// 出现按白名单逐笔登记吸收。

	// 词法单元：word（标识符/关键字）、str（字符串字面量内容）、num、sym
	// （单字符标点；==/=>/!=/>=/<=/+=/-=/*=/&= 等 X= 复合符合并为一个 sym，
	// 防把 `x == "a"` 的尾 `=` 误当赋值）。
	static function tokenize(code:String):Array<{kind:String, val:String, line:Int}> {
		var toks:Array<{kind:String, val:String, line:Int}> = [];
		var i = 0;
		var n = code.length;
		var line = 1;
		while (i < n) {
			var c = code.charAt(i);
			if (c == "\n") {
				line++;
				i++;
				continue;
			}
			if (c == " " || c == "\t" || c == "\r") {
				i++;
				continue;
			}
			if (c == "\"" || c == "'") {
				var q = c;
				var j = i + 1;
				var buf = new StringBuf();
				while (j < n) {
					var cc = code.charAt(j);
					if (cc == "\\" && j + 1 < n) {
						buf.add(cc);
						buf.add(code.charAt(j + 1));
						j += 2;
						continue;
					}
					if (cc == q) {
						break;
					}
					if (cc == "\n") {
						line++;
					}
					buf.add(cc);
					j++;
				}
				toks.push({kind: "str", val: buf.toString(), line: line});
				i = j + 1;
				continue;
			}
			var code0 = c.charCodeAt(0);
			var isAlpha = (code0 >= 65 && code0 <= 90) || (code0 >= 97 && code0 <= 122) || c == "_" || c == "$";
			var isDigit = code0 >= 48 && code0 <= 57;
			if (isAlpha) {
				var j = i;
				while (j < n) {
					var d = code.charAt(j);
					var dc = d.charCodeAt(0);
					if (!((dc >= 65 && dc <= 90) || (dc >= 97 && dc <= 122) || (dc >= 48 && dc <= 57) || d == "_" || d == "$")) {
						break;
					}
					j++;
				}
				toks.push({kind: "word", val: code.substring(i, j), line: line});
				i = j;
				continue;
			}
			if (isDigit) {
				var j = i;
				while (j < n) {
					var d = code.charAt(j);
					var dc = d.charCodeAt(0);
					if (!((dc >= 48 && dc <= 57) || (dc >= 97 && dc <= 122) || d == "." || d == "_")) {
						break;
					}
					j++;
				}
				toks.push({kind: "num", val: code.substring(i, j), line: line});
				i = j;
				continue;
			}
			// X= 复合符整并（==/=>/!=/>=/<=/+=/-=/*=/%=/&=/|= 等），
			// 单 `=` 保持独立——赋值检测靠它
			if ((c == "=" || c == "!" || c == "<" || c == ">" || c == "+" || c == "-" || c == "*" || c == "/" || c == "%" || c == "&" || c == "|" || c == "^")
				&& i + 1 < n && code.charAt(i + 1) == "=") {
				toks.push({kind: "sym", val: c + "=", line: line});
				i += 2;
				continue;
			}
			if (c == "=" && i + 1 < n && code.charAt(i + 1) == ">") {
				toks.push({kind: "sym", val: "=>", line: line});
				i += 2;
				continue;
			}
			toks.push({kind: "sym", val: c, line: line});
			i++;
		}
		return toks;
	}

	static function isSym(tok:{kind:String, val:String, line:Int}, v:String):Bool {
		return tok != null && tok.kind == "sym" && tok.val == v;
	}

	// 间接调用解析（注释/词法/作用域语义见上方节注）。返回字面量与赋值行
	// （赋值行是分流考证的证据锚点；调用点行由 scanAllLiterals 合并时取
	// 首命中定）。
	static function scanIndirectLiterals(code:String):Array<{lit:String, line:Int}> {
		var toks = tokenize(code);
		var hits:Array<{lit:String, line:Int}> = [];
		var scopes:Array<Map<String, Array<{lit:String, line:Int}>>> = [new Map()];
		var depthStack:Array<Int> = [0];
		var depth = 0;
		var pendingFn = false;
		var EXCLUDE = ["this", "cast", "null", "true", "false", "super", "new"];
		function record(ident:String, lit:String, line:Int):Void {
			var cur = scopes[scopes.length - 1].get(ident);
			if (cur == null) {
				cur = [];
				scopes[scopes.length - 1].set(ident, cur);
			}
			cur.push({lit: lit, line: line});
		}
		function lookup(ident:String):Array<{lit:String, line:Int}> {
			var merged:Array<{lit:String, line:Int}> = [];
			var idx = scopes.length - 1;
			while (idx >= 0) {
				var cur = scopes[idx].get(ident);
				if (cur != null) {
					for (e in cur) {
						var dup = false;
						for (m in merged) {
							if (m.lit == e.lit) {
								dup = true;
								break;
							}
						}
						if (!dup) {
							merged.push(e);
						}
					}
				}
				idx--;
			}
			return merged;
		}
		var i = 0;
		var n = toks.length;
		while (i < n) {
			var tok = toks[i];
			if (tok.kind == "word" && tok.val == "function") {
				pendingFn = true;
				i++;
				continue;
			}
			if (isSym(tok, "{")) {
				depth++;
				if (pendingFn) {
					scopes.push(new Map());
					depthStack.push(depth);
					pendingFn = false;
				}
				i++;
				continue;
			}
			if (isSym(tok, "}")) {
				if (scopes.length > 1 && depth == depthStack[depthStack.length - 1]) {
					scopes.pop();
					depthStack.pop();
				}
				depth--;
				i++;
				continue;
			}
			// var ident (: Type)? = "字面量"
			if (tok.kind == "word" && tok.val == "var") {
				var j = i + 1;
				if (j < n && toks[j].kind == "word") {
					var ident = toks[j].val;
					j++;
					if (j < n && isSym(toks[j], ":")) {
						while (j < n && !(toks[j].kind == "sym" && (toks[j].val == "=" || toks[j].val == ";" || toks[j].val == ","))) {
							j++;
						}
					}
					if (j < n && isSym(toks[j], "=") && j + 1 < n && toks[j + 1].kind == "str") {
						record(ident, toks[j + 1].val, toks[j + 1].line);
					}
				}
				i++;
				continue;
			}
			if (tok.kind == "word" && EXCLUDE.indexOf(tok.val) == -1) {
				// ident = "字面量"（成员左值 this.x/obj.x 不收——prev 是 `.`；
				// X= 复合符已被词法器整并，`x == "a"` 不会进这里）
				if (i + 2 < n && isSym(toks[i + 1], "=") && toks[i + 2].kind == "str") {
					var prev = i > 0 ? toks[i - 1] : null;
					if (!(prev != null && isSym(prev, "."))) {
						record(tok.val, toks[i + 2].val, toks[i + 2].line);
						i++;
						continue;
					}
				}
				// SCAN_METHOD(裸标识符 …) ——ident.foo/ident( 成员链不收
				if (SCAN_METHODS.indexOf(tok.val) != -1 && i + 1 < n && isSym(toks[i + 1], "(")) {
					var j = i + 2;
					if (j < n && toks[j].kind == "word" && EXCLUDE.indexOf(toks[j].val) == -1) {
						var after = j + 1 < n ? toks[j + 1] : null;
						if (!(after != null && (isSym(after, ".") || isSym(after, "(")))) {
							for (e in lookup(toks[j].val)) {
								hits.push({lit: e.lit, line: e.line});
							}
						}
					}
				}
			}
			i++;
		}
		// 空串哨兵滤除（`var x = ""` 初始化不是符号名——
		// MaterialProxy.hx:214 setCard 实测）；同字面量去重保首个赋值行
		var out:Array<{lit:String, line:Int}> = [];
		var seen = new Map<String, Bool>();
		for (h in hits) {
			if (h.lit == "" || seen.exists(h.lit)) {
				continue;
			}
			seen.set(h.lit, true);
			out.push(h);
		}
		return out;
	}

	// 从剥过注释的源码里抽「SCAN_METHODS 之一 + ( + 可选空白 + 字符串字面量」
	// 的首参字面量。词法边界天然安全：[A-Za-z_$][A-Za-z0-9_$]* 整词匹配，
	// xgetMaterial( 之类不会误中（group(1) 捕获的是整个标识符）；函数定义
	// `function getMaterial(param1:` 首参不是引号不命中。字面量按原始字节取
	// 不解转义（符号名无转义用例；\\ 序列若出现会带进比对，两侧一致即可）。
	static function scanLiterals(code:String):Array<{lit:String, line:Int}> {
		var hits:Array<{lit:String, line:Int}> = [];
		var re = ~/([A-Za-z_$][A-Za-z0-9_$]*)\(\s*(["'])/g;
		re.map(code, function(r:EReg):String {
			if (SCAN_METHODS.indexOf(r.matched(1)) == -1) {
				return "";
			}
			var pos = r.matchedPos();
			var quote = r.matched(2);
			var i = pos.pos + pos.len;
			var buf = new StringBuf();
			var closed = false;
			while (i < code.length) {
				var c = code.charAt(i);
				if (c == "\\" && i + 1 < code.length) {
					buf.add(c);
					buf.add(code.charAt(i + 1));
					i += 2;
					continue;
				}
				if (c == quote) {
					closed = true;
					break;
				}
				buf.add(c);
				i++;
			}
			if (closed) {
				hits.push({lit: buf.toString(), line: lineOf(code, pos.pos)});
			}
			return "";
		});
		return hits;
	}

	// src/ 下全部 .hx 路径（含 mc/wild 树——changed for #305：门扩面，
	// includeMcWild 参数删除，// issue #305【要做什么】「includeMcWild 翻
	// true 或删参」取删参——只剩字面量扫描面一处用过 false，翻 true 后
	// 参数成死重），排序保证失败报告确定（readDirectory 的 fs 序不可依赖，
	// SeedMaterialLibrariesTest.hx:69-70 同款）。
	static function srcFiles():Array<String> {
		var out:Array<String> = [];
		walkSrc("src", out);
		out.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		return out;
	}

	static function walkSrc(dir:String, out:Array<String>):Void {
		for (entry in FileSystem.readDirectory(dir)) {
			var path = dir + "/" + entry;
			if (FileSystem.isDirectory(path)) {
				walkSrc(path, out);
			} else if (StringTools.endsWith(entry, ".hx")) {
				out.push(path);
			}
		}
	}

	// 扫描产物：字面量 → 首处 (path, line)（报告定位用；同名字面量多处调用
	// 只需判一次覆盖）。changed for #305：扫 src/ 全树含 mc/wild（//
	// issue #305【要做什么】——#289 范围只扫 farm 侧，follow-up #287/#296
	// 普查出的缺口全长在被门圈外的树上）。changed for #305 review round 2：
	// 并入间接形态命中（scanIndirectLiterals——同函数内赋给变量再间接传入
	// 的字面量，机制与枚举证据见该函数节注与类头「间接形态普查」节；间接
	// 命中记的是赋值行——行本身就是「字面量 → 调用点」枚举的考证锚点，
	// 同字面量直调命中在前时以直调行为准）。
	static function scanAllLiterals():Map<String, {path:String, line:Int}> {
		var result = new Map<String, {path:String, line:Int}>();
		for (path in srcFiles()) {
			var code = stripComments(File.getContent(path));
			for (hit in scanLiterals(code)) {
				if (!result.exists(hit.lit)) {
					result.set(hit.lit, {path: path, line: hit.line});
				}
			}
			for (hit in scanIndirectLiterals(code)) {
				if (!result.exists(hit.lit)) {
					result.set(hit.lit, {path: path, line: hit.line});
				}
			}
		}
		return result;
	}

	// @:native("字面量") → Haxe 类路径（文件路径 src/**/X.hx → 点线类路径；
	// 一类一文件是仓内惯例）。全 src 树扫描（含 mc/wild——解析目标不受扫描
	// 范围限制：wild.com.shell.WildShell 的 @:native("wild.com.Shell.WildShell")
	// 大写包段钉名就靠它，issue #247 撞名裁决）。剥注释后取——注释里的
	// @:native 引述不算。同名字面量首个文件胜出（仓内无撞名用例）。
	static function nativeMap():Map<String, String> {
		var map = new Map<String, String>();
		var re = ~/@:native\(\s*"((?:[^"\\]|\\.)*)"\s*\)/;
		for (path in srcFiles()) {
			var rel = path.substr("src/".length, path.length - "src/".length - ".hx".length);
			var classpath = rel.split("/").join(".");
			var code = stripComments(File.getContent(path));
			if (re.match(code)) {
				var literal = re.matched(1);
				if (!map.exists(literal)) {
					map.set(literal, classpath);
				}
			}
		}
		return map;
	}

	// 字面量 → Haxe 类路径。两通道（// issue #289【要做什么】4(a)「文件名或
	// @:native」）：(1) 点转斜杠的文件存在（module.shop.ShopController →
	// src/module/shop/ShopController.hx；Update.bigPanel 这类swf包路径在
	// src/ 下无文件，落到通道 2）；(2) 类的 @:native 改键（canPickIcon →
	// CanPickIcon 先例，src/CanPickIcon.hx 头注）。都没有 → null（无 shim）。
	static function resolveClassPath(lit:String, natives:Map<String, String>):String {
		if (FileSystem.exists("src/" + lit.split(".").join("/") + ".hx")) {
			return lit;
		}
		if (natives.exists(lit)) {
			return natives.get(lit);
		}
		return null;
	}

	// dce 锚的权威文本：src/shim/SymbolClass.hx（dceAnchor 表，:96 起）+
	// src/shim/DceAnchor*.hx 分块（// issue #215：3918 条族锚并进单文件后
	// cpp 巨型 TU 让 NDK clang 段错误，生长档族锚拆块，机制见
	// CropStageLibrariesTest 类头）。剥注释后拼接——锚表分组注释里的类名
	// 引述（如 Status_7 的「部署包无符号」说明）不许误判为锚条目。
	static function anchorSource():String {
		var buf = new StringBuf();
		buf.add(stripComments(File.getContent("src/shim/SymbolClass.hx")));
		buf.add("\n");
		var chunks:Array<String> = [];
		for (entry in FileSystem.readDirectory("src/shim")) {
			if (StringTools.startsWith(entry, "DceAnchor") && StringTools.endsWith(entry, ".hx")) {
				chunks.push(entry);
			}
		}
		chunks.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		for (entry in chunks) {
			buf.add(stripComments(File.getContent("src/shim/" + entry)));
			buf.add("\n");
		}
		return buf.toString();
	}

	static function isIdentChar(c:String):Bool {
		if (c == "") {
			return false;
		}
		var code = c.charCodeAt(0);
		return (code >= 48 && code <= 57) || (code >= 65 && code <= 90) || (code >= 97 && code <= 122) || c == "_" || c == "." || c == "$";
	}

	// 类路径在锚文本里作为「完整标识符」出现：前后字符都不是标识符字符
	// （字母/数字/_/./$）。边界判定防两向误配——Task1 不许命中 Task10/Task11
	// 内的子串，com.qzone.ui.FarmlandS 不许命中
	// com.qzone.ui.red.FarmlandS（点前还有标识符字符即否定）。
	static function isAnchored(anchorCode:String, classpath:String):Bool {
		var idx = anchorCode.indexOf(classpath);
		while (idx != -1) {
			var before = idx > 0 ? anchorCode.charAt(idx - 1) : " ";
			var afterIdx = idx + classpath.length;
			var after = afterIdx < anchorCode.length ? anchorCode.charAt(afterIdx) : " ";
			if (!isIdentChar(before) && !isIdentChar(after)) {
				return true;
			}
			idx = anchorCode.indexOf(classpath, idx + 1);
		}
		return false;
	}

	static function whitelistNames():Map<String, Bool> {
		var map = new Map<String, Bool>();
		for (entry in WHITELIST) {
			map.set(entry.name, true);
		}
		return map;
	}

	// 失败清单摘要（SeedMaterialLibrariesTest headOf 先例）：全量列会淹没报告。
	static function headOf(names:Array<String>):String {
		var head = names.slice(0, 10).join("、");
		return names.length > 10 ? '${head} 等（仅列前 10，共 ${names.length} 个）' : head;
	}

	// 扫描器自检（防「扫描器空转、主门恒绿」的假绿）：正哨兵 + 规模下限。
	// 正哨兵必须命中——本单修复对象三符号（MaterialProxy.hx:259/:201、
	// PostWindow.hx:65，出处见类头）、飞机三符号、前缀拼接 task、限定名
	// module.Main。changed for #305：①补 mc/wild 树正哨兵（// issue #305
	// 【要做什么】「正哨兵补 mc/wild 实例」——Animal_ 前缀、研究窗族/
	// 牧场物料族/wild 树各取一）；②删除 Animal_ 反哨兵断言——门扩面后
	// mc 树的真实调用点（MaterialLoaderProxy.hx:102/Animal.hx:413）使
	// Animal_ 成为正当命中，「注释引述不混入扫描」的验证改由
	// test_scanLiterals_ignores_comment_quotations 直接钉扫描器单元行为；
	// ③规模下限按扩后实测调整（2026-12-23 全量实测 276 个不重复字面量，
	// 下限 200 仍只防空转）。changed for #305 round 2：④补间接形态正哨兵
	//（WarehouseForm2/SellCrystalForm——review 驳回点指认的穿透符号，
	// 扫描器间接解析失效即这两笔消失、主门重新假绿），下限按并入间接命中
	// 后的实测复审（2026-12-23 全量实测 290 个不重复字面量，下限仍 200
	// 只防空转）。
	public function test_scan_extracts_literals_from_code_not_comments() {
		var lits:Map<String, {path:String, line:Int}> = null;
		try {
			lits = scanAllLiterals();
		} catch (e:Dynamic) {
			Assert.fail('扫不到 src/（测试须从仓库根目录跑）：${e}');
			return;
		}
		var sentinels = [
			"ExpIcon" => "src/common/view/MaterialProxy.hx:259 setChildObjectByMaterialName（// issue #289 修复对象）",
			"GoldCardsGame" => "src/common/view/MaterialProxy.hx:201 setChildObjectByMaterialName（// issue #289 修复对象）",
			"PostWindowBG" => "src/common/view/window/PostWindow.hx:65 getClass（// issue #289 修复对象）",
			"LandCropEffect" => "src/module/mainScene/farmLand/FarmLandsView.hx:697 getMaterial（// issue #289 普查点名）",
			"PlaneAnimation" => "src/module/mainScene/farmLand/FarmLandsView.hx:211 getMaterial（// issue #289 普查点名）",
			"PlaneWindow" => "src/module/mainScene/farmLand/FarmLandController.hx:307 getMaterial（// issue #289 普查点名）",
			"task" => "src/module/task/welcome/WelcomeTaskWindow.hx:139 getMaterial(\"task\"+id) 前缀（// issue #289 误报样例）",
			"module.Main" => "src/FarmLite.hx:279 getClassInstance（启动链反射点）",
			// changed for #305: mc/wild 树正哨兵（// issue #305——扩面后
			// mc/wild 一个都不命中即扩面失效/扫描器空转，主门假绿）
			"Animal_" => "src/mc/view/common/MaterialLoaderProxy.hx:102 getMaterial(\"Animal_\"+id+\"_1\") 前缀（// issue #305 登记前缀）",
			"WhistleList" => "src/mc/view/main/window/tool/WhistleToolWindow.hx:203 getMaterial（// issue #305 牧场物料族）",
			"CandoMC" => "src/mc/view/farm/animals/AnimalManager.hx:85 getMaterial（// issue #305 牧场物料族）",
			"researchItem" => "src/mc/view/farm/research/ResearchWin.hx:429 getMaterial（// issue #305 研究窗族）",
			"FightFlag" => "src/wild/com/shell/stage/WildAnimal.hx:393 getMaterial（// issue #305 wild 树哨兵）",
			// changed for #305 round 2: 间接形态正哨兵（// issue #305 review
			// round 2 驳回点——「var x = \"字面量\" 再 getMaterial(x)」的间接
			// 形态此前不产生任何命中，issue 点名符号穿透门；这两笔消失即
			// scanIndirectLiterals 失效）
			"WarehouseForm2" => "src/mc/view/main/window/warehouse/SellCubWindow.hx:132 var _loc1_ 赋值 → :133 getMaterial(_loc1_) 间接（// issue #305 点名符号）",
			"SellCrystalForm" => "src/mc/view/main/window/warehouse/SellCrystalWindow.hx:96 var _loc1_ 赋值 → :97 getMaterial(_loc1_) 间接（// issue #305 点名符号）"
		];
		for (name in sentinels.keys()) {
			Assert.isTrue(lits.exists(name),
				'扫描应命中字面量 ${name}（${sentinels.get(name)}）——未命中即扫描器空转/词表失效/扩面失效，主门假绿');
		}
		var count = 0;
		for (_ in lits.keys()) {
			count++;
		}
		Assert.isTrue(count >= 200,
			'扫描应产出 >=200 个不重复字面量（changed for #305：扩面后 2026-12-23 实测 276；'
			+ 'round 2 并入间接命中后实测 290；下限只防扫描器空转假绿），实际 ${count}');
	}

	// 「注释/字符串语境不产生扫描命中」的单元钉（// issue #305 哨兵面同步
	// 改的替代验证——原 Animal_ 反哨兵在门扩面后失效：mc 树有了真实调用点，
	// 不能再拿它当「只出现在注释里」的反例）。喂扫描器合成源码：shim 类头
	// 注释与行注里的 getMaterial("X") 引述（src/ToolHoe.hx 等全族与
	// PastureFrameScriptRegistry.hx 行注的真实形态）不得入扫描产物；行尾
	// 的字符串拼接前缀（"prefix" + var 形态）只有前缀字面量入产物；
	// SCAN_METHODS 全表六个名字各钉一个正命中（词表漂移即红）。
	public function test_scanLiterals_ignores_comment_quotations() {
		var src = "// 经 Utils.getMaterial(\"CommentOnly1\") 反射构造\n"
			+ "/* getMaterial(\"CommentOnly2\") 块注释引述 */\n"
			+ "var a = getMaterial(\"RealHit\");\n"
			+ "var b = getMaterial(\"Prefix\" + someVar); // getMaterial(\"CommentOnly3\") 行尾注\n"
			+ "var c = getClass(\"RealClass\");\n"
			+ "var d = getClassInstance(\"RealInst\");\n"
			+ "var e = setChildObjectByMaterialName(\"RealChild\");\n"
			+ "var f = setMaterialByName(\"RealMat\");\n"
			+ "var g = setChildObject(\"RealSetChild\");\n";
		var hits = scanLiterals(stripComments(src));
		var names = new Map<String, Bool>();
		for (h in hits) {
			names.set(h.lit, true);
		}
		for (expect in ["RealHit", "Prefix", "RealClass", "RealInst", "RealChild", "RealMat", "RealSetChild"]) {
			Assert.isTrue(names.exists(expect), '扫描应命中 ' + expect);
		}
		for (absent in ["CommentOnly1", "CommentOnly2", "CommentOnly3"]) {
			Assert.isFalse(names.exists(absent),
				absent + " 只出现在注释里——命中即剥注释失效，shim 类头注释的「经 Utils.getMaterial(\"X\") 反射构造」引述会全量误报");
		}
		// 词法边界：xgetMaterial( 整词不符、前缀拼接的另一半（非字面量首参）
		// 不入产物
		var src2 = "var h = xgetMaterial(\"NotAMethod\");\nvar i = getMaterial(someVar);\n";
		var hits2 = scanLiterals(stripComments(src2));
		Assert.equals(0, hits2.length,
			"xgetMaterial 整词边界与 getMaterial(someVar) 非字面量首参都不得命中");
	}

	// 间接形态扫描器的单元钉（// issue #305 review-tests round 2 驳回点的
	// 配套——主门间接命中由哨兵 WarehouseForm2/SellCrystalForm 钉「真实代码
	// 被扫到」，本用例钉扫描器机制本身，机制退化（作用域/赋值形态漏识别）
	// 而真实代码恰无间接命中时主门假绿）。逐形态钉：var 带类型注解赋值
	//（SellCubWindow 形态）、var 无类型赋值、裸赋值、跨函数隔离、闭包读
	// 外层、成员左值/成员链实参/空串哨兵/X= 复合符的反例。
	public function test_scanIndirectLiterals_resolves_same_function_assignments() {
		var src = "class Foo {\n"
			+ "	public function typed():Void {\n"
			+ "		var _loc1_:String = \"TypedHit\";\n"
			+ "		this._form = MaterialLib.getInstance().getMaterial(_loc1_);\n"
			+ "	}\n"
			+ "	public function plain():Void {\n"
			+ "		var x = \"PlainHit\";\n"
			+ "		var y = \"\";\n"
			+ "		x = \"ReassignHit\";\n"
			+ "		getMaterial(x);\n"
			+ "		getMaterial(y);\n"
			+ "	}\n"
			+ "	public function other():Void {\n"
			+ "		getMaterial(_loc1_);\n"
			+ "	}\n"
			+ "	public function compareTest():Void {\n"
			+ "		var z = \"\";\n"
			+ "		if (z == \"NotAssign\") {\n"
			+ "			getMaterial(z);\n"
			+ "		}\n"
			+ "	}\n"
			+ "}\n"
			+ "class ClosureHost {\n"
			+ "	public function outer():Void {\n"
			+ "		var name = \"ClosureHit\";\n"
			+ "		As3.setTimeout(function():Void {\n"
			+ "			getMaterial(name);\n"
			+ "		}, 50);\n"
			+ "	}\n"
			+ "}\n"
			+ "class MemberHost {\n"
			+ "	public function m():Void {\n"
			+ "		this._name = \"MemberAssign\";\n"
			+ "		getMaterial(this._name);\n"
			+ "		getMaterial(obj.field);\n"
			+ "	}\n"
			+ "}\n";
		var hits = scanIndirectLiterals(stripComments(src));
		var names = new Map<String, Bool>();
		for (h in hits) {
			names.set(h.lit, true);
		}
		for (expect in ["TypedHit", "PlainHit", "ReassignHit", "ClosureHit"]) {
			Assert.isTrue(names.exists(expect),
				'间接扫描应命中 ' + expect + '——未命中即赋值形态/作用域机制退化，'
				+ 'WarehouseForm2 型间接字面量重新穿透门');
		}
		for (absent in ["NotAssign", "MemberAssign"]) {
			Assert.isFalse(names.exists(absent),
				absent + " 不应命中（== 比较不是赋值 / 成员左值与成员链实参不解析）");
		}
		Assert.isFalse(names.exists(""), "空串初始化哨兵不应入产物（MaterialProxy.hx:214 setCard 形态）");
		// 跨函数隔离：typed() 的 _loc1_ 记录不得漏进 other() 的调用点——
		// 漏了说明作用域收回失效，跨函数 ident 重用会全量误报
		var src3 = "class Bar {\n"
			+ "	public function a():Void {\n"
			+ "		var v = \"ScopedToA\";\n"
			+ "		getMaterial(v);\n"
			+ "	}\n"
			+ "	public function b():Void {\n"
			+ "		var w = \"NeverUsedInReflect\";\n"
			+ "		trace(w);\n"
			+ "	}\n"
			+ "}\n";
		var hits3 = scanIndirectLiterals(stripComments(src3));
		var names3 = new Map<String, Bool>();
		for (h in hits3) {
			names3.set(h.lit, true);
		}
		Assert.isTrue(names3.exists("ScopedToA"), "同函数赋值+调用应命中");
		Assert.isFalse(names3.exists("NeverUsedInReflect"),
			"只赋值未传入反射调用的字面量不得入产物——入了说明扫描在乱收");
	}

	// 主门（// issue #289【要做什么】4）：每个反射字面量要么 (a) 有同名/
	// @:native 同名类且该类在 dceAnchor 锚里，要么 (b) 在白名单里。两笔
	// 失败分流报告：无类（shim 缺席——#289 的故障形态本体）与有类无锚
	//（-dce full 下零引用 shim 被裁剪，表现与没翻译一样，
	// SymbolClass.hx:65-72 头注）。
	// changed for #305（// issue #305【要做什么】）：①扫描面扩到 mc/wild
	// 全树；②失败报告从 headOf 截断改全量枚举（「失败报告给出全量枚举表
	//（字面量 → 调用点 path:line → 无类/无锚分流）——这张表就是普查产物」），
	// 字面量序排序保证报告确定（Map.keys() 顺序随编译器实现漂移）；失败行
	// 逐字带 path:line 即「字面量 → 调用点」的枚举形态，两笔 Assert 即
	// 「无类/无锚」分流。
	// write-tests 阶段预期红（// issue #305）：mc/wild 无 shim 无白名单的
	// 独立符号全量报红（约 95 笔含 LipiUI 皮肤七件与研究窗族/牧场物料族），
	// implement 逐个补 shim + dceAnchor 条目后转绿。
	public function test_every_reflection_literal_has_shim_and_dce_anchor_or_whitelist() {
		var lits:Map<String, {path:String, line:Int}> = null;
		var anchor:String = null;
		try {
			lits = scanAllLiterals();
			anchor = anchorSource();
		} catch (e:Dynamic) {
			Assert.fail('读不到 src/ 或锚文件（测试须从仓库根目录跑）：${e}');
			return;
		}
		var natives = nativeMap();
		var white = whitelistNames();
		var noClass:Array<String> = [];
		var noAnchor:Array<String> = [];
		var names:Array<String> = [];
		for (lit in lits.keys()) {
			names.push(lit);
		}
		names.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		for (lit in names) {
			if (white.exists(lit)) {
				continue;
			}
			var classpath = resolveClassPath(lit, natives);
			if (classpath == null) {
				var loc = lits.get(lit);
				noClass.push('${lit}（${loc.path}:${loc.line}）');
				continue;
			}
			if (!isAnchored(anchor, classpath)) {
				var loc = lits.get(lit);
				noAnchor.push('${lit} → ${classpath}（${loc.path}:${loc.line}）');
			}
		}
		Assert.equals(0, noClass.length,
			'反射字面量无同名 shim 类（ApplicationDomain→Type.resolveClass 只看编译期类表，'
			+ 'shim 缺席即 getMaterial/getClass 恒 null——issue #289 领奖窗经验/金币图标空白'
			+ '与公告窗无背景的故障形态本体）。修复：照 src/CanPickIcon.hx 形状建符号 shim '
			+ '+ 加 dceAnchor 锚；或核实为拼接前缀误报/库未入库后在 WHITELIST 登记并写理由。'
			+ '全量枚举（// issue #305 普查产物）：\n  ' + noClass.join("\n  "));
		Assert.equals(0, noAnchor.length,
			'shim 类缺 dceAnchor 锚（-dce full 下零编译期引用的 @:keep 类不进产物，反射照样'
			+ ' null——SymbolClass.hx:65-72 机制）。修复：把类引用加进 src/shim/SymbolClass.hx '
			+ '的 dceAnchor 表或 DceAnchor*.hx 分块。全量枚举（// issue #305 普查产物）：\n  '
			+ noAnchor.join("\n  "));
	}

	// 白名单 hygiene（// issue #289【要做什么】4(b)「每条带理由」+ 防陈旧
	// 登记淤积）：无重复、理由非空、每条当前仍然「过不了规则 (a)」——规则
	// 转绿（库入库补了 shim/锚）或调用点消失的条目是陈旧登记，留着会让后来
	// 者以为该名已有主人裁决。
	public function test_whitelist_entries_have_reasons_and_stay_needed() {
		var lits:Map<String, {path:String, line:Int}> = null;
		var anchor:String = null;
		try {
			lits = scanAllLiterals();
			anchor = anchorSource();
		} catch (e:Dynamic) {
			Assert.fail('读不到 src/ 或锚文件（测试须从仓库根目录跑）：${e}');
			return;
		}
		var natives = nativeMap();
		var seen = new Map<String, Bool>();
		var duplicates:Array<String> = [];
		var noReason:Array<String> = [];
		var stale:Array<String> = [];
		for (entry in WHITELIST) {
			if (seen.exists(entry.name)) {
				duplicates.push(entry.name);
			}
			seen.set(entry.name, true);
			if (entry.reason == null || StringTools.trim(entry.reason) == "") {
				noReason.push(entry.name);
			}
			var classpath = resolveClassPath(entry.name, natives);
			var covered = classpath != null && isAnchored(anchor, classpath);
			if (covered || !lits.exists(entry.name)) {
				stale.push(entry.name);
			}
		}
		Assert.equals(0, duplicates.length, 'WHITELIST 条目重复：' + headOf(duplicates));
		Assert.equals(0, noReason.length,
			'WHITELIST 条目缺理由（// issue #289【要做什么】4(b)：每条必须带理由——'
			+ '拼接前缀误报/库未入库/原版取不到等）：' + headOf(noReason));
		Assert.equals(0, stale.length,
			'WHITELIST 陈旧条目（规则 (a) 已转绿或调用点已消失，登记不再必要——'
			+ '摘除让名单保持「当前真实豁口」语义）：' + headOf(stale));
	}
}
