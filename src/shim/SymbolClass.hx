package shim;

import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.SimpleButton;
import openfl.geom.Point;
import openfl.utils.AssetLibrary;
import openfl.utils.Assets;
#if !eval
import swf.exporters.animate.AnimateLibrary;
#end

/**
 * Flash SymbolClass 直 new 语义的等价物（平台差异胶水，非新架构）。
 *
 * 原版：lite_ui_v_0.swf 的 SymbolClass 把 Farmland_Lite 等导出符号绑到同名
 * AS3 类，视图代码 `new Farmland_Lite()` 构造出的实例天然带着符号时间轴。
 *
 * openfl（swf 3.4.0，构建期 AnimateLibraryExporter，运行时
 * swf.exporters.animate.AnimateLibrary——swf 库的 SWFLite 路径已整体注释掉，
 * 本仓库构建产物 lib/*.zip 的 libraryType 即 AnimateLibrary）：符号只在经
 * Assets.getMovieClip 实例化时挂时间轴；直接 `new` 的同名 Haxe 类是空剪辑。
 * AnimateLibrary 提供了 `bind(className, instance)`（openfl 9.1+，@:bind 元
 * 数据同款入口）：把符号时间轴挂到已构造的实例上。
 *
 * 所以同名 Haxe 类的构造器补一步 bind：直接 new 时按上面入口挂时间轴——符号
 * 内容直接长在实例上，显示树结构与原版一致，不引入包装层。经库实例化进来的
 * （super() 消费 Sprite.__constructor 已挂好）则跳过，不会二次绑定。
 *
 * 库还没装载的情况分两种：farmui 系素材库由启动链（FarmLite.startLiteUI →
 * CmdLoadFile）先行拉起，视图构造时已在 Assets 里；作物分档 swf（Crop_*_*）
 * 原版是 requestClass 按需网络加载后才有类定义，而移植版类编译期即注册、
 * requestClass 的 URL 加载被 getClass 短路——这里把「库到位后符号可用」的
 * 原版时序补回来：库不在就按需 Assets.loadLibrary（html5 的非 preload 库在
 * libraryPaths 里，文件已随构建入库，无网络），同一个库的并发 bind 合并成
 * 一次加载。绑上的时刻晚于构造器返回，与原版「远程加载后 new」的时序差
 * 一个本就是异步的加载窗口（bindBitmap 的位图路径同款，见 pendingBitmaps
 * 与 ensureLibraryLoaded）。
 *
 * 这个异步窗口还吞写：原版 SymbolClass 类定义即绑定，new 完构造器返回时
 * 时间轴必然已在实例上，紧随其后的子件显隐写立即生效；移植版首次拉库时
 * 构造器只把实例入队，构造器返回后的写落在空剪辑上丢失（Crop 的 step1/2/3
 * 显隐就是这么丢的）。afterAttach 把这类写登记进待绑窗口，attach 后原样
 * 重放；时间轴已挂上（同步路径、或同库第二只起）则立即执行。
 */
class SymbolClass {
	// 按需加载中的库：libraryId → 等待绑定的 (symbolName, target) 列表；
	// after 收构造器返回后、attach 前登记的待重放写（见 afterAttach）。
	// 目标放宽到 DisplayObject：#9 工具条 11 枚素材是 DefineButton2（按钮
	// 符号，AnimateButtonSymbol.__constructor 往实例写四态），目标得是
	// SimpleButton（bindButton）；after 只有 MovieClip 路径（afterAttach）
	// 会登记，SimpleButton 目标恒为空数组
	private static var pending:Array<{libraryId:String, symbolName:String, target:DisplayObject, after:Array<MovieClip->Void>}> = [];

	// 位图路径的待拷队列（bindBitmap 的按需拉起窗口）：目标不是
	// DisplayObject，进不了 pending，单列一队，加载完成一并冲刷
	private static var pendingBitmaps:Array<{libraryId:String, symbolName:String, target:BitmapData}> = [];

	// 按需拉起在途的库。lime 的 loadLibrary 不去重并发请求（8.3,2 源可证，
	// 每次调用独立 Promise 重复拉同一文件），pending/pendingBitmaps 两队列
	// 对同一库都可能先后来，显式在途表合并成一次加载
	private static var loadingLibraries:Array<String> = [];

	// DCE 引用锚。Haxe 只编译从 main 可达（被引用/import）的类型；符号 shim
	// 只经反射字符串取用（getMaterial/getClass → ApplicationDomain →
	// Type.resolveClass），编译期零引用时 @:keep 也救不了——类整体不进产物
	// （in-pipeline probe 证实：零引用的 @:keep 类在 bundle 里不存在，反射恒
	// null，LandTile 为此抛 "Can not get land res!"）。AS3 无此问题：Loader
	// 装载 swf 即把 SymbolClass 类注册进 ApplicationDomain。bind 在启动链上
	// 必然执行，首次调用把全部符号 shim 拉进类型图，各自的 @:keep 负责在
	// dce full 下保命。新增符号 shim 时同步补一行。
	// 仅生产目标：eval 按惯例是「无资源」环境（LandItemRenderTest 以
	// updateLandStatus 的素材缺失抛出为前提断言），锚不能把这个前提翻掉。
	#if !eval
	private static var dceAnchor:Array<Class<Dynamic>>;
	#end

	// —— issue #450 就绪登记（所有者点名批准的偏离）——
	// 仓库/商店瓦片「图标已就绪时跳过 1 秒延迟」的判定源：attach 里
	// library.bind 返回 true 之后、以及「已挂时间轴」的早退分支，按符号名
	// 登记（不带库 id——鱼苗符号 Fish_1 在库 fish_seed_01，名与库不总是一致）。
	// 不能用 RSLManager.getClass/hasDefinition 判就绪：符号壳编译期即注册，
	// 它恒命中不代表图已载入（deviations symbolclass-pending-shell）。
	// eval 无库，attach 整段不执行——测试直接调 recordSymbolReady 走同一登记
	// 通道（issue #450 明确允许留这个测试可写入口）。
	//
	// 账本只进不出：图库载入后常驻内存（src/ 里没有卸载图库的调用），一旦
	// 就绪恒就绪。记账用 Map 而非 Array——种子族 762+ 符号每瓦片都查，
	// 线性扫会把滚动的热点放大。
	private static var readySymbols:Map<String, Bool> = new Map<String, Bool>();

	/** 登记符号时间轴已成功绑定（attach 的两个成功点调用；测试直接调用）。 */
	public static function recordSymbolReady(symbolName:String):Void {
		readySymbols.set(symbolName, true);
	}

	/** 查询符号是否已成功绑定过时间轴（按符号名，与库 id 无关）。 */
	public static function isSymbolReady(symbolName:String):Bool {
		return readySymbols.exists(symbolName);
	}

	public static function bind(target:MovieClip, libraryId:String, symbolName:String):Void {
		bindAny(target, libraryId, symbolName);
	}

	/**
	 * DefineButton2（按钮符号）的绑定入口：AnimateButtonSymbol.__constructor
	 * 往实例写 downState/hitTestState/overState/upState 四态，目标必须是
	 * SimpleButton——MovieClip 实例在 js 上没有这些 setter 直接 TypeError
	 * （#9 工具条 ToolHoe 等 11 枚）。加载时序与 bind() 完全共用（bindAny）。
	 */
	public static function bindButton(target:SimpleButton, libraryId:String, symbolName:String):Void {
		bindAny(target, libraryId, symbolName);
	}

