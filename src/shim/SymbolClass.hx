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
	#if !eval
		if (dceAnchor == null) {
			dceAnchor = [
				com.qzone.ui.FarmlandS, com.qzone.ui.FarmlandS2, com.qzone.ui.FarmlandG, com.qzone.ui.FarmlandG2,
				com.qzone.ui.red.FarmlandS, com.qzone.ui.red.FarmlandS2, com.qzone.ui.red.FarmlandG, com.qzone.ui.red.FarmlandG2,
				com.qzone.ui.black.FarmlandS, com.qzone.ui.black.FarmlandS2, com.qzone.ui.black.FarmlandG, com.qzone.ui.black.FarmlandG2,
				com.qzone.ui.JPLandS, com.qzone.ui.JPLandS2, com.qzone.ui.JPLandG, com.qzone.ui.JPLandG2,
				com.qzone.ui.Wasteland,
				CursorFishNet, CursorFishNetAll,
				Crop_1_0, Crop_1_6, Crop_2_1, Crop_2_2, Crop_2_3, Crop_2_Seed,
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
				// eval 无锚（本表 #if !eval）：单测以 getClass 恒 null 为前提
				// （ModuleShopTest:41），锚不能把这个前提翻掉。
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
				// #181 作物生长档全族：nc_data.php crops 表 × asset_id 推导的
				// 可达类名全集（0 档 ⟺ m0 可解、6 档 ⟺ m4 可解、1/2/3 档恒自家；
				// 公共分支 Crop_1_0/Crop_1_6 是先行条目不重复）。Crop.setState 经
				// requestClass(_cropName + "_" + _classStep) 反射构造（Crop.hx:108），
				// 编译期零引用，必须锚进来——缺哪个 shim，那个作物 ≥1 档的本体就
				// 不可见（issue #181 真机「可摘、看不见」）。dump 实测异常条目不
				// 建 shim（原版同样拿不到类）。三件套对账门
				// test/CropStageLibrariesTest.hx，生成器 tools/gen_crop_stage_shims.py
				Crop_1_1, Crop_1_2, Crop_1_3, Crop_3_1, Crop_3_2, Crop_3_3,
				Crop_4_1, Crop_4_2, Crop_4_3, Crop_5_1, Crop_5_2, Crop_5_3,
				Crop_6_1, Crop_6_2, Crop_6_3, Crop_7_1, Crop_7_2, Crop_7_3,
				Crop_8_1, Crop_8_2, Crop_8_3, Crop_9_1, Crop_9_2, Crop_9_3,
				Crop_10_1, Crop_10_2, Crop_10_3, Crop_11_1, Crop_11_2, Crop_11_3,
				Crop_13_0, Crop_13_1, Crop_13_2, Crop_13_3, Crop_14_1, Crop_14_2,
				Crop_14_3, Crop_15_0, Crop_15_1, Crop_15_2, Crop_15_3, Crop_16_0,
				Crop_16_1, Crop_16_2, Crop_16_3, Crop_17_1, Crop_17_2, Crop_17_3,
				Crop_18_1, Crop_18_2, Crop_18_3, Crop_19_1, Crop_19_2, Crop_19_3,
				Crop_20_0, Crop_20_1, Crop_20_2, Crop_20_3, Crop_21_1, Crop_21_2,
				Crop_21_3, Crop_22_0, Crop_22_1, Crop_22_2, Crop_22_3, Crop_23_1,
				Crop_23_2, Crop_23_3, Crop_24_1, Crop_24_2, Crop_24_3, Crop_25_1,
				Crop_25_2, Crop_25_3, Crop_26_0, Crop_26_1, Crop_26_2, Crop_26_3,
				Crop_27_0, Crop_27_1, Crop_27_2, Crop_27_3, Crop_28_1, Crop_28_2,
				Crop_28_3, Crop_29_1, Crop_29_2, Crop_29_3, Crop_30_1, Crop_30_2,
				Crop_30_3, Crop_31_1, Crop_31_2, Crop_31_3, Crop_32_1, Crop_32_2,
				Crop_32_3, Crop_33_0, Crop_33_1, Crop_33_2, Crop_33_3, Crop_34_1,
				Crop_34_2, Crop_34_3, Crop_35_1, Crop_35_2, Crop_35_3, Crop_36_0,
				Crop_36_1, Crop_36_2, Crop_36_3, Crop_37_0, Crop_37_1, Crop_37_2,
				Crop_37_3, Crop_38_1, Crop_38_2, Crop_38_3, Crop_39_1, Crop_39_2,
				Crop_39_3, Crop_40_1, Crop_40_2, Crop_40_3, Crop_41_1, Crop_41_2,
				Crop_41_3, Crop_42_1, Crop_42_2, Crop_42_3, Crop_43_1, Crop_43_2,
				Crop_43_3, Crop_44_0, Crop_44_1, Crop_44_2, Crop_44_3, Crop_45_0,
				Crop_45_1, Crop_45_2, Crop_45_3, Crop_46_1, Crop_46_2, Crop_46_3,
				Crop_47_0, Crop_47_1, Crop_47_2, Crop_47_3, Crop_48_1, Crop_48_2,
				Crop_48_3, Crop_49_1, Crop_49_2, Crop_49_3, Crop_50_0, Crop_50_1,
				Crop_50_2, Crop_50_3, Crop_50_6, Crop_51_1, Crop_51_2, Crop_51_3,
				Crop_52_0, Crop_52_1, Crop_52_2, Crop_52_3, Crop_52_6, Crop_53_0,
				Crop_53_1, Crop_53_2, Crop_53_3, Crop_54_0, Crop_54_1, Crop_54_2,
				Crop_54_3, Crop_55_1, Crop_55_2, Crop_55_3, Crop_56_1, Crop_56_2,
				Crop_56_3, Crop_57_0, Crop_57_1, Crop_57_2, Crop_57_3, Crop_58_1,
				Crop_58_2, Crop_58_3, Crop_59_1, Crop_59_2, Crop_59_3, Crop_60_1,
				Crop_60_2, Crop_60_3, Crop_61_1, Crop_61_2, Crop_61_3, Crop_62_1,
				Crop_62_2, Crop_62_3, Crop_63_1, Crop_63_2, Crop_63_3, Crop_64_1,
				Crop_64_2, Crop_64_3, Crop_65_0, Crop_65_1, Crop_65_2, Crop_65_3,
				Crop_66_0, Crop_66_1, Crop_66_2, Crop_66_3, Crop_67_1, Crop_67_2,
				Crop_67_3, Crop_68_1, Crop_68_2, Crop_68_3, Crop_69_1, Crop_69_2,
				Crop_69_3, Crop_70_1, Crop_70_2, Crop_70_3, Crop_71_1, Crop_71_2,
				Crop_71_3, Crop_72_0, Crop_72_1, Crop_72_2, Crop_72_3, Crop_73_0,
				Crop_73_1, Crop_73_2, Crop_73_3, Crop_73_6, Crop_74_0, Crop_74_1,
				Crop_74_2, Crop_74_3, Crop_75_1, Crop_75_2, Crop_75_3, Crop_76_0,
				Crop_76_1, Crop_76_2, Crop_76_3, Crop_77_0, Crop_77_1, Crop_77_2,
				Crop_77_3, Crop_78_0, Crop_78_1, Crop_78_2, Crop_78_3, Crop_79_0,
				Crop_79_1, Crop_79_2, Crop_79_3, Crop_80_0, Crop_80_1, Crop_80_2,
				Crop_80_3, Crop_81_0, Crop_81_1, Crop_81_2, Crop_81_3, Crop_82_1,
				Crop_82_2, Crop_82_3, Crop_83_0, Crop_83_1, Crop_83_2, Crop_83_3,
				Crop_84_0, Crop_84_1, Crop_84_2, Crop_84_3, Crop_85_0, Crop_85_1,
				Crop_85_2, Crop_85_3, Crop_86_0, Crop_86_1, Crop_86_2, Crop_86_3,
				Crop_87_0, Crop_87_1, Crop_87_2, Crop_87_3, Crop_88_0, Crop_88_1,
				Crop_88_2, Crop_88_3, Crop_89_0, Crop_89_1, Crop_89_2, Crop_89_3,
				Crop_90_0, Crop_90_1, Crop_90_2, Crop_90_3, Crop_91_0, Crop_91_1,
				Crop_91_2, Crop_91_3, Crop_92_1, Crop_92_2, Crop_92_3, Crop_93_0,
				Crop_93_1, Crop_93_2, Crop_93_3, Crop_94_1, Crop_94_2, Crop_94_3,
				Crop_95_1, Crop_95_2, Crop_95_3, Crop_96_1, Crop_96_2, Crop_96_3,
				Crop_97_1, Crop_97_2, Crop_97_3, Crop_98_1, Crop_98_2, Crop_98_3,
				Crop_99_1, Crop_99_2, Crop_99_3, Crop_100_0, Crop_100_1, Crop_100_2,
				Crop_100_3, Crop_101_1, Crop_101_2, Crop_101_3, Crop_102_1, Crop_102_2,
				Crop_102_3, Crop_103_1, Crop_103_2, Crop_103_3, Crop_104_1, Crop_104_2,
				Crop_104_3, Crop_105_1, Crop_105_2, Crop_105_3, Crop_106_1, Crop_106_2,
				Crop_106_3, Crop_107_1, Crop_107_2, Crop_107_3, Crop_108_1, Crop_108_2,
				Crop_108_3, Crop_109_1, Crop_109_2, Crop_109_3, Crop_110_1, Crop_110_2,
				Crop_110_3, Crop_111_1, Crop_111_2, Crop_111_3, Crop_112_1, Crop_112_2,
				Crop_112_3, Crop_113_1, Crop_113_2, Crop_113_3, Crop_114_1, Crop_114_2,
				Crop_114_3, Crop_115_0, Crop_115_1, Crop_115_2, Crop_115_3, Crop_115_6,
				Crop_116_1, Crop_116_2, Crop_116_3, Crop_117_1, Crop_117_2, Crop_117_3,
				Crop_118_0, Crop_118_1, Crop_118_2, Crop_118_3, Crop_119_1, Crop_119_2,
				Crop_119_3, Crop_121_1, Crop_121_2, Crop_121_3, Crop_122_1, Crop_122_2,
				Crop_122_3, Crop_123_1, Crop_123_2, Crop_123_3, Crop_124_1, Crop_124_2,
				Crop_124_3, Crop_125_1, Crop_125_2, Crop_125_3, Crop_126_1, Crop_126_2,
				Crop_126_3, Crop_128_0, Crop_128_1, Crop_128_2, Crop_128_3, Crop_129_1,
				Crop_129_2, Crop_129_3, Crop_130_1, Crop_130_2, Crop_130_3, Crop_131_1,
				Crop_131_2, Crop_131_3, Crop_132_0, Crop_132_1, Crop_132_2, Crop_132_3,
				Crop_132_6, Crop_133_1, Crop_133_2, Crop_133_3, Crop_134_1, Crop_134_2,
				Crop_134_3, Crop_135_1, Crop_135_2, Crop_135_3, Crop_136_1, Crop_136_2,
				Crop_136_3, Crop_137_1, Crop_137_2, Crop_137_3, Crop_138_1, Crop_138_2,
				Crop_138_3, Crop_139_0, Crop_139_1, Crop_139_2, Crop_139_3, Crop_140_0,
				Crop_140_1, Crop_140_2, Crop_140_3, Crop_141_1, Crop_141_2, Crop_141_3,
				Crop_142_1, Crop_142_2, Crop_142_3, Crop_143_1, Crop_143_2, Crop_143_3,
				Crop_144_1, Crop_144_2, Crop_144_3, Crop_145_1, Crop_145_2, Crop_145_3,
				Crop_146_1, Crop_146_2, Crop_146_3, Crop_147_1, Crop_147_2, Crop_147_3,
				Crop_148_1, Crop_148_2, Crop_148_3, Crop_150_1, Crop_150_2, Crop_150_3,
				Crop_151_1, Crop_151_2, Crop_151_3, Crop_152_1, Crop_152_2, Crop_152_3,
				Crop_153_1, Crop_153_2, Crop_153_3, Crop_154_0, Crop_154_1, Crop_154_2,
				Crop_154_3, Crop_158_1, Crop_158_2, Crop_158_3, Crop_159_1, Crop_159_2,
				Crop_159_3, Crop_160_1, Crop_160_2, Crop_160_3, Crop_161_1, Crop_161_2,
				Crop_161_3, Crop_162_1, Crop_162_2, Crop_162_3, Crop_163_0, Crop_163_1,
				Crop_163_2, Crop_163_3, Crop_163_6, Crop_164_1, Crop_164_2, Crop_164_3,
				Crop_165_1, Crop_165_2, Crop_165_3, Crop_166_1, Crop_166_2, Crop_166_3,
				Crop_167_1, Crop_167_2, Crop_167_3, Crop_168_1, Crop_168_2, Crop_168_3,
				Crop_169_1, Crop_169_2, Crop_169_3, Crop_170_1, Crop_170_2, Crop_170_3,
				Crop_171_1, Crop_171_2, Crop_171_3, Crop_172_1, Crop_172_2, Crop_172_3,
				Crop_173_1, Crop_173_2, Crop_173_3, Crop_174_1, Crop_174_2, Crop_174_3,
				Crop_175_1, Crop_175_2, Crop_175_3, Crop_176_1, Crop_176_2, Crop_176_3,
				Crop_177_1, Crop_177_2, Crop_177_3, Crop_178_1, Crop_178_2, Crop_178_3,
				Crop_179_0, Crop_179_1, Crop_179_2, Crop_179_3, Crop_180_1, Crop_180_2,
				Crop_180_3, Crop_181_1, Crop_181_2, Crop_181_3, Crop_182_1, Crop_182_2,
				Crop_182_3, Crop_183_1, Crop_183_2, Crop_183_3, Crop_184_0, Crop_184_1,
				Crop_184_2, Crop_184_3, Crop_184_6, Crop_185_1, Crop_185_2, Crop_185_3,
				Crop_186_1, Crop_186_2, Crop_186_3, Crop_187_1, Crop_187_2, Crop_187_3,
				Crop_188_1, Crop_188_2, Crop_188_3, Crop_189_1, Crop_189_2, Crop_189_3,
				Crop_190_1, Crop_190_2, Crop_190_3, Crop_191_1, Crop_191_2, Crop_191_3,
				Crop_192_1, Crop_192_2, Crop_192_3, Crop_193_0, Crop_193_1, Crop_193_2,
				Crop_193_3, Crop_193_6, Crop_194_1, Crop_194_2, Crop_194_3, Crop_195_1,
				Crop_195_2, Crop_195_3, Crop_197_1, Crop_197_2, Crop_197_3, Crop_198_1,
				Crop_198_2, Crop_198_3, Crop_200_0, Crop_200_1, Crop_200_2, Crop_200_3,
				Crop_200_6, Crop_201_0, Crop_201_1, Crop_201_2, Crop_201_3, Crop_202_0,
				Crop_202_1, Crop_202_2, Crop_202_3, Crop_202_6, Crop_203_1, Crop_203_2,
				Crop_203_3, Crop_204_1, Crop_204_2, Crop_204_3, Crop_205_1, Crop_205_2,
				Crop_205_3, Crop_206_1, Crop_206_2, Crop_206_3, Crop_207_1, Crop_207_2,
				Crop_207_3, Crop_208_1, Crop_208_2, Crop_208_3, Crop_209_1, Crop_209_2,
				Crop_209_3, Crop_210_1, Crop_210_2, Crop_210_3, Crop_211_1, Crop_211_2,
				Crop_211_3, Crop_212_1, Crop_212_2, Crop_212_3, Crop_218_0, Crop_218_1,
				Crop_218_2, Crop_218_3, Crop_219_1, Crop_219_2, Crop_219_3, Crop_220_0,
				Crop_220_1, Crop_220_2, Crop_220_3, Crop_221_1, Crop_221_2, Crop_221_3,
				Crop_222_0, Crop_222_1, Crop_222_2, Crop_222_3, Crop_223_1, Crop_223_2,
				Crop_223_3, Crop_224_1, Crop_224_2, Crop_224_3, Crop_225_1, Crop_225_2,
				Crop_225_3, Crop_226_1, Crop_226_2, Crop_226_3, Crop_227_1, Crop_227_2,
				Crop_227_3, Crop_228_0, Crop_228_1, Crop_228_2, Crop_228_3, Crop_229_1,
				Crop_229_2, Crop_229_3, Crop_230_1, Crop_230_2, Crop_230_3, Crop_231_0,
				Crop_231_1, Crop_231_2, Crop_231_3, Crop_232_0, Crop_232_1, Crop_232_2,
				Crop_232_3, Crop_233_0, Crop_233_1, Crop_233_2, Crop_233_3, Crop_234_1,
				Crop_234_2, Crop_234_3, Crop_235_1, Crop_235_2, Crop_235_3, Crop_236_1,
				Crop_236_2, Crop_236_3, Crop_237_1, Crop_237_2, Crop_237_3, Crop_238_1,
				Crop_238_2, Crop_238_3, Crop_239_1, Crop_239_2, Crop_239_3, Crop_240_1,
				Crop_240_2, Crop_240_3, Crop_241_1, Crop_241_2, Crop_241_3, Crop_242_1,
				Crop_242_2, Crop_242_3, Crop_243_1, Crop_243_2, Crop_243_3, Crop_244_1,
				Crop_244_2, Crop_244_3, Crop_245_1, Crop_245_2, Crop_245_3, Crop_246_1,
				Crop_246_2, Crop_246_3, Crop_247_1, Crop_247_2, Crop_247_3, Crop_249_1,
				Crop_249_2, Crop_249_3, Crop_250_1, Crop_250_2, Crop_250_3, Crop_251_1,
				Crop_251_2, Crop_251_3, Crop_253_1, Crop_253_2, Crop_253_3, Crop_256_0,
				Crop_256_1, Crop_256_2, Crop_256_3, Crop_256_6, Crop_257_1, Crop_257_2,
				Crop_257_3, Crop_258_0, Crop_258_1, Crop_258_2, Crop_258_3, Crop_258_6,
				Crop_259_0, Crop_259_1, Crop_259_2, Crop_259_3, Crop_259_6, Crop_260_1,
				Crop_260_2, Crop_260_3, Crop_262_1, Crop_262_2, Crop_263_0, Crop_263_1,
				Crop_263_2, Crop_263_3, Crop_263_6, Crop_264_0, Crop_264_1, Crop_264_2,
				Crop_264_3, Crop_264_6, Crop_265_1, Crop_265_2, Crop_265_3, Crop_266_1,
				Crop_266_2, Crop_266_3, Crop_267_0, Crop_267_1, Crop_267_2, Crop_267_3,
				Crop_267_6, Crop_268_1, Crop_268_2, Crop_268_3, Crop_269_0, Crop_269_1,
				Crop_269_2, Crop_269_3, Crop_269_6, Crop_301_1, Crop_301_2, Crop_301_3,
				Crop_302_0, Crop_302_1, Crop_302_2, Crop_302_3, Crop_303_1, Crop_303_2,
				Crop_303_3, Crop_304_1, Crop_304_2, Crop_304_3, Crop_305_1, Crop_305_2,
				Crop_305_3, Crop_306_1, Crop_306_2, Crop_306_3, Crop_308_1, Crop_308_2,
				Crop_308_3, Crop_309_1, Crop_309_2, Crop_309_3, Crop_310_0, Crop_310_1,
				Crop_310_2, Crop_310_3, Crop_310_6, Crop_311_1, Crop_311_2, Crop_311_3,
				Crop_312_1, Crop_312_2, Crop_312_3, Crop_313_1, Crop_313_2, Crop_313_3,
				Crop_314_1, Crop_314_2, Crop_314_3, Crop_315_1, Crop_315_2, Crop_315_3,
				Crop_316_1, Crop_316_2, Crop_316_3, Crop_317_1, Crop_317_2, Crop_317_3,
				Crop_318_1, Crop_318_2, Crop_318_3, Crop_319_1, Crop_319_2, Crop_319_3,
				Crop_320_1, Crop_320_2, Crop_320_3, Crop_321_1, Crop_321_2, Crop_321_3,
				Crop_322_1, Crop_322_2, Crop_322_3, Crop_323_1, Crop_323_2, Crop_323_3,
				Crop_324_1, Crop_324_2, Crop_324_3, Crop_325_1, Crop_325_2, Crop_325_3,
				Crop_326_1, Crop_326_2, Crop_326_3, Crop_327_1, Crop_327_2, Crop_327_3,
				Crop_328_1, Crop_328_2, Crop_328_3, Crop_329_1, Crop_329_2, Crop_329_3,
				Crop_330_1, Crop_330_2, Crop_330_3, Crop_332_1, Crop_332_2, Crop_332_3,
				Crop_333_1, Crop_333_2, Crop_333_3, Crop_334_0, Crop_334_1, Crop_334_2,
				Crop_334_3, Crop_335_1, Crop_335_2, Crop_335_3, Crop_336_1, Crop_336_2,
				Crop_336_3, Crop_337_1, Crop_337_2, Crop_337_3, Crop_338_1, Crop_338_2,
				Crop_338_3, Crop_339_1, Crop_339_2, Crop_339_3, Crop_340_1, Crop_340_2,
				Crop_340_3, Crop_341_1, Crop_341_2, Crop_341_3, Crop_342_1, Crop_342_2,
				Crop_342_3, Crop_343_1, Crop_343_2, Crop_343_3, Crop_344_1, Crop_344_2,
				Crop_344_3, Crop_345_1, Crop_345_2, Crop_345_3, Crop_346_1, Crop_346_2,
				Crop_346_3, Crop_347_1, Crop_347_2, Crop_347_3, Crop_348_1, Crop_348_2,
				Crop_348_3, Crop_349_1, Crop_349_2, Crop_349_3, Crop_350_1, Crop_350_2,
				Crop_350_3, Crop_351_1, Crop_351_2, Crop_351_3, Crop_352_1, Crop_352_2,
				Crop_352_3, Crop_353_1, Crop_353_2, Crop_353_3, Crop_354_1, Crop_354_2,
				Crop_354_3, Crop_355_1, Crop_355_2, Crop_355_3, Crop_356_1, Crop_356_2,
				Crop_356_3, Crop_357_1, Crop_357_2, Crop_357_3, Crop_358_1, Crop_358_2,
				Crop_358_3, Crop_359_1, Crop_359_2, Crop_359_3, Crop_360_1, Crop_360_2,
				Crop_360_3, Crop_361_1, Crop_361_2, Crop_361_3, Crop_362_1, Crop_362_2,
				Crop_362_3, Crop_363_1, Crop_363_2, Crop_363_3, Crop_364_1, Crop_364_2,
				Crop_364_3, Crop_365_1, Crop_365_2, Crop_365_3, Crop_366_1, Crop_366_2,
				Crop_366_3, Crop_367_1, Crop_367_2, Crop_367_3, Crop_370_0, Crop_370_1,
				Crop_370_2, Crop_370_3, Crop_370_6, Crop_371_0, Crop_371_1, Crop_371_2,
				Crop_371_3, Crop_371_6, Crop_375_0, Crop_375_1, Crop_375_2, Crop_375_3,
				Crop_375_6, Crop_376_0, Crop_376_1, Crop_376_2, Crop_376_3, Crop_376_6,
				Crop_377_0, Crop_377_1, Crop_377_2, Crop_377_3, Crop_377_6, Crop_378_1,
				Crop_378_2, Crop_378_3, Crop_379_0, Crop_379_1, Crop_379_2, Crop_379_3,
				Crop_379_6, Crop_380_1, Crop_380_2, Crop_380_3, Crop_381_0, Crop_381_1,
				Crop_381_2, Crop_381_3, Crop_381_6, Crop_382_1, Crop_382_2, Crop_382_3,
				Crop_383_1, Crop_383_2, Crop_383_3, Crop_384_1, Crop_384_2, Crop_384_3,
				Crop_385_1, Crop_385_2, Crop_385_3, Crop_386_1, Crop_386_2, Crop_386_3,
				Crop_387_1, Crop_387_2, Crop_387_3, Crop_388_1, Crop_388_2, Crop_388_3,
				Crop_389_1, Crop_389_2, Crop_389_3, Crop_390_1, Crop_390_2, Crop_390_3,
				Crop_391_1, Crop_391_2, Crop_391_3, Crop_392_1, Crop_392_2, Crop_392_3,
				Crop_393_1, Crop_393_2, Crop_393_3, Crop_395_0, Crop_395_1, Crop_395_2,
				Crop_395_3, Crop_395_6, Crop_396_1, Crop_396_2, Crop_396_3, Crop_397_1,
				Crop_397_2, Crop_397_3, Crop_398_1, Crop_398_2, Crop_398_3, Crop_399_1,
				Crop_399_2, Crop_399_3, Crop_400_1, Crop_400_2, Crop_400_3, Crop_401_1,
				Crop_401_2, Crop_401_3, Crop_402_1, Crop_402_2, Crop_402_3, Crop_403_1,
				Crop_403_2, Crop_403_3, Crop_404_1, Crop_404_2, Crop_404_3, Crop_405_1,
				Crop_405_2, Crop_405_3, Crop_406_1, Crop_406_2, Crop_406_3, Crop_407_0,
				Crop_407_1, Crop_407_2, Crop_407_3, Crop_407_6, Crop_408_0, Crop_408_1,
				Crop_408_2, Crop_408_3, Crop_408_6, Crop_409_0, Crop_409_1, Crop_409_2,
				Crop_409_3, Crop_409_6, Crop_410_0, Crop_410_1, Crop_410_2, Crop_410_3,
				Crop_410_6, Crop_411_0, Crop_411_1, Crop_411_2, Crop_411_3, Crop_411_6,
				Crop_412_1, Crop_412_2, Crop_412_3, Crop_413_1, Crop_413_2, Crop_413_3,
				Crop_415_1, Crop_415_2, Crop_415_3, Crop_416_1, Crop_416_2, Crop_416_3,
				Crop_417_1, Crop_417_2, Crop_417_3, Crop_418_1, Crop_418_2, Crop_418_3,
				Crop_419_1, Crop_419_2, Crop_419_3, Crop_423_1, Crop_423_2, Crop_423_3,
				Crop_424_1, Crop_424_2, Crop_424_3, Crop_425_1, Crop_425_2, Crop_425_3,
				Crop_426_1, Crop_426_2, Crop_426_3, Crop_427_1, Crop_427_2, Crop_427_3,
				Crop_428_0, Crop_428_1, Crop_428_2, Crop_428_3, Crop_428_6, Crop_429_1,
				Crop_429_2, Crop_429_3, Crop_430_1, Crop_430_2, Crop_430_3, Crop_431_1,
				Crop_431_2, Crop_431_3, Crop_433_1, Crop_433_2, Crop_433_3, Crop_434_1,
				Crop_434_2, Crop_434_3, Crop_435_0, Crop_435_1, Crop_435_2, Crop_435_3,
				Crop_435_6, Crop_436_1, Crop_436_2, Crop_436_3, Crop_436_6, Crop_437_1,
				Crop_437_2, Crop_437_3, Crop_437_6, Crop_438_1, Crop_438_2, Crop_438_3,
				Crop_439_1, Crop_439_2, Crop_439_3, Crop_440_1, Crop_440_2, Crop_440_3,
				Crop_441_1, Crop_441_2, Crop_441_3, Crop_442_1, Crop_442_2, Crop_442_3,
				Crop_443_1, Crop_443_2, Crop_443_3, Crop_444_1, Crop_444_2, Crop_444_3,
				Crop_445_1, Crop_445_2, Crop_445_3, Crop_446_1, Crop_446_2, Crop_446_3,
				Crop_447_1, Crop_447_2, Crop_447_3, Crop_448_1, Crop_448_2, Crop_448_3,
				Crop_449_1, Crop_449_2, Crop_449_3, Crop_450_1, Crop_450_2, Crop_450_3,
				Crop_451_1, Crop_451_2, Crop_451_3, Crop_452_1, Crop_452_2, Crop_452_3,
				Crop_453_1, Crop_453_2, Crop_453_3, Crop_454_1, Crop_454_2, Crop_454_3,
				Crop_455_1, Crop_455_2, Crop_455_3, Crop_456_1, Crop_456_2, Crop_456_3,
				Crop_457_1, Crop_457_2, Crop_457_3, Crop_458_1, Crop_458_2, Crop_458_3,
				Crop_459_0, Crop_459_1, Crop_459_2, Crop_459_3, Crop_459_6, Crop_460_1,
				Crop_460_2, Crop_460_3, Crop_461_1, Crop_461_2, Crop_461_3, Crop_463_1,
				Crop_463_2, Crop_463_3, Crop_465_1, Crop_465_2, Crop_465_3, Crop_468_1,
				Crop_468_2, Crop_468_3, Crop_469_1, Crop_469_2, Crop_469_3, Crop_470_1,
				Crop_470_2, Crop_470_3, Crop_471_1, Crop_471_2, Crop_471_3, Crop_472_1,
				Crop_472_2, Crop_472_3, Crop_490_1, Crop_490_2, Crop_490_3, Crop_491_1,
				Crop_491_2, Crop_491_3, Crop_501_1, Crop_501_2, Crop_501_3, Crop_502_1,
				Crop_502_2, Crop_502_3, Crop_503_1, Crop_503_2, Crop_503_3, Crop_504_1,
				Crop_504_2, Crop_504_3, Crop_505_1, Crop_505_2, Crop_505_3, Crop_507_1,
				Crop_507_2, Crop_507_3, Crop_508_1, Crop_508_2, Crop_508_3, Crop_509_1,
				Crop_509_2, Crop_509_3, Crop_510_1, Crop_510_2, Crop_510_3, Crop_511_1,
				Crop_511_2, Crop_511_3, Crop_512_1, Crop_512_2, Crop_512_3, Crop_513_1,
				Crop_513_2, Crop_513_3, Crop_514_1, Crop_514_2, Crop_514_3, Crop_515_1,
				Crop_515_2, Crop_515_3, Crop_516_1, Crop_516_2, Crop_516_3, Crop_517_1,
				Crop_517_2, Crop_517_3, Crop_518_1, Crop_518_2, Crop_518_3, Crop_519_1,
				Crop_519_2, Crop_519_3, Crop_520_1, Crop_520_2, Crop_520_3, Crop_521_1,
				Crop_521_2, Crop_521_3, Crop_522_1, Crop_522_2, Crop_522_3, Crop_523_1,
				Crop_523_2, Crop_523_3, Crop_524_1, Crop_524_2, Crop_524_3, Crop_525_1,
				Crop_525_2, Crop_525_3, Crop_526_1, Crop_526_2, Crop_526_3, Crop_527_1,
				Crop_527_2, Crop_527_3, Crop_528_1, Crop_528_2, Crop_528_3, Crop_529_1,
				Crop_529_2, Crop_529_3, Crop_530_1, Crop_530_2, Crop_530_3, Crop_533_1,
				Crop_533_2, Crop_533_3, Crop_534_1, Crop_534_2, Crop_534_3, Crop_535_1,
				Crop_535_2, Crop_535_3, Crop_536_0, Crop_536_1, Crop_536_2, Crop_536_3,
				Crop_536_6, Crop_538_0, Crop_538_1, Crop_538_2, Crop_538_3, Crop_538_6,
				Crop_539_0, Crop_539_1, Crop_539_2, Crop_539_3, Crop_539_6, Crop_542_0,
				Crop_542_1, Crop_542_2, Crop_542_3, Crop_542_6, Crop_543_0, Crop_543_1,
				Crop_543_2, Crop_543_3, Crop_543_6, Crop_545_0, Crop_545_1, Crop_545_2,
				Crop_545_3, Crop_545_6, Crop_557_1, Crop_557_2, Crop_557_3, Crop_558_1,
				Crop_558_2, Crop_558_3, Crop_559_1, Crop_559_2, Crop_559_3, Crop_560_1,
				Crop_560_2, Crop_560_3, Crop_561_1, Crop_561_2, Crop_561_3, Crop_562_1,
				Crop_562_2, Crop_562_3, Crop_562_6, Crop_563_1, Crop_563_2, Crop_563_3,
				Crop_564_1, Crop_564_2, Crop_564_3, Crop_565_1, Crop_565_2, Crop_565_3,
				Crop_566_1, Crop_566_2, Crop_567_1, Crop_567_2, Crop_568_1, Crop_568_2,
				Crop_568_3, Crop_569_1, Crop_569_2, Crop_569_3, Crop_570_1, Crop_570_2,
				Crop_571_1, Crop_571_2, Crop_571_3, Crop_572_1, Crop_572_2, Crop_573_1,
				Crop_573_2, Crop_573_3, Crop_574_1, Crop_574_2, Crop_574_3, Crop_575_1,
				Crop_575_2, Crop_575_3, Crop_576_1, Crop_576_2, Crop_576_3, Crop_577_1,
				Crop_577_2, Crop_578_1, Crop_578_2, Crop_578_3, Crop_579_1, Crop_579_2,
				Crop_579_3, Crop_580_1, Crop_580_2, Crop_580_3, Crop_581_1, Crop_581_2,
				Crop_581_3, Crop_582_0, Crop_582_1, Crop_582_2, Crop_582_3, Crop_582_6,
				Crop_583_1, Crop_583_2, Crop_583_3, Crop_584_1, Crop_584_2, Crop_584_3,
				Crop_585_1, Crop_585_2, Crop_585_3, Crop_586_1, Crop_586_2, Crop_586_3,
				Crop_600_1, Crop_600_2, Crop_600_3, Crop_601_1, Crop_601_2, Crop_601_3,
				Crop_602_1, Crop_602_2, Crop_602_3, Crop_603_1, Crop_603_2, Crop_603_3,
				Crop_604_1, Crop_604_2, Crop_604_3, Crop_605_1, Crop_605_2, Crop_605_3,
				Crop_606_1, Crop_606_2, Crop_606_3, Crop_607_1, Crop_607_2, Crop_607_3,
				Crop_608_1, Crop_608_2, Crop_608_3, Crop_609_1, Crop_609_2, Crop_609_3,
				Crop_610_1, Crop_610_2, Crop_610_3, Crop_611_1, Crop_611_2, Crop_611_3,
				Crop_612_0, Crop_612_1, Crop_612_2, Crop_612_3, Crop_612_6, Crop_613_0,
				Crop_613_1, Crop_613_2, Crop_613_3, Crop_613_6, Crop_614_0, Crop_614_1,
				Crop_614_2, Crop_614_3, Crop_614_6, Crop_615_0, Crop_615_1, Crop_615_2,
				Crop_615_3, Crop_615_6, Crop_616_0, Crop_616_1, Crop_616_2, Crop_616_3,
				Crop_616_6, Crop_617_0, Crop_617_1, Crop_617_2, Crop_617_3, Crop_617_6,
				Crop_618_0, Crop_618_1, Crop_618_2, Crop_618_3, Crop_618_6, Crop_619_1,
				Crop_619_2, Crop_619_3, Crop_620_1, Crop_620_2, Crop_620_3, Crop_620_6,
				Crop_621_0, Crop_621_1, Crop_621_2, Crop_621_3, Crop_621_6, Crop_622_0,
				Crop_622_1, Crop_622_2, Crop_622_3, Crop_622_6, Crop_623_0, Crop_623_1,
				Crop_623_2, Crop_623_3, Crop_623_6, Crop_624_0, Crop_624_1, Crop_624_2,
				Crop_624_3, Crop_624_6, Crop_625_0, Crop_625_1, Crop_625_2, Crop_625_3,
				Crop_625_6, Crop_626_0, Crop_626_1, Crop_626_2, Crop_626_3, Crop_626_6,
				Crop_627_0, Crop_627_1, Crop_627_2, Crop_627_3, Crop_627_6, Crop_700_1,
				Crop_700_2, Crop_700_3, Crop_702_0, Crop_702_1, Crop_702_2, Crop_702_3,
				Crop_702_6, Crop_703_0, Crop_703_1, Crop_703_2, Crop_703_3, Crop_703_6,
				Crop_704_0, Crop_704_1, Crop_704_2, Crop_704_3, Crop_704_6, Crop_706_0,
				Crop_706_1, Crop_706_2, Crop_706_3, Crop_706_6, Crop_707_0, Crop_707_1,
				Crop_707_2, Crop_707_3, Crop_707_6, Crop_708_0, Crop_708_1, Crop_708_2,
				Crop_708_3, Crop_708_6, Crop_709_0, Crop_709_1, Crop_709_2, Crop_709_3,
				Crop_709_6, Crop_710_0, Crop_710_1, Crop_710_2, Crop_710_3, Crop_710_6,
				Crop_711_0, Crop_711_1, Crop_711_2, Crop_711_3, Crop_711_6, Crop_712_0,
				Crop_712_1, Crop_712_2, Crop_712_3, Crop_712_6, Crop_713_0, Crop_713_1,
				Crop_713_2, Crop_713_3, Crop_713_6, Crop_714_0, Crop_714_1, Crop_714_2,
				Crop_714_3, Crop_714_6, Crop_715_0, Crop_715_1, Crop_715_2, Crop_715_3,
				Crop_715_6, Crop_716_0, Crop_716_1, Crop_716_2, Crop_716_3, Crop_716_6,
				Crop_717_0, Crop_717_1, Crop_717_2, Crop_717_3, Crop_717_6, Crop_718_0,
				Crop_718_1, Crop_718_2, Crop_718_3, Crop_718_6, Crop_719_0, Crop_719_1,
				Crop_719_2, Crop_719_3, Crop_719_6, Crop_720_0, Crop_720_1, Crop_720_2,
				Crop_720_3, Crop_720_6, Crop_721_0, Crop_721_1, Crop_721_2, Crop_721_3,
				Crop_721_6, Crop_722_0, Crop_722_1, Crop_722_2, Crop_722_3, Crop_722_6,
				Crop_723_0, Crop_723_1, Crop_723_2, Crop_723_3, Crop_723_6, Crop_724_0,
				Crop_724_1, Crop_724_2, Crop_724_3, Crop_724_6, Crop_725_0, Crop_725_1,
				Crop_725_2, Crop_725_3, Crop_725_6, Crop_726_0, Crop_726_1, Crop_726_2,
				Crop_726_3, Crop_726_6, Crop_727_0, Crop_727_1, Crop_727_2, Crop_727_3,
				Crop_727_6, Crop_728_0, Crop_728_1, Crop_728_2, Crop_728_3, Crop_728_6,
				Crop_729_0, Crop_729_1, Crop_729_2, Crop_729_3, Crop_729_6, Crop_730_0,
				Crop_730_1, Crop_730_2, Crop_730_3, Crop_730_6, Crop_731_0, Crop_731_1,
				Crop_731_2, Crop_731_3, Crop_731_6, Crop_732_0, Crop_732_1, Crop_732_2,
				Crop_732_3, Crop_732_6, Crop_733_0, Crop_733_1, Crop_733_2, Crop_733_3,
				Crop_733_6, Crop_734_0, Crop_734_1, Crop_734_2, Crop_734_3, Crop_734_6,
				Crop_735_0, Crop_735_1, Crop_735_2, Crop_735_3, Crop_735_6, Crop_736_0,
				Crop_736_1, Crop_736_2, Crop_736_3, Crop_736_6, Crop_737_0, Crop_737_1,
				Crop_737_2, Crop_737_3, Crop_737_6, Crop_738_0, Crop_738_1, Crop_738_2,
				Crop_738_3, Crop_738_6, Crop_739_0, Crop_739_1, Crop_739_2, Crop_739_3,
				Crop_739_6, Crop_740_0, Crop_740_1, Crop_740_2, Crop_740_3, Crop_740_6,
				Crop_741_0, Crop_741_1, Crop_741_2, Crop_741_3, Crop_741_6, Crop_742_0,
				Crop_742_1, Crop_742_2, Crop_742_3, Crop_742_6, Crop_743_0, Crop_743_1,
				Crop_743_2, Crop_743_3, Crop_743_6, Crop_744_0, Crop_744_1, Crop_744_2,
				Crop_744_3, Crop_744_6, Crop_745_0, Crop_745_1, Crop_745_2, Crop_745_3,
				Crop_745_6, Crop_746_0, Crop_746_1, Crop_746_2, Crop_746_3, Crop_746_6,
				Crop_747_0, Crop_747_1, Crop_747_2, Crop_747_3, Crop_747_6, Crop_749_1,
				Crop_749_2, Crop_749_3, Crop_750_0, Crop_750_1, Crop_750_2, Crop_750_3,
				Crop_750_6, Crop_751_0, Crop_751_1, Crop_751_2, Crop_751_3, Crop_751_6,
				Crop_752_0, Crop_752_1, Crop_752_2, Crop_752_3, Crop_752_6, Crop_753_0,
				Crop_753_1, Crop_753_2, Crop_753_3, Crop_753_6, Crop_754_1, Crop_754_2,
				Crop_754_3, Crop_757_0, Crop_757_1, Crop_757_2, Crop_757_3, Crop_757_6,
				Crop_758_0, Crop_758_1, Crop_758_2, Crop_758_3, Crop_758_6, Crop_759_0,
				Crop_759_1, Crop_759_2, Crop_759_3, Crop_759_6, Crop_760_0, Crop_760_1,
				Crop_760_2, Crop_760_3, Crop_760_6, Crop_761_0, Crop_761_1, Crop_761_2,
				Crop_761_3, Crop_761_6, Crop_762_0, Crop_762_1, Crop_762_2, Crop_762_3,
				Crop_762_6, Crop_763_0, Crop_763_1, Crop_763_2, Crop_763_3, Crop_763_6,
				Crop_764_0, Crop_764_1, Crop_764_2, Crop_764_3, Crop_764_6, Crop_765_0,
				Crop_765_1, Crop_765_2, Crop_765_3, Crop_765_6, Crop_766_0, Crop_766_1,
				Crop_766_2, Crop_766_3, Crop_766_6, Crop_767_0, Crop_767_1, Crop_767_2,
				Crop_767_3, Crop_767_6, Crop_768_0, Crop_768_1, Crop_768_2, Crop_768_3,
				Crop_768_6, Crop_769_0, Crop_769_1, Crop_769_2, Crop_769_3, Crop_769_6,
				Crop_770_0, Crop_770_1, Crop_770_2, Crop_770_3, Crop_770_6, Crop_771_0,
				Crop_771_1, Crop_771_2, Crop_771_3, Crop_771_6, Crop_772_0, Crop_772_1,
				Crop_772_2, Crop_772_3, Crop_772_6, Crop_773_0, Crop_773_1, Crop_773_2,
				Crop_773_3, Crop_773_6, Crop_774_0, Crop_774_1, Crop_774_2, Crop_774_3,
				Crop_774_6, Crop_775_0, Crop_775_1, Crop_775_2, Crop_775_3, Crop_775_6,
				Crop_776_0, Crop_776_1, Crop_776_2, Crop_776_3, Crop_776_6, Crop_778_0,
				Crop_778_1, Crop_778_2, Crop_778_3, Crop_778_6, Crop_779_0, Crop_779_1,
				Crop_779_2, Crop_779_3, Crop_779_6, Crop_780_0, Crop_780_1, Crop_780_2,
				Crop_780_3, Crop_780_6, Crop_781_0, Crop_781_1, Crop_781_2, Crop_781_3,
				Crop_781_6, Crop_783_0, Crop_783_1, Crop_783_2, Crop_783_3, Crop_783_6,
				Crop_790_0, Crop_790_1, Crop_790_2, Crop_790_3, Crop_790_6, Crop_791_0,
				Crop_791_1, Crop_791_2, Crop_791_3, Crop_791_6, Crop_792_0, Crop_792_1,
				Crop_792_2, Crop_792_3, Crop_792_6, Crop_793_0, Crop_793_1, Crop_793_2,
				Crop_793_3, Crop_793_6, Crop_794_0, Crop_794_1, Crop_794_2, Crop_794_3,
				Crop_794_6, Crop_795_0, Crop_795_1, Crop_795_2, Crop_795_3, Crop_795_6,
				Crop_796_0, Crop_796_1, Crop_796_2, Crop_796_3, Crop_796_6, Crop_797_0,
				Crop_797_1, Crop_797_2, Crop_797_3, Crop_797_6, Crop_798_0, Crop_798_1,
				Crop_798_2, Crop_798_3, Crop_798_6, Crop_799_0, Crop_799_1, Crop_799_2,
				Crop_799_3, Crop_799_6, Crop_800_0, Crop_800_1, Crop_800_2, Crop_800_3,
				Crop_800_6, Crop_801_0, Crop_801_1, Crop_801_2, Crop_801_3, Crop_801_6,
				Crop_802_0, Crop_802_1, Crop_802_2, Crop_802_3, Crop_802_6, Crop_803_0,
				Crop_803_1, Crop_803_2, Crop_803_3, Crop_803_6, Crop_804_0, Crop_804_1,
				Crop_804_2, Crop_804_3, Crop_804_6, Crop_805_0, Crop_805_1, Crop_805_2,
				Crop_805_3, Crop_805_6, Crop_806_0, Crop_806_1, Crop_806_2, Crop_806_3,
				Crop_806_6, Crop_807_0, Crop_807_1, Crop_807_2, Crop_807_3, Crop_807_6,
				Crop_808_0, Crop_808_1, Crop_808_2, Crop_808_3, Crop_808_6, Crop_809_0,
				Crop_809_1, Crop_809_2, Crop_809_3, Crop_809_6, Crop_813_0, Crop_813_1,
				Crop_813_2, Crop_813_3, Crop_814_0, Crop_814_1, Crop_814_2, Crop_814_3,
				Crop_814_6, Crop_815_0, Crop_815_1, Crop_815_2, Crop_815_3, Crop_815_6,
				Crop_816_0, Crop_816_1, Crop_816_2, Crop_816_3, Crop_816_6, Crop_817_0,
				Crop_817_1, Crop_817_2, Crop_817_3, Crop_817_6, Crop_818_0, Crop_818_1,
				Crop_818_2, Crop_818_3, Crop_818_6, Crop_819_0, Crop_819_1, Crop_819_2,
				Crop_819_3, Crop_819_6, Crop_820_0, Crop_820_1, Crop_820_2, Crop_820_3,
				Crop_820_6, Crop_821_0, Crop_821_1, Crop_821_2, Crop_821_3, Crop_821_6,
				Crop_822_0, Crop_822_1, Crop_822_2, Crop_822_3, Crop_822_6, Crop_823_0,
				Crop_823_1, Crop_823_2, Crop_823_3, Crop_823_6, Crop_824_0, Crop_824_1,
				Crop_824_2, Crop_824_3, Crop_824_6, Crop_825_0, Crop_825_1, Crop_825_2,
				Crop_825_3, Crop_825_6, Crop_826_0, Crop_826_1, Crop_826_2, Crop_826_3,
				Crop_826_6, Crop_827_0, Crop_827_1, Crop_827_2, Crop_827_3, Crop_827_6,
				Crop_828_0, Crop_828_1, Crop_828_2, Crop_828_3, Crop_828_6, Crop_829_0,
				Crop_829_1, Crop_829_2, Crop_829_3, Crop_829_6, Crop_830_0, Crop_830_1,
				Crop_830_2, Crop_830_3, Crop_830_6, Crop_831_0, Crop_831_1, Crop_831_2,
				Crop_831_3, Crop_831_6, Crop_832_0, Crop_832_1, Crop_832_2, Crop_832_3,
				Crop_832_6, Crop_833_0, Crop_833_1, Crop_833_2, Crop_833_3, Crop_833_6,
				Crop_834_0, Crop_834_1, Crop_834_2, Crop_834_3, Crop_834_6, Crop_835_0,
				Crop_835_1, Crop_835_2, Crop_835_3, Crop_835_6, Crop_848_0, Crop_848_1,
				Crop_848_2, Crop_848_3, Crop_848_6, Crop_849_0, Crop_849_1, Crop_849_2,
				Crop_849_3, Crop_849_6, Crop_850_0, Crop_850_1, Crop_850_2, Crop_850_3,
				Crop_850_6, Crop_851_0, Crop_851_1, Crop_851_2, Crop_851_3, Crop_851_6,
				Crop_852_0, Crop_852_1, Crop_852_2, Crop_852_3, Crop_852_6, Crop_853_0,
				Crop_853_1, Crop_853_2, Crop_853_3, Crop_853_6, Crop_854_0, Crop_854_1,
				Crop_854_2, Crop_854_3, Crop_854_6, Crop_855_0, Crop_855_1, Crop_855_2,
				Crop_855_3, Crop_855_6, Crop_856_0, Crop_856_1, Crop_856_2, Crop_856_3,
				Crop_856_6, Crop_857_0, Crop_857_1, Crop_857_2, Crop_857_3, Crop_857_6,
				Crop_858_0, Crop_858_1, Crop_858_2, Crop_858_3, Crop_858_6, Crop_859_0,
				Crop_859_1, Crop_859_2, Crop_859_3, Crop_859_6, Crop_861_0, Crop_861_1,
				Crop_861_2, Crop_861_3, Crop_861_6, Crop_862_0, Crop_862_1, Crop_862_2,
				Crop_862_3, Crop_862_6, Crop_863_0, Crop_863_1, Crop_863_2, Crop_863_3,
				Crop_863_6, Crop_864_0, Crop_864_1, Crop_864_2, Crop_864_3, Crop_864_6,
				Crop_865_0, Crop_865_1, Crop_865_2, Crop_865_3, Crop_865_6, Crop_866_0,
				Crop_866_1, Crop_866_2, Crop_866_3, Crop_866_6, Crop_871_0, Crop_871_1,
				Crop_871_2, Crop_871_3, Crop_871_6, Crop_883_0, Crop_883_1, Crop_883_2,
				Crop_883_3, Crop_883_6, Crop_884_0, Crop_884_1, Crop_884_2, Crop_884_3,
				Crop_884_6, Crop_887_0, Crop_887_1, Crop_887_2, Crop_887_3, Crop_887_6,
				Crop_888_0, Crop_888_1, Crop_888_2, Crop_888_3, Crop_888_6, Crop_889_0,
				Crop_889_1, Crop_889_2, Crop_889_3, Crop_889_6, Crop_890_0, Crop_890_1,
				Crop_890_2, Crop_890_3, Crop_890_6, Crop_894_0, Crop_894_1, Crop_894_2,
				Crop_894_3, Crop_894_6, Crop_895_0, Crop_895_1, Crop_895_2, Crop_895_3,
				Crop_895_6, Crop_896_0, Crop_896_1, Crop_896_2, Crop_896_3, Crop_896_6,
				Crop_897_0, Crop_897_1, Crop_897_2, Crop_897_3, Crop_897_6, Crop_898_0,
				Crop_898_1, Crop_898_2, Crop_898_3, Crop_898_6, Crop_899_0, Crop_899_1,
				Crop_899_2, Crop_899_3, Crop_899_6, Crop_900_0, Crop_900_1, Crop_900_2,
				Crop_900_3, Crop_900_6, Crop_901_0, Crop_901_1, Crop_901_2, Crop_901_3,
				Crop_901_6, Crop_902_0, Crop_902_1, Crop_902_2, Crop_902_3, Crop_902_6,
				Crop_903_0, Crop_903_1, Crop_903_2, Crop_903_3, Crop_903_6, Crop_904_0,
				Crop_904_1, Crop_904_2, Crop_904_3, Crop_904_6, Crop_905_0, Crop_905_1,
				Crop_905_2, Crop_905_3, Crop_905_6, Crop_906_0, Crop_906_1, Crop_906_2,
				Crop_906_3, Crop_906_6, Crop_907_0, Crop_907_1, Crop_907_2, Crop_907_3,
				Crop_907_6, Crop_908_0, Crop_908_1, Crop_908_2, Crop_908_3, Crop_908_6,
				Crop_909_0, Crop_909_1, Crop_909_2, Crop_909_3, Crop_909_6, Crop_910_0,
				Crop_910_1, Crop_910_2, Crop_910_3, Crop_910_6, Crop_911_0, Crop_911_1,
				Crop_911_2, Crop_911_3, Crop_911_6, Crop_912_0, Crop_912_1, Crop_912_2,
				Crop_912_3, Crop_912_6, Crop_913_0, Crop_913_1, Crop_913_2, Crop_913_3,
				Crop_913_6, Crop_914_0, Crop_914_1, Crop_914_2, Crop_914_3, Crop_914_6,
				Crop_915_0, Crop_915_1, Crop_915_2, Crop_915_3, Crop_915_6, Crop_916_0,
				Crop_916_1, Crop_916_2, Crop_916_3, Crop_916_6, Crop_917_0, Crop_917_1,
				Crop_917_2, Crop_917_3, Crop_917_6, Crop_918_0, Crop_918_1, Crop_918_2,
				Crop_918_3, Crop_918_6, Crop_919_0, Crop_919_1, Crop_919_2, Crop_919_3,
				Crop_919_6, Crop_920_0, Crop_920_1, Crop_920_2, Crop_920_3, Crop_920_6,
				Crop_921_0, Crop_921_1, Crop_921_2, Crop_921_3, Crop_921_6, Crop_922_0,
				Crop_922_1, Crop_922_2, Crop_922_3, Crop_922_6, Crop_923_0, Crop_923_1,
				Crop_923_2, Crop_923_3, Crop_923_6, Crop_924_0, Crop_924_1, Crop_924_2,
				Crop_924_3, Crop_924_6, Crop_933_0, Crop_933_1, Crop_933_2, Crop_933_3,
				Crop_933_6, Crop_934_0, Crop_934_1, Crop_934_2, Crop_934_3, Crop_934_6,
				Crop_935_0, Crop_935_1, Crop_935_2, Crop_935_3, Crop_935_6, Crop_936_0,
				Crop_936_1, Crop_936_2, Crop_936_3, Crop_936_6, Crop_937_0, Crop_937_1,
				Crop_937_2, Crop_937_3, Crop_937_6, Crop_938_0, Crop_938_1, Crop_938_2,
				Crop_938_3, Crop_938_6, Crop_939_0, Crop_939_1, Crop_939_2, Crop_939_3,
				Crop_939_6, Crop_940_0, Crop_940_1, Crop_940_2, Crop_940_3, Crop_940_6,
				Crop_941_0, Crop_941_1, Crop_941_2, Crop_941_3, Crop_941_6, Crop_942_0,
				Crop_942_1, Crop_942_2, Crop_942_3, Crop_942_6, Crop_951_0, Crop_951_1,
				Crop_951_2, Crop_951_3, Crop_951_6, Crop_952_0, Crop_952_1, Crop_952_2,
				Crop_952_3, Crop_952_6, Crop_953_0, Crop_953_1, Crop_953_2, Crop_953_3,
				Crop_953_6, Crop_954_0, Crop_954_1, Crop_954_2, Crop_954_3, Crop_954_6,
				Crop_955_0, Crop_955_1, Crop_955_2, Crop_955_3, Crop_955_6, Crop_956_0,
				Crop_956_1, Crop_956_2, Crop_956_3, Crop_956_6, Crop_1000_1, Crop_1000_2,
				Crop_1000_3, Crop_1001_1, Crop_1001_2, Crop_1001_3, Crop_1002_1, Crop_1002_2,
				Crop_1002_3, Crop_1003_1, Crop_1003_2, Crop_1003_3, Crop_1004_1, Crop_1004_2,
				Crop_1004_3, Crop_1005_1, Crop_1005_2, Crop_1005_3, Crop_1006_1, Crop_1006_2,
				Crop_1006_3, Crop_1007_1, Crop_1007_2, Crop_1007_3, Crop_1008_1, Crop_1008_2,
				Crop_1008_3, Crop_1009_1, Crop_1009_2, Crop_1009_3, Crop_1010_1, Crop_1010_2,
				Crop_1010_3, Crop_1011_1, Crop_1011_2, Crop_1011_3, Crop_1012_1, Crop_1012_2,
				Crop_1012_3, Crop_1013_1, Crop_1013_2, Crop_1013_3, Crop_1014_1, Crop_1014_2,
				Crop_1014_3, Crop_1015_1, Crop_1015_2, Crop_1015_3, Crop_1016_1, Crop_1016_2,
				Crop_1016_3, Crop_1017_0, Crop_1017_1, Crop_1017_2, Crop_1017_3, Crop_1018_1,
				Crop_1018_2, Crop_1018_3, Crop_1019_1, Crop_1019_2, Crop_1019_3, Crop_1020_1,
				Crop_1020_2, Crop_1020_3, Crop_1021_1, Crop_1021_2, Crop_1021_3, Crop_1022_1,
				Crop_1022_2, Crop_1022_3, Crop_1023_1, Crop_1023_2, Crop_1023_3, Crop_1024_0,
				Crop_1024_1, Crop_1024_2, Crop_1024_3, Crop_1025_1, Crop_1025_2, Crop_1025_3,
				Crop_1026_1, Crop_1026_2, Crop_1026_3, Crop_1027_1, Crop_1027_2, Crop_1027_3,
				Crop_1028_0, Crop_1028_1, Crop_1028_2, Crop_1028_3, Crop_1029_0, Crop_1029_1,
				Crop_1029_2, Crop_1029_3, Crop_1030_0, Crop_1030_1, Crop_1030_2, Crop_1030_3,
				Crop_1031_0, Crop_1031_1, Crop_1031_2, Crop_1031_3, Crop_1032_0, Crop_1032_1,
				Crop_1032_2, Crop_1032_3, Crop_1033_0, Crop_1033_1, Crop_1033_2, Crop_1033_3,
				Crop_1034_0, Crop_1034_1, Crop_1034_2, Crop_1034_3, Crop_1035_0, Crop_1035_1,
				Crop_1035_2, Crop_1035_3, Crop_1036_0, Crop_1036_1, Crop_1036_2, Crop_1036_3,
				Crop_1037_0, Crop_1037_1, Crop_1037_2, Crop_1037_3, Crop_1038_1, Crop_1038_2,
				Crop_1038_3, Crop_1039_1, Crop_1039_2, Crop_1039_3, Crop_1040_1, Crop_1040_2,
				Crop_1040_3, Crop_1041_1, Crop_1041_2, Crop_1041_3, Crop_1042_1, Crop_1042_2,
				Crop_1042_3, Crop_1043_1, Crop_1043_2, Crop_1043_3, Crop_1044_1, Crop_1044_2,
				Crop_1044_3, Crop_1045_1, Crop_1045_2, Crop_1045_3, Crop_1046_1, Crop_1046_2,
				Crop_1046_3, Crop_1047_1, Crop_1047_2, Crop_1047_3, Crop_1048_0, Crop_1048_1,
				Crop_1048_2, Crop_1048_3,
			];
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
		Assets.loadLibrary(libraryId).onComplete(function(lib:AssetLibrary):Void {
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
		}).onError(function(err:Dynamic):Void {
			// 库拉不起来（未声明/文件缺失）：按原版「类不存在」处理，留痕不抛；
			// 空剪辑上登记的写无对象可作用，随条目一并丢弃
			trace("SymbolClass: 库加载失败 " + libraryId + " (" + Std.string(err) + ")");
			DiagLog.assetLibraryFailed(libraryId, err); // PORT-NOTE: 诊断打点，不改行为（// issue #184）——原 trace 保留（trace 钩子会另记一行 CAT_TRACE）
			loadingLibraries = [for (id in loadingLibraries) if (id != libraryId) id];
			pending = [for (entry in pending) if (entry.libraryId != libraryId) entry];
			pendingBitmaps = [for (entry in pendingBitmaps) if (entry.libraryId != libraryId) entry];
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
				return;
			}
		}
		if (!library.bind(symbolName, target)) {
			trace("SymbolClass: 符号不存在 " + libraryId + ":" + symbolName);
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