	private static function bindAny(target:DisplayObject, libraryId:String, symbolName:String):Void {
		// #515 同名素材分流：bind/bindButton 的唯一漏斗入口，牧场侧把 78 个
		// 两边同名导出的符号换到牧场自己的持有库（农场侧恒等——同名 78 零变
		// 化、表外恒等）。必须放在一切下游使用（eval 留痕、dce 锚、attach、
		// pending 队列）之前，下游全按换后的 libraryId 走；原版两进程「装载
		// 谁就注册谁」的按侧解析，等价收敛在这一个点。bindRoot 不动：根时
		// 间轴无符号名、两侧是各自独立的文档类，不存在同名分流。
		libraryId = SkinRoute.route(libraryId, symbolName);
	#if !eval
		if (dceAnchor == null) {
			dceAnchor = [
				com.qzone.ui.FarmlandS, com.qzone.ui.FarmlandS2, com.qzone.ui.FarmlandG, com.qzone.ui.FarmlandG2,
				com.qzone.ui.red.FarmlandS, com.qzone.ui.red.FarmlandS2, com.qzone.ui.red.FarmlandG, com.qzone.ui.red.FarmlandG2,
				com.qzone.ui.black.FarmlandS, com.qzone.ui.black.FarmlandS2, com.qzone.ui.black.FarmlandG, com.qzone.ui.black.FarmlandG2,
				com.qzone.ui.JPLandS, com.qzone.ui.JPLandS2, com.qzone.ui.JPLandG, com.qzone.ui.JPLandG2,
				com.qzone.ui.Wasteland,
				CursorFishNet, CursorFishNetAll,
				// 生长档族（Crop_<cId>_<档> 形状，含公共分支两个先行件）的锚
				// 不进本表：单数组并进全族后 3918 条类引用让本文件的 cpp 成为
				// 巨型 TU、NDK clang-17 确定性段错误（// issue #215）——族锚分块
				// 进 src/shim/DceAnchorCropStage*.hx，由 bindAny 的合并循环消费；
				// 种子族 Crop_2_Seed 是 #139 组成员，照旧锚本表
				Crop_2_Seed,
				Insect, Weed, Reclaim, CanPickIcon,
				ItemLoading,
				PackBarBg,
				ToolBarBg,
				// #9 uitools 片：工具条/导航条按钮、图标、档案条、飘字素材（按钮
				// 表与图标经 getMaterial 反射，编译期零引用，必须锚进来）
				ToolArrow, ToolHand, OneClickHand, ToolHoe, ToolInsect, ToolPack, ToolBox, ToolTheft, ToolWeed,
				ToolUpgradeNew, ToolFishNet, ToolFishNetAll,
				// #9 ToolBoxBar/UIController 的按钮素材（同上 DefineButton2 组，
				// 开工具箱/水池角标时才构造，同样零引用）
				ToolHook, ToolPesticide, ToolWater, CameraButton, ToolZoomIn, ToolZoomOut, PoolInfoBtn,
				NewHealthModeIcon,
				ButtonFarm, ButtonMC, ButtonRestaurant, ButtonSuperMarket, ButtonMill1, ButtonWarehouse, ButtonShop,
				ButtonDecorate, NavigationLeftArrow, NavigationRightArrow,
				MsgIcon, PostIcon, InformationIcon, CardsGameIcon, CardsGameActivityIcon, FlowerIcon, GiftIcon,
				HeadBg, TipIcon, SuccessIcon, ErrorIcon, GoldIcon, QB, RPIcon,
				LevelBlue, LevelYellow, ExpBlue, ExpBlueBg, ExpYellow, ExpYellowBg, LevelAndExperienss,
				TalkBoxMy1, TalkBoxHe1, AddHealth, AddAnimationEx, HarvestPlusA, HarvestPlusB,
				LevelUpIcon, MonthEndIcon, MonthEndArrow, NewIconTip, Freegift, FreeGiftAni,
				// #9 光标片：FarmStage.register 直接引用（编译期可达），锚只为
				// 与上两组同表可查
				CursorArrow, CursorHand, CursorHoe, CursorHook, CursorInsect, CursorPesticide,
				CursorWater, CursorWeed, CursorOneClickHand,
				// #18 qui 收尾：qui 皮肤/窗件符号（ButtonDefaultSkin 等皮肤表
				// 静态引用 Table 类，符号本体仍零外部引用，锚进来；
				// TabBg/TabDefault/TabSelected/WindowBg/CloseButton/
				// DataLoading_mc 经 Utils.getClass / ResourceManager 反射构造）
				com.qzone.qui.skins.ButtonSkin, com.qzone.qui.skins.ButtonSelectedSkin,
				com.qzone.qui.skins.ToolTipSkin,
				com.qzone.qui.skins.TextInputSkin, com.qzone.qui.skins.TextInputFocusSkin,
				com.qzone.qui.skins.TabSkin, com.qzone.qui.skins.TabSelectedSkin,
				com.qzone.qui.skins.RadioButtonSkin, com.qzone.qui.skins.RadioButtonSelectedSkin,
				com.qzone.qui.skins.PanelSkin, com.qzone.qui.skins.PanelControlBarSkin, com.qzone.qui.skins.PanelCloseButton,
				// #86 牧场库底座：CheckBox 双态皮肤（CheckBoxDefaultSkin 皮肤表
				// 静态引用，符号本体零外部引用，锚进来）
				com.qzone.qui.skins.CheckBoxSkin, com.qzone.qui.skins.CheckBoxSelectedSkin,
				TabBg, TabDefault, TabSelected, WindowBg, CloseButton, DataLoading_mc,
				// #18 升级弹窗：Update.* 面板符号（LevelUpWindow/LandRender/
				// SeedItemRender 经 Utils.getMaterial 反射构造；landPanel/
				// nextLandPanel/landRender 部署包缺符号，空壳仍锚——
				// Type.resolveClass 可得）
				UpdateBigPanel, UpdateSeedsPanel, UpdateEmptyPanel, UpdateSeedsRender,
				UpdateLandPanel, UpdateNextLandPanel, UpdateLandRender,
				// #300 牧场窝棚升级链：Update.denShedPanel/denShedRender 导出表
				// 实测在（symbols.csv:64/:59）但此前无壳——mc 树 LevelUpWindow/
				// DenShedItemRender 经 MaterialLib.getMaterial 反射构造，缺壳即
				// resolveClass 恒 null 的确定性闪退。同库同组（UpdateBigPanel
				// 组）锚进
				UpdateDenShedPanel, UpdateDenShedRender,
				// #20 friends 片：好友列表面板/行、状态角标、微博开合皮肤、
				// 等级底图与黄钻徽标（getMaterial/getClass/getCachedBitmapData
				// 全反射构造，编译期零引用；Status_7 由精灵插件运行期供类，
				// 部署包无符号、无 shim——getClass null 即原版无插件行为）
				List_Item, List_UI,
				Status_1, Status_2, Status_3, Status_pre, Status_u, Status_z,
				List_Close_WB, List_Open_WB, Status_6,
				Sort0, Sort1, Sort2, Sort3, SortMe,
				VipL1, VipL2, VipL3, VipL4, VipL5, VipL6, VipL7,
				// #21 tasks 片：新手任务书页按钮与任务插图（task_v_2.swf；
				// WelcomeView/WelcomeTaskWindow 经 getMaterial 反射构造、
				// requestClass 类定义探测，编译期零引用，必须锚进来）
				TaskAwokeButton, TaskingButton,
				Task1, Task2, Task3, Task4, Task5, Task6, Task7, Task8, Task9, Task10, Task11,
				// #29 dog 片：狗粮盆双态图与道具边框（DogBowl/DogFoodWindow 经
				// getMaterial/getClass 反射构造，编译期零引用）
				DogFood, DogFoodNull, ItemBorder,
				// #35 shop 片：商店瓦片/买入窗素材符号（ItemBg 系底板、按钮
				// 皮肤、说明面板、种子类型按钮选中皮肤、鱼苗角标与解锁底板、
				// 页签角标——除 ShopFoodMarkIcon/RestaurantMarkIcon/
				// ShopSuperMarketIcon/ActivityMarkIcon/SteperSkin 五枚由
				// CropItem/BuyItemWindow 直接 new（编译期可达）外，其余全反射
				// 构造，零外部引用，必须锚进来）
				ItemBg, ItemBgRed, ItemBgBlack, VipSeedIcon, ShopNewMarkIcon,
				ButtonOrange, ButtonBlue, ShopSeedForm, ShopToolForm, ShopDiyForm,
				SeedTypeBtnSelectedSkin, SeedTypeVipBtnSelectedSkin,
				ShopFoodMarkIcon, RestaurantMarkIcon, ShopSuperMarketIcon, ActivityMarkIcon,
				SteperSkin, ShopTabNewIcon, FishUnlockBg, FishLocked, FishUnlock,
				// #35 shop 片控制器：ModuleShop.onModuleLoadSuccess 经 Utils.
				// getClass("module.shop.ShopController") 反射构造（编译期零引
				// 用）；锚住后 html5 的 ApplicationDomain.hasDefinition 即真，
				// 装配链走通。ShopView/ShopModel/widgets 经本类可达，不入表。
				// eval 无锚（本表 #if !eval，锚机制不动）：旧注「单测以 getClass
				// 恒 null 为前提（ModuleShopTest:41）」已被 #327 类型闭包翻掉
				//（非锚之功）——BuySeedWindowContentTest 引真身 BuySeedWindow，
				// 类经 _parent:ShopView → m_controller:ShopController 进 eval
				// 类型表，getClass 在 eval 也解析成功；ModuleShopTest 已改钉
				// 成功分支（反射串 ↔ 真身类，#37 ModuleWaterTest 同款）。
				module.shop.ShopController,
				// #36 warehouse 片：仓库窗口表单板/卖出锁图标/绿色按钮皮肤/
				// 背包页签/背包关闭钮/鲜花卡片版式与列表条目两皮肤（全反射构
				// 造，零外部引用，必须锚进来）；PackClose 宿主是 farmui2_v_58。
				WarehouseForm, SellLockIcon, ButtonGreen, PackageTab, PackClose,
				FlowerCardUI,
				com.qzone.qui.skins.ListItemOverSkin, com.qzone.qui.skins.ListItemSelectedSkin,
				// #36 warehouse 片控制器：ModuleWarehouse.onModuleLoadSuccess
				// 经 Utils.getClass 反射构造（编译期零引用），锚住后装配链走通；
				// 视图/模型/部件经控制器可达，不入表。eval 无锚（本表
				// #if !eval）：单测以 getClass 恒 null 为前提。
				module.warehouse.bag.MyBagController, module.warehouse.house.WarehouseController,
				// #37 water 片符号：水池底图/石框（WaterPool.createPool 经
				// CommonData.applicationDomain.getDefinition 反射构造）、
				// 水池图 PoolMap、鱼详窗 MCFishTip、可捞旗 HarvestFishFlag、
				// 开池板 WaterOpenBoard、详情窗版面 PoolInfoContent、浪花
				// FishWave_0-3（showWaterFlower 反射构造）——零外部引用，
				// 必须锚进来。WaterLand3/StoneFrame1 宿主是 water_v_5。
				PoolMap, MCFishTip, HarvestFishFlag, WaterOpenBoard, PoolInfoContent,
				FishWave_0, FishWave_1, FishWave_2, FishWave_3, WaterLand3, StoneFrame1,
				// #37 water 片控制器：ModuleWater.onModuleLoadSuccess 经 Utils.
				// getClass("module.water.WaterController") 反射构造（编译期零
				// 引用），锚住后装配链走通；视图/模型/部件经控制器可达，不入
				// 表。eval 无锚（本表 #if !eval）：单测以 getClass 恒 null 为
				// 前提（ModuleWaterTest）。
				module.water.WaterController,
				// #38 decorate 片控制器：ModuleDecorate.onModuleLoadSuccess 经
				// Utils.getClass("module.decorate.DecorateController") 反射构造
				// （编译期零引用），锚住后装配链走通；视图/模型/部件经控制器可
				// 达，不入表。eval 无锚（本表 #if !eval）：单测以 getClass 恒
				// null 为前提（ModuleDecorateTest）。
				module.decorate.DecorateController,
				// #37 鱼动画符号族：17 个鱼动画库（fish_01..17，nc_data.php:7564
				// fish_info asset_id.m）导出的 FS_<型两位>_<档0-2>_<向0|2>（游动/
				// 待机，102 枚）与 FJ_<型>_<档>_<向>（跳跃：全型 _2_2，仅型 1/2/3
				// 另有 _2_0）。FishMover.checkResource/spawn 经
				// ApplicationDomain.hasDefinition/getDefinition（openfl 即
				// Type.resolveClass，只看编译期类表）查名——shim 不注册则鱼永
				// 不生成、捞/喂/偷 hitTest 全打不中；FishMCPoolObjectMgr 按
				// Class 键入池。attempt 1 review 驳回点即此链断裂。鱼型 10 的
				// fish_10.swf 把跳跃符号误导出为 FJ_01_2_2（与 fish_01 撞名，
				// dump_swf.php 可证），同名 shim 只能绑一库，按符号名归
				// fish_01（deviations 候选）。
				FS_01_2_0, FS_01_1_0, FS_01_0_0, FS_01_2_2, FS_01_1_2, FS_01_0_2, FJ_01_2_0, FJ_01_2_2,
				FS_02_2_0, FS_02_1_0, FS_02_0_0, FS_02_2_2, FS_02_1_2, FS_02_0_2, FJ_02_2_0, FJ_02_2_2,
				FS_03_2_0, FS_03_1_0, FS_03_0_0, FS_03_2_2, FS_03_1_2, FS_03_0_2, FJ_03_2_0, FJ_03_2_2,
				FS_04_2_0, FS_04_1_0, FS_04_0_0, FS_04_2_2, FS_04_1_2, FS_04_0_2, FJ_04_2_2,
				FS_05_2_0, FS_05_1_0, FS_05_0_0, FS_05_2_2, FS_05_1_2, FS_05_0_2, FJ_05_2_2,
				FS_06_2_0, FS_06_1_0, FS_06_0_0, FS_06_2_2, FS_06_1_2, FS_06_0_2, FJ_06_2_2,
				FS_07_2_0, FS_07_1_0, FS_07_0_0, FS_07_2_2, FS_07_1_2, FS_07_0_2, FJ_07_2_2,
				FS_08_2_0, FS_08_1_0, FS_08_0_0, FS_08_2_2, FS_08_1_2, FS_08_0_2, FJ_08_2_2,
				FS_09_2_0, FS_09_1_0, FS_09_0_0, FS_09_2_2, FS_09_1_2, FS_09_0_2, FJ_09_2_2,
				FS_10_2_0, FS_10_1_0, FS_10_0_0, FS_10_2_2, FS_10_1_2, FS_10_0_2,
				FS_11_2_0, FS_11_1_0, FS_11_0_0, FS_11_2_2, FS_11_1_2, FS_11_0_2, FJ_11_2_2,
				FS_12_2_0, FS_12_1_0, FS_12_0_0, FS_12_2_2, FS_12_1_2, FS_12_0_2, FJ_12_2_2,
				FS_13_2_0, FS_13_1_0, FS_13_0_0, FS_13_2_2, FS_13_1_2, FS_13_0_2, FJ_13_2_2,
				FS_14_2_0, FS_14_1_0, FS_14_0_0, FS_14_2_2, FS_14_1_2, FS_14_0_2, FJ_14_2_2,
				FS_15_2_0, FS_15_1_0, FS_15_0_0, FS_15_2_2, FS_15_1_2, FS_15_0_2, FJ_15_2_2,
				FS_16_2_0, FS_16_1_0, FS_16_0_0, FS_16_2_2, FS_16_1_2, FS_16_0_2, FJ_16_2_2,
				FS_17_2_0, FS_17_1_0, FS_17_0_0, FS_17_2_2, FS_17_1_2, FS_17_0_2, FJ_17_2_2,
				// #37 鱼苗图标：fish_seed_01..17（fish_info asset_id.s）各导出
				// 单符号 Fish_<型>。PoolInfoWindow.onLoaded 经 Utils.getMaterial、
				// MaterialProxy ITEM_TYPE_FISH 经 requestClass（getFishName）
				// 反射构造。
				Fish_1, Fish_2, Fish_3, Fish_4, Fish_5, Fish_6, Fish_7, Fish_8, Fish_9,
				Fish_10, Fish_11, Fish_12, Fish_13, Fish_14, Fish_15, Fish_16, Fish_17,
				// #37 喂鱼食族（宿主 Fertilizer_v_7，secondList id="Fertilizer"）：
				// FishFoodEffect 喂食特效（FishMover.playFeedEffect 的
				// Utils.getMaterial）、FishFood_1-4 鱼食道具图（MaterialProxy
				// requestClass——shim 缺席时 requestClass 的 COMPLETE 重试会
				// 打转，见 RSLManager.requestClass）、Cursor_FishFood_1-4 光标
				// （CursorTool）。库内其余符号属 tools/dogs 模块，后续 issue。
				FishFoodEffect, FishFood_1, FishFood_2, FishFood_3, FishFood_4,
				Cursor_FishFood_1, Cursor_FishFood_2, Cursor_FishFood_3, Cursor_FishFood_4,
				// #41 窗口框架片符号：确认窗图标（ConfirmWindow.customizeIcon
				// getMaterial）、验证码窗体版面（ValidateCodeWindow.init
				// getMaterial）、黑土升级分享板（UpgradeBlackWindow 构造器
				// getMaterial）——宿主 farmui 系、全反射构造，零外部引用；
				// redUpBanner（@:native 小写原名）宿主 redUpBanner_v_2、
				// RequestError 四图（BitmapData 路径）宿主 RequestError_2，
				// 均经 requestClass/getMaterial 反射构造。两库非预载，
				// bind/bindBitmap 按需拉起（见 ensureLibraryLoaded）
				ConfirmIcon, ValidateCodeContent, BlackUpgradeShare, RedUpBanner,
				RequestErrorBG, RequestErrorZZ, RequestErrorHP, RequestErrorFZ,
				// #42 提示片：TipBg 提示底板（MouseTip/CropInfoTip/DiyMouseTip/
				// HistoryItemTip 经 Utils.getMaterial 反射构造）与 FarmInfoPlus
				// 地块信息提示版面（LandInfoTip 同款；原版类体长在该 swf 的
				// DoABC2，方法按 ABC 字节码复原，见类头）——宿主都是
				// farmui_full_v_40，零外部引用，必须锚进来。
				TipBg, FarmInfoPlus,
				// #43 引导片：GameGuide ctor 经 Utils.getMaterial("Arrow") 反射
				// 构造的引导箭头（farmui2_v_58，零外部引用）
				Arrow,
				// #124 新手礼包片：礼包窗素材符号（Renewal 续约按钮/VipIcon
				// 黄钻徽标位图——GiftWindow.init 经 getMaterial/getClass 反射
				// 构造，宿主 farmui_full_v_40；Fertilizer 化肥道具图——
				// MaterialProxy TOOL 路由 requestClass，宿主 Fertilizer_v_7；
				// Crop_7_Seed 番茄苗图——MaterialProxy SEED 路由，宿主同名
				// 作物分档库）——全反射构造，零外部引用，必须锚进来
				Renewal, VipIcon, Fertilizer, Crop_7_Seed,
				// #322 道具/武器符号片：GetCropID._toolList 素材名族（各档
				// 化肥/有机肥/翻倍卡/狗粮——MaterialProxy.setTool 经
				// requestClass(变量名,…) 取用，SymbolShimCoverageTest 的字面量
				// 扫描扫不到的覆盖门盲区；缺 shim 即背包/商店图标静默空白）与
				// _toolList 外两个 Tin 符号（issue 点名名单），宿主都是
				// Fertilizer_v_7；武器小图标族 Weapon_Icon_Small_1-7（
				// MaterialProxy.setWeapon 的 setMaterialByName 反射取图，无
				// Sprite 回落），宿主 weapon1-7 各库——全反射构造，零外部
				// 引用，必须锚进来。对账门 test/ToolMaterialLibrariesTest.hx；
				// _toolList 另四名（FriendManure/HitDogStick/BetterSpraying/
				// FertilizerMagic）部署包无宿主 swf，豁免登记在该测试内
				FertilizerFast, FertilizerVeryFast, FertilizerVeryVeryFast,
				FertilizerFastP, FertilizerVeryFastP, FertilizerVeryVeryFastP,
				OrganicFertilizer1, OrganicFertilizer2, OrganicFertilizer3, OrganicFertilizer4,
				OrganicFertilizer2Ex, OrganicFertilizer3Ex, OrganicFertilizer4Ex,
				DoubleCardItem, ShopDogFood, ShopDogFood7Days,
				FertilizerFastTin, FertilizerVeryFastTin,
				Weapon_Icon_Small_1, Weapon_Icon_Small_2, Weapon_Icon_Small_3, Weapon_Icon_Small_4,
				Weapon_Icon_Small_5, Weapon_Icon_Small_6, Weapon_Icon_Small_7,
				// #289 领奖窗/公告窗符号片：经验/金币奖励图标（MaterialProxy
				// setExp/setGold 经 setChildObjectByMaterialName 反射构造，
				// shim 缺席即领奖窗图标空白）与系统公告窗背景（PostWindow
				// 构造器 getClass 反射取用）——宿主都是 farmui_full_v_40，
				// 零外部引用，必须锚进来
				ExpIcon, GoldCardsGame, PostWindowBG,
				// #139 种子物料链全族：allcrops 目录 Crop_<id>_Seed.swf 762 个
				// （repertory_getuserseed.php:11 背包种子 $key<2000 的完整域）。
				// MaterialProxy ITEM_TYPE_SEED 经 requestClass(getSeedName(cId))
				// 反射构造（MaterialProxy.hx:120），编译期零引用，必须锚进来
				// ——缺哪个 id 的 shim，那个 id 的背包种子瓦就停在「加载中」且
				// 点击被 PackItem 守卫吞掉（issue #139）。Crop_2_Seed（上文
				// 作物分档组）/Crop_7_Seed（#124 礼包组）是先行条目，不重复；
				// 三件套对账门 test/SeedMaterialLibrariesTest.hx，生成器
				// tools/gen_seed_shims.py
				Crop_1_Seed, Crop_3_Seed, Crop_4_Seed, Crop_5_Seed, Crop_6_Seed, Crop_8_Seed,
				Crop_9_Seed, Crop_10_Seed, Crop_11_Seed, Crop_13_Seed, Crop_14_Seed, Crop_15_Seed,
				Crop_16_Seed, Crop_17_Seed, Crop_18_Seed, Crop_19_Seed, Crop_20_Seed, Crop_21_Seed,
				Crop_22_Seed, Crop_23_Seed, Crop_24_Seed, Crop_25_Seed, Crop_26_Seed, Crop_27_Seed,
				Crop_28_Seed, Crop_29_Seed, Crop_30_Seed, Crop_31_Seed, Crop_32_Seed, Crop_33_Seed,
				Crop_34_Seed, Crop_35_Seed, Crop_36_Seed, Crop_37_Seed, Crop_38_Seed, Crop_39_Seed,
				Crop_40_Seed, Crop_41_Seed, Crop_42_Seed, Crop_43_Seed, Crop_44_Seed, Crop_45_Seed,
				Crop_46_Seed, Crop_47_Seed, Crop_48_Seed, Crop_49_Seed, Crop_50_Seed, Crop_51_Seed,
				Crop_52_Seed, Crop_53_Seed, Crop_54_Seed, Crop_55_Seed, Crop_56_Seed, Crop_57_Seed,
				Crop_58_Seed, Crop_59_Seed, Crop_60_Seed, Crop_61_Seed, Crop_62_Seed, Crop_63_Seed,
				Crop_64_Seed, Crop_65_Seed, Crop_66_Seed, Crop_67_Seed, Crop_68_Seed, Crop_69_Seed,
				Crop_70_Seed, Crop_71_Seed, Crop_72_Seed, Crop_73_Seed, Crop_74_Seed, Crop_75_Seed,
				Crop_76_Seed, Crop_77_Seed, Crop_78_Seed, Crop_79_Seed, Crop_80_Seed, Crop_81_Seed,
				Crop_82_Seed, Crop_83_Seed, Crop_84_Seed, Crop_85_Seed, Crop_86_Seed, Crop_87_Seed,
				Crop_88_Seed, Crop_89_Seed, Crop_90_Seed, Crop_91_Seed, Crop_92_Seed, Crop_93_Seed,
				Crop_94_Seed, Crop_95_Seed, Crop_96_Seed, Crop_97_Seed, Crop_98_Seed, Crop_99_Seed,
				Crop_100_Seed, Crop_101_Seed, Crop_102_Seed, Crop_103_Seed, Crop_104_Seed, Crop_105_Seed,
				Crop_106_Seed, Crop_107_Seed, Crop_108_Seed, Crop_109_Seed, Crop_110_Seed, Crop_111_Seed,
				Crop_112_Seed, Crop_113_Seed, Crop_114_Seed, Crop_115_Seed, Crop_116_Seed, Crop_117_Seed,
				Crop_118_Seed, Crop_119_Seed, Crop_121_Seed, Crop_122_Seed, Crop_123_Seed, Crop_124_Seed,
				Crop_125_Seed, Crop_126_Seed, Crop_127_Seed, Crop_128_Seed, Crop_129_Seed, Crop_130_Seed,
				Crop_131_Seed, Crop_132_Seed, Crop_133_Seed, Crop_134_Seed, Crop_135_Seed, Crop_136_Seed,
				Crop_137_Seed, Crop_138_Seed, Crop_139_Seed, Crop_140_Seed, Crop_141_Seed, Crop_142_Seed,
				Crop_143_Seed, Crop_144_Seed, Crop_145_Seed, Crop_146_Seed, Crop_147_Seed, Crop_148_Seed,
				Crop_150_Seed, Crop_151_Seed, Crop_152_Seed, Crop_153_Seed, Crop_154_Seed, Crop_158_Seed,
				Crop_159_Seed, Crop_160_Seed, Crop_161_Seed, Crop_162_Seed, Crop_163_Seed, Crop_164_Seed,
				Crop_165_Seed, Crop_166_Seed, Crop_167_Seed, Crop_168_Seed, Crop_169_Seed, Crop_170_Seed,
				Crop_171_Seed, Crop_172_Seed, Crop_173_Seed, Crop_174_Seed, Crop_175_Seed, Crop_176_Seed,
				Crop_177_Seed, Crop_178_Seed, Crop_179_Seed, Crop_180_Seed, Crop_181_Seed, Crop_182_Seed,
				Crop_183_Seed, Crop_184_Seed, Crop_185_Seed, Crop_186_Seed, Crop_187_Seed, Crop_188_Seed,
				Crop_189_Seed, Crop_190_Seed, Crop_191_Seed, Crop_192_Seed, Crop_193_Seed, Crop_194_Seed,
				Crop_195_Seed, Crop_197_Seed, Crop_198_Seed, Crop_200_Seed, Crop_201_Seed, Crop_202_Seed,
				Crop_203_Seed, Crop_204_Seed, Crop_205_Seed, Crop_206_Seed, Crop_207_Seed, Crop_208_Seed,
				Crop_209_Seed, Crop_210_Seed, Crop_211_Seed, Crop_212_Seed, Crop_218_Seed, Crop_219_Seed,
				Crop_220_Seed, Crop_221_Seed, Crop_222_Seed, Crop_223_Seed, Crop_224_Seed, Crop_225_Seed,
				Crop_226_Seed, Crop_227_Seed, Crop_228_Seed, Crop_229_Seed, Crop_230_Seed, Crop_231_Seed,
				Crop_232_Seed, Crop_233_Seed, Crop_234_Seed, Crop_235_Seed, Crop_236_Seed, Crop_237_Seed,
				Crop_238_Seed, Crop_239_Seed, Crop_240_Seed, Crop_241_Seed, Crop_242_Seed, Crop_243_Seed,
				Crop_244_Seed, Crop_245_Seed, Crop_246_Seed, Crop_247_Seed, Crop_249_Seed, Crop_250_Seed,
				Crop_251_Seed, Crop_253_Seed, Crop_256_Seed, Crop_257_Seed, Crop_258_Seed, Crop_259_Seed,
				Crop_260_Seed, Crop_262_Seed, Crop_263_Seed, Crop_264_Seed, Crop_265_Seed, Crop_266_Seed,
				Crop_267_Seed, Crop_268_Seed, Crop_269_Seed, Crop_301_Seed, Crop_302_Seed, Crop_303_Seed,
				Crop_304_Seed, Crop_305_Seed, Crop_306_Seed, Crop_308_Seed, Crop_309_Seed, Crop_310_Seed,
				Crop_311_Seed, Crop_312_Seed, Crop_313_Seed, Crop_314_Seed, Crop_315_Seed, Crop_316_Seed,
				Crop_317_Seed, Crop_318_Seed, Crop_319_Seed, Crop_320_Seed, Crop_321_Seed, Crop_322_Seed,
				Crop_323_Seed, Crop_324_Seed, Crop_325_Seed, Crop_326_Seed, Crop_327_Seed, Crop_328_Seed,
				Crop_329_Seed, Crop_330_Seed, Crop_332_Seed, Crop_333_Seed, Crop_334_Seed, Crop_335_Seed,
				Crop_336_Seed, Crop_337_Seed, Crop_338_Seed, Crop_339_Seed, Crop_340_Seed, Crop_341_Seed,
				Crop_342_Seed, Crop_343_Seed, Crop_344_Seed, Crop_345_Seed, Crop_346_Seed, Crop_347_Seed,
				Crop_348_Seed, Crop_349_Seed, Crop_350_Seed, Crop_351_Seed, Crop_352_Seed, Crop_353_Seed,
				Crop_354_Seed, Crop_355_Seed, Crop_356_Seed, Crop_357_Seed, Crop_358_Seed, Crop_359_Seed,
				Crop_360_Seed, Crop_361_Seed, Crop_362_Seed, Crop_363_Seed, Crop_364_Seed, Crop_365_Seed,
				Crop_366_Seed, Crop_367_Seed, Crop_370_Seed, Crop_371_Seed, Crop_375_Seed, Crop_376_Seed,
				Crop_377_Seed, Crop_378_Seed, Crop_379_Seed, Crop_380_Seed, Crop_381_Seed, Crop_382_Seed,
				Crop_383_Seed, Crop_384_Seed, Crop_385_Seed, Crop_386_Seed, Crop_387_Seed, Crop_388_Seed,
				Crop_389_Seed, Crop_390_Seed, Crop_391_Seed, Crop_392_Seed, Crop_393_Seed, Crop_395_Seed,
				Crop_396_Seed, Crop_397_Seed, Crop_398_Seed, Crop_399_Seed, Crop_400_Seed, Crop_401_Seed,
				Crop_402_Seed, Crop_403_Seed, Crop_404_Seed, Crop_405_Seed, Crop_406_Seed, Crop_407_Seed,
				Crop_408_Seed, Crop_409_Seed, Crop_410_Seed, Crop_411_Seed, Crop_412_Seed, Crop_413_Seed,
				Crop_415_Seed, Crop_416_Seed, Crop_417_Seed, Crop_418_Seed, Crop_419_Seed, Crop_423_Seed,
				Crop_424_Seed, Crop_425_Seed, Crop_426_Seed, Crop_427_Seed, Crop_428_Seed, Crop_429_Seed,
				Crop_430_Seed, Crop_431_Seed, Crop_433_Seed, Crop_434_Seed, Crop_435_Seed, Crop_436_Seed,
				Crop_437_Seed, Crop_438_Seed, Crop_439_Seed, Crop_440_Seed, Crop_441_Seed, Crop_442_Seed,
				Crop_443_Seed, Crop_444_Seed, Crop_445_Seed, Crop_446_Seed, Crop_447_Seed, Crop_448_Seed,
				Crop_449_Seed, Crop_450_Seed, Crop_451_Seed, Crop_452_Seed, Crop_453_Seed, Crop_454_Seed,
				Crop_455_Seed, Crop_456_Seed, Crop_457_Seed, Crop_458_Seed, Crop_459_Seed, Crop_460_Seed,
				Crop_461_Seed, Crop_463_Seed, Crop_465_Seed, Crop_468_Seed, Crop_469_Seed, Crop_470_Seed,
				Crop_471_Seed, Crop_472_Seed, Crop_490_Seed, Crop_491_Seed, Crop_501_Seed, Crop_502_Seed,
				Crop_503_Seed, Crop_504_Seed, Crop_505_Seed, Crop_507_Seed, Crop_508_Seed, Crop_509_Seed,
				Crop_510_Seed, Crop_511_Seed, Crop_512_Seed, Crop_513_Seed, Crop_514_Seed, Crop_515_Seed,
				Crop_516_Seed, Crop_517_Seed, Crop_518_Seed, Crop_519_Seed, Crop_520_Seed, Crop_521_Seed,
				Crop_522_Seed, Crop_523_Seed, Crop_524_Seed, Crop_525_Seed, Crop_526_Seed, Crop_527_Seed,
				Crop_528_Seed, Crop_529_Seed, Crop_530_Seed, Crop_533_Seed, Crop_534_Seed, Crop_535_Seed,
				Crop_536_Seed, Crop_538_Seed, Crop_539_Seed, Crop_542_Seed, Crop_543_Seed, Crop_545_Seed,
				Crop_557_Seed, Crop_558_Seed, Crop_559_Seed, Crop_560_Seed, Crop_561_Seed, Crop_562_Seed,
				Crop_563_Seed, Crop_564_Seed, Crop_565_Seed, Crop_566_Seed, Crop_567_Seed, Crop_568_Seed,
				Crop_569_Seed, Crop_570_Seed, Crop_571_Seed, Crop_572_Seed, Crop_573_Seed, Crop_574_Seed,
				Crop_575_Seed, Crop_576_Seed, Crop_577_Seed, Crop_578_Seed, Crop_579_Seed, Crop_580_Seed,
				Crop_581_Seed, Crop_582_Seed, Crop_583_Seed, Crop_584_Seed, Crop_585_Seed, Crop_586_Seed,
				Crop_600_Seed, Crop_601_Seed, Crop_602_Seed, Crop_603_Seed, Crop_604_Seed, Crop_605_Seed,
				Crop_606_Seed, Crop_607_Seed, Crop_608_Seed, Crop_609_Seed, Crop_610_Seed, Crop_611_Seed,
				Crop_612_Seed, Crop_613_Seed, Crop_614_Seed, Crop_615_Seed, Crop_616_Seed, Crop_617_Seed,
				Crop_618_Seed, Crop_619_Seed, Crop_620_Seed, Crop_621_Seed, Crop_622_Seed, Crop_623_Seed,
				Crop_624_Seed, Crop_625_Seed, Crop_626_Seed, Crop_627_Seed, Crop_700_Seed, Crop_702_Seed,
				Crop_703_Seed, Crop_704_Seed, Crop_706_Seed, Crop_707_Seed, Crop_708_Seed, Crop_709_Seed,
				Crop_710_Seed, Crop_711_Seed, Crop_712_Seed, Crop_713_Seed, Crop_714_Seed, Crop_715_Seed,
				Crop_716_Seed, Crop_717_Seed, Crop_718_Seed, Crop_719_Seed, Crop_720_Seed, Crop_721_Seed,
				Crop_722_Seed, Crop_723_Seed, Crop_724_Seed, Crop_725_Seed, Crop_726_Seed, Crop_727_Seed,
				Crop_728_Seed, Crop_729_Seed, Crop_730_Seed, Crop_731_Seed, Crop_732_Seed, Crop_733_Seed,
				Crop_734_Seed, Crop_735_Seed, Crop_736_Seed, Crop_737_Seed, Crop_738_Seed, Crop_739_Seed,
				Crop_740_Seed, Crop_741_Seed, Crop_742_Seed, Crop_743_Seed, Crop_744_Seed, Crop_745_Seed,
				Crop_746_Seed, Crop_747_Seed, Crop_749_Seed, Crop_750_Seed, Crop_751_Seed, Crop_752_Seed,
				Crop_753_Seed, Crop_754_Seed, Crop_757_Seed, Crop_758_Seed, Crop_759_Seed, Crop_760_Seed,
				Crop_761_Seed, Crop_762_Seed, Crop_763_Seed, Crop_764_Seed, Crop_765_Seed, Crop_766_Seed,
				Crop_767_Seed, Crop_768_Seed, Crop_769_Seed, Crop_770_Seed, Crop_771_Seed, Crop_772_Seed,
				Crop_773_Seed, Crop_774_Seed, Crop_775_Seed, Crop_776_Seed, Crop_778_Seed, Crop_779_Seed,
				Crop_780_Seed, Crop_781_Seed, Crop_783_Seed, Crop_790_Seed, Crop_791_Seed, Crop_792_Seed,
				Crop_793_Seed, Crop_794_Seed, Crop_795_Seed, Crop_796_Seed, Crop_797_Seed, Crop_798_Seed,
				Crop_799_Seed, Crop_800_Seed, Crop_801_Seed, Crop_802_Seed, Crop_803_Seed, Crop_804_Seed,
				Crop_805_Seed, Crop_806_Seed, Crop_807_Seed, Crop_808_Seed, Crop_809_Seed, Crop_813_Seed,
				Crop_814_Seed, Crop_815_Seed, Crop_816_Seed, Crop_817_Seed, Crop_818_Seed, Crop_819_Seed,
				Crop_820_Seed, Crop_821_Seed, Crop_822_Seed, Crop_823_Seed, Crop_824_Seed, Crop_825_Seed,
				Crop_826_Seed, Crop_827_Seed, Crop_828_Seed, Crop_829_Seed, Crop_830_Seed, Crop_831_Seed,
				Crop_832_Seed, Crop_833_Seed, Crop_834_Seed, Crop_835_Seed, Crop_848_Seed, Crop_849_Seed,
				Crop_850_Seed, Crop_851_Seed, Crop_852_Seed, Crop_853_Seed, Crop_854_Seed, Crop_855_Seed,
				Crop_856_Seed, Crop_857_Seed, Crop_858_Seed, Crop_859_Seed, Crop_861_Seed, Crop_862_Seed,
				Crop_863_Seed, Crop_864_Seed, Crop_865_Seed, Crop_866_Seed, Crop_871_Seed, Crop_883_Seed,
				Crop_884_Seed, Crop_887_Seed, Crop_888_Seed, Crop_889_Seed, Crop_890_Seed, Crop_894_Seed,
				Crop_895_Seed, Crop_896_Seed, Crop_897_Seed, Crop_898_Seed, Crop_899_Seed, Crop_900_Seed,
				Crop_901_Seed, Crop_902_Seed, Crop_903_Seed, Crop_904_Seed, Crop_905_Seed, Crop_906_Seed,
				Crop_907_Seed, Crop_908_Seed, Crop_909_Seed, Crop_910_Seed, Crop_911_Seed, Crop_912_Seed,
				Crop_913_Seed, Crop_914_Seed, Crop_915_Seed, Crop_916_Seed, Crop_917_Seed, Crop_918_Seed,
				Crop_919_Seed, Crop_920_Seed, Crop_921_Seed, Crop_922_Seed, Crop_923_Seed, Crop_924_Seed,
				Crop_933_Seed, Crop_934_Seed, Crop_935_Seed, Crop_936_Seed, Crop_937_Seed, Crop_938_Seed,
				Crop_939_Seed, Crop_940_Seed, Crop_941_Seed, Crop_942_Seed, Crop_951_Seed, Crop_952_Seed,
				Crop_953_Seed, Crop_954_Seed, Crop_955_Seed, Crop_956_Seed, Crop_1000_Seed, Crop_1001_Seed,
				Crop_1002_Seed, Crop_1003_Seed, Crop_1004_Seed, Crop_1005_Seed, Crop_1006_Seed, Crop_1007_Seed,
				Crop_1008_Seed, Crop_1009_Seed, Crop_1010_Seed, Crop_1011_Seed, Crop_1012_Seed, Crop_1013_Seed,
				Crop_1014_Seed, Crop_1015_Seed, Crop_1016_Seed, Crop_1017_Seed, Crop_1018_Seed, Crop_1019_Seed,
				Crop_1020_Seed, Crop_1021_Seed, Crop_1022_Seed, Crop_1023_Seed, Crop_1024_Seed, Crop_1025_Seed,
				Crop_1026_Seed, Crop_1027_Seed, Crop_1028_Seed, Crop_1029_Seed, Crop_1030_Seed, Crop_1031_Seed,
				Crop_1032_Seed, Crop_1033_Seed, Crop_1034_Seed, Crop_1035_Seed, Crop_1036_Seed, Crop_1037_Seed,
				Crop_1038_Seed, Crop_1039_Seed, Crop_1040_Seed, Crop_1041_Seed, Crop_1042_Seed, Crop_1043_Seed,
				Crop_1044_Seed, Crop_1045_Seed, Crop_1046_Seed, Crop_1047_Seed, Crop_1048_Seed, Crop_1050_Seed,
				Crop_1052_Seed, Crop_1053_Seed, Crop_1054_Seed, Crop_1055_Seed, Crop_1056_Seed, Crop_1057_Seed,
				Crop_1058_Seed, Crop_1063_Seed, Crop_1064_Seed, Crop_1202_Seed, Crop_1203_Seed, Crop_1204_Seed,
				Crop_1205_Seed, Crop_1206_Seed, Crop_1207_Seed, Crop_1208_Seed,
				// #143 农场刷新按钮（port 层偏差，issue #120）：shim.RefreshButton
				// 直构 List_Refresh_btn（编译期可达），锚只为与上组同表可查
				List_Refresh_btn,
				// #247 野外壳：FarmApplication.hx:273/module.Main.hx:132 经
				// Utils.getClass("wild.com.Shell.WildShell") 反射拉起野兽壳
				// （编译期零引用——@:keep 无锚也保不了类进产物，in-pipeline
				// 探针实证）。壳族 16 类经本类方法体传递可达（init→CmdSetup
				// →FarmStage/WildAnimal/CropLoader/ModuleManager 链），不入
				// 表；撞名裁决（issue #247）由农场壳持原始反射名。eval 无锚
				// （本表 #if !eval）：单测以 getClass 恒 null 为前提。
				wild.com.shell.WildShell,
				// #302 飞机撒肥链（plane_v_0.swf，secondList 键 "plane"，
				// nc_addon.php:289）：PlaneWindow 撒肥确认窗
				//（FarmLandController.hx:410 requestClass/:307 getMaterial）、
				// PlaneAnimation 飞过动画（FarmLandsView.hx:211）、
				// LandCropEffect 地块全熟特效（:697）——全反射构造，零外部
				// 引用，必须锚进来；三符号的机器门
				// test/PlaneMaterialLibrariesTest.hx（#289 曾按「库未入库」
				// 白名单登记，随本入库摘除）
				PlaneWindow, PlaneAnimation, LandCropEffect,
				// #513 牧场启动链文档类：FarmWorld.addMain（src/FarmWorld.hx
				// 的 getClassInstance("module.Master2")）反射实例化。本单不接
				// 入口——无人 new FarmWorld，类是死码，其对 module.Master2 的
				// import 拉不动编译图（module.Main 走 FarmLite 直引的先例在
				// 此不成立），反射要可解只能锚进本表；mc 主树（mc/view 等已译
				// 件）经 Master2 字段/方法体传递可达，不入表
				module.Master2,
				// #515 牧场同名素材缺口补漏：ErrorFloatWindow——mc 树
				// MainCommand.hx:3250 经 getFloatTip(param1, "ErrorFloatWindow")
				// 间接取材（真正取材点 :541 的 getMaterial(param2)；#305 字面量
				// 门只认 getMaterial/getClass 直接字面量，参数直传漏网），反射
				// 零编译期引用必须锚；DceAnchorPasture 块是 gen_pasture_symbol_
				// shims.py 整体重写物（勿手改），本条锚进主表
				ErrorFloatWindow
			];
			// #215 生长档族锚分块（原单数组并进全族后达 3918 条类引用，本文件
			// 的 cpp 成为巨型 TU，NDK clang-17 编 ~60s 后确定性段错误、android
			// CI 红；1138 条时代 green）：2785 条族锚按类名序拆进
			// src/shim/DceAnchorCropStage*.hx 每块 ≤800（机械生成
			// gen_crop_stage_shims.py，块满另开新块、在此循环补引用）。dce 链
			// 同形分层：本方法启动链必达，消费各块 entries() 的返回值——块内
			// 锚数组因「被调用的方法体」进 -dce full 产物（零引用代码不进产物，
			// 见上 dceAnchor 头注），族内 shim 各自 @:keep 保命
			for (chunkEntries in [
				DceAnchorCropStage1.entries(),
				DceAnchorCropStage2.entries(),
				DceAnchorCropStage3.entries(),
				DceAnchorCropStage4.entries(),
				// #245 签到翻牌族（手写 12 条：CardsGameController 休眠交付
				// 零引用 + 11 个素材符号 shim，见该块头注）
				DceAnchorCardsGame.entries(),
				// #246 快速拍照/健康模式族（手写 5 条：两控制器休眠交付
				// 零引用 + 入口壳 + 2 个素材符号 shim，见该块头注）
				DceAnchorQuickShoot.entries(),
				// #301 看门狗矢量符号双族（机械生成 58 条：FDog<num> 场景矢量
				// 档 + Dog<num> 小店立绘档——狗静默消失的反射名实体，见该块头注）
				DceAnchorDogs.entries(),
				// #305 牧场符号 shim 族（机械生成 178 条：mc/wild 反射字面量普查全量——独立符号 115 + 白名单逐号族 61 + MaoPaoFlag/Navigate 补锚，见该块头注）
				DceAnchorPasture.entries()
			]) {
				dceAnchor = dceAnchor.concat(chunkEntries);
			}
		}
#end
#if eval
		// eval 单测（test.hxml 无 -lib swf）：无库可查，保持空剪辑并留痕，
		// 不抛——原版纯符号构造也不抛
		trace("SymbolClass: eval 目标无库 " + libraryId + ":" + symbolName);
#else
		if (Std.isOfType(target, MovieClip)) {
			// 时间轴已挂上（同库第二只起）跳过；SimpleButton 无 __timeline，
			// 恒走绑定（构造器每实例一次，不存在二次绑定）
			var mc:MovieClip = cast target;
			if (@:privateAccess mc.__timeline != null) {
				// #107 九宫格补偿：经库实例化进来的实例（super() 消费
				// Sprite.__constructor 已挂好时间轴）也走这条早退路径，
				// 补偿在此登记（幂等，非 scale9 符号零行为改变）
				Scale9Skin.compensate(mc, libraryId, symbolName);
				// issue #450 就绪登记：这条早退是经库实例化（Assets.
				// getMovieClip → Sprite.__constructor 在 super() 已挂好
				// 时间轴）的唯一记录点——attach 里的同名早退被本方法预检
				// 短路、实际到不了；不在这里登记的话，首次经库实例化出来
				// 的符号永不进账，瓦片快路径对它们永不生效
				recordSymbolReady(symbolName);
				return;
			}
		}
		// Assets.getLibrary 静态类型是 lime 的 AssetLibrary（无 bind）；
		// 本流水线的库实例都是 openfl 侧库（AnimateLibrary），收窄后走
		// openfl AssetLibrary.bind（AnimateLibrary 覆写）
		var library:AssetLibrary = cast Assets.getLibrary(libraryId);
		if (library != null) {
			attach(library, libraryId, symbolName, target);
			return;
		}
		pending.push({libraryId: libraryId, symbolName: symbolName, target: target, after: []});
		DiagLog.assetPending(libraryId, symbolName); // PORT-NOTE: 诊断打点，不改行为（// issue #184）——待绑入队（RSLManager.hx:126 的 issue 验收样例）
		ensureLibraryLoaded(libraryId);
#end
	}

	// 按需拉起（bind/bindBitmap 共用）：完成回调里按注册名重取库实例、
	// 冲刷两队列——剪辑队列 attach + after 重放，位图队列拷像素；失败按
	// 原版「类不存在」处理留痕丢弃。onComplete 后该库已在 Assets 里，迟来
	// 的 bind 走同步路径
	private static function ensureLibraryLoaded(libraryId:String):Void {
		for (id in loadingLibraries) {
			if (id == libraryId) {
				return;
			}
		}
		loadingLibraries.push(libraryId);
		// PORT-NOTE: 诊断打点，不改行为（// issue #275）——下面两个闭包挂在
		// lime Future 上（Assets.loadLibrary → lime 派发链无 catch），异常不经
		// LoaderInfo 钩子：经 guardNative 落 CAT_CRASH 后原样重抛。#274 真机
		// 闪退链（库完成回调冲 pending 队列 → afterAttach 重放 → createPanel
		// 裸取子件 null.addEventListener）正是这条缝，当时零记录。
		Assets.loadLibrary(libraryId).onComplete(function(lib:AssetLibrary):Void {
			DiagLog.guardNative(function():Void {
				DiagLog.assetLibraryLoaded(libraryId); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
				loadingLibraries = [for (id in loadingLibraries) if (id != libraryId) id];
				// 该库这一批等绑的目标全部挂上；再进来的 bind 走上面的同步路径
				var stillQueued:Array<{libraryId:String, symbolName:String, target:DisplayObject, after:Array<MovieClip->Void>}> = [];
				for (entry in pending) {
					if (entry.libraryId == libraryId) {
						attach(lib, entry.libraryId, entry.symbolName, entry.target);
						// 待绑窗口里登记的写按登记序重放一次（见 afterAttach）；
						// after 只会是 MovieClip 路径登记的（SimpleButton 目标恒空）
						for (fn in entry.after) {
							fn(cast entry.target);
						}
					} else {
						stillQueued.push(entry);
					}
				}
				pending = stillQueued;
				var stillBitmaps:Array<{libraryId:String, symbolName:String, target:BitmapData}> = [];
				for (entry in pendingBitmaps) {
					if (entry.libraryId == libraryId) {
						copyBitmapSymbol(libraryId, entry.symbolName, entry.target);
					} else {
						stillBitmaps.push(entry);
					}
				}
				pendingBitmaps = stillBitmaps;
			});
		}).onError(function(err:Dynamic):Void {
			DiagLog.guardNative(function():Void {
				// 库拉不起来（未声明/文件缺失）：按原版「类不存在」处理，留痕不抛；
				// 空剪辑上登记的写无对象可作用，随条目一并丢弃
				trace("SymbolClass: 库加载失败 " + libraryId + " (" + Std.string(err) + ")");
				DiagLog.assetLibraryFailed(libraryId, err); // PORT-NOTE: 诊断打点，不改行为（// issue #184）——原 trace 保留（trace 钩子会另记一行 CAT_TRACE）
				loadingLibraries = [for (id in loadingLibraries) if (id != libraryId) id];
				pending = [for (entry in pending) if (entry.libraryId != libraryId) entry];
				pendingBitmaps = [for (entry in pendingBitmaps) if (entry.libraryId != libraryId) entry];
			});
		});
	}

	private static function attach(library:AssetLibrary, libraryId:String, symbolName:String, target:DisplayObject):Void {
		DiagLog.assetAttach(libraryId, symbolName); // PORT-NOTE: 诊断打点，不改行为（// issue #184）——attach 即看门狗销项点
#if !eval
		if (Std.isOfType(target, MovieClip)) {
			var mc:MovieClip = cast target;
			if (@:privateAccess mc.__timeline != null) {
				// 已挂时间轴（库实例化进来 / 同库第二只起）：帧脚本补偿仍要
				// 登记——Timeline.__addFrameScript 同帧是 set，重复登记幂等；
				// 首见即挂上，不依赖首次路径
				FrameScriptCompensation.attach(mc, libraryId, symbolName);
				// #107 九宫格补偿（幂等，非 scale9 符号零行为改变）
				Scale9Skin.compensate(mc, libraryId, symbolName);
				// issue #450 就绪登记：「已挂时间轴」早退分支是 issue 点名的
				// 两个记录点之一（bindAny 预检通常先拦下这条路径，留作防御
				// 与语义完整——能走到这符号时间轴必然已在实例上）
				recordSymbolReady(symbolName);
				return;
			}
		}
		if (!library.bind(symbolName, target)) {
			trace("SymbolClass: 符号不存在 " + libraryId + ":" + symbolName);
		} else {
			// issue #450 就绪登记：bind 返回 true 即符号时间轴成功挂上——
			// issue 点名的主记录点。符号不存在（bind false）不记账：挂了
			// 空壳也照常记账会让「素材缺失」的符号提前走快路径，虽然最终
			// 画面同为空，但「加载中」的占位语义没了
			recordSymbolReady(symbolName);
		}
		// #58 帧脚本补偿：bind 成功即时间轴已挂（MovieClip 路径），按登记表
		// 回挂 openfl 侧帧脚本（本地化管线把 scriptSource 丢了/跑不动，见
		// shim/FrameScriptCompensation 头注）；SimpleButton 目标无时间轴，
		// addFrameScript 本就是无操作，恒可安全调用
		if (Std.isOfType(target, MovieClip)) {
			FrameScriptCompensation.attach(cast target, libraryId, symbolName);
			// #107 九宫格补偿：bind 挂上时间轴后结构改造（幂等；异步按需
			// 拉起路径也经本函数，覆盖全部绑定通道）
			Scale9Skin.compensate(cast target, libraryId, symbolName);
		}
		// #136 task_v_2 库的 DefineEditText 文字接线（<sbr/> 软换行重写 +
		// range 簿记补洞）：bind 成功的同步点，早于 WelcomeTaskWindow 的
		// _res.height 首个量测（why/时机见 shim/FresherTaskWiring 头注）。
		// 只挂 fresherTask 库——全库 <sbr/> 仅 task_v_2 命中，同族缺口不
		// 扩散（help 走 HelpGuideWiring，help 之外的 swf 无 sbr）。幂等，
		// taskAwokeButton/taskingButton 无 DefineEditText 天然空跑
		if (libraryId == "task_v_2") {
			FresherTaskWiring.attach(target);
		}
#end
	}

	/**
	 * 「构造器返回后、符号时间轴挂上前」对实例子件的写经这里登记：
	 * 目标在待绑队列里（库首次拉起的异步窗口）→ fn 进队列，attach 后按
	 * 登记序重放；时间轴已挂上（库已在 Assets、同库第二只起）→ 立即执行
	 * （等价原版同步绑定的时序）。fn 捕获的值在登记时定型（原版是同步
	 * 求值，重放不读晚些时候可能变化的现场）。
	 */
	public static function afterAttach(target:MovieClip, fn:MovieClip->Void):Void {
#if eval
		// eval 无库：时间轴永不挂上（bind 的 eval 分支同款留痕语义），空剪辑
		// 上 fn 是无操作，立即执行保持修复前行为
		fn(target);
#else
		if (@:privateAccess target.__timeline != null) {
			fn(target);
			return;
		}
		for (entry in pending) {
			if (entry.target == target) {
				entry.after.push(fn);
				return;
			}
		}
		// 不在待绑队列也没挂上时间轴（库加载失败/符号不存在的已留痕路径）：
		// 立即执行，保持空剪辑上的无操作行为
		fn(target);
#end
	}

	/**
	 * SymbolClass 把类名绑到**位图**（DefineBits/JPEG/Lossless，flash.display.
	 * BitmapData 子类）时的对应绑定：Animate 导出器把这类符号记成
	 * AnimateBitmapSymbol（data2.className = 符号名，AnimateLibraryExporter
	 * processSymbol；AnimateLibrary 装载时 bitmapClassNames[className]=path），
	 * `Assets.getBitmapData("<库>:<名>")` 即可取到图像。同款直 new 语义的
	 * BitmapData shim 构造器里调这里，把图像像素拷到实例上。
	 *
	 * Flash 对链接位图的 new 无视传入宽高、以图像天然像素为准（0,0 惯用法）；
	 * copyPixels 直拷含 alpha 通道，构造时底也不落 AS3 BitmapData 默认的
	 * 0xFFFFFFFF 白（shim 侧 super 传 0 全透明）。本仓库调用点 (16,13)/(24,24)/
	 * (270,125) 恰为（或不小于）天然尺寸，直拷即逐像素一致；RequestErrorBG
	 * 天然 270×124，末行保持构造底透明，与原版按天然尺寸显示等价。库不在
	 * 时走 pendingBitmaps 按需拉起（ensureLibraryLoaded），完成后原实例补像素。
	 */
	public static function bindBitmap(target:BitmapData, libraryId:String, symbolName:String):Void {
		// #515 同款分流（bindAny 头注）：位图符号（Sort0-3/SortMe、VipL1-7）
		// 牧场侧持有库不同，换库后再走取像素/待拷队列。
		libraryId = SkinRoute.route(libraryId, symbolName);
#if eval
		// eval 单测（bind 同款留痕）：无库可查，保持全透明空位图，不抛
		trace("SymbolClass: eval 目标无库 " + libraryId + ":" + symbolName);
#else
		if (Assets.getLibrary(libraryId) != null) {
			copyBitmapSymbol(libraryId, symbolName, target);
			return;
		}
		// 库不在（首见位图符号，如 RequestError_2）：入位图待拷队列按需拉起
		//（bind 同款时序），完成后原实例上补像素——Bitmap 已上树的场景图
		// 内容就位，与原版「远程加载后 new」等价
		pendingBitmaps.push({libraryId: libraryId, symbolName: symbolName, target: target});
		ensureLibraryLoaded(libraryId);
#end
	}

	private static function copyBitmapSymbol(libraryId:String, symbolName:String, target:BitmapData):Void {
		var src:BitmapData = Assets.getBitmapData(libraryId + ":" + symbolName);
		if (src == null) {
			trace("SymbolClass: 位图符号不存在 " + libraryId + ":" + symbolName);
			return;
		}
		target.copyPixels(src, src.rect, new Point(0, 0));
	}

	/**
	 * SymbolClass 把类名绑到**根时间轴**（tag id 0，即文档类）时的对应绑定：
	 * Animate 导出器不给根符号记 className（AnimateLibraryExporter 只处理有
	 * character 的符号，id 0 不是 character），`bind(类名, …)` 查不到。按
	 * Assets.getMovieClip("<库>:") 同款做法（root.__createObject 的内部路径）
	 * 把根符号时间轴挂到实例上——实例本身就是根时间轴，不加包装层。
	 */
	public static function bindRoot(target:MovieClip, libraryId:String):Void {
#if eval
		trace("SymbolClass: eval 目标无库 " + libraryId + ":(root)");
#else
		if (@:privateAccess target.__timeline != null) {
			// 同款幂等登记（见 attach 的早退分支）
			FrameScriptCompensation.attach(target, libraryId, "");
			return;
		}
		var library:AssetLibrary = cast Assets.getLibrary(libraryId);
		if (library == null) {
			trace("SymbolClass: 库未加载 " + libraryId);
			return;
		}
		if (Std.isOfType(library, AnimateLibrary)) {
			var animate:AnimateLibrary = cast library;
			@:privateAccess animate.root.__initObject(animate, target);
			// 根符号无 SymbolClass 名，导出器不给 scriptSource——帧脚本补偿
			// 查表登记（#58，symbolKey 空串 = 根时间轴）
			FrameScriptCompensation.attach(target, libraryId, "");
		} else {
			trace("SymbolClass: 非 AnimateLibrary，无法绑根 " + libraryId);
		}
#end
	}
}
