package shim;

import common.Consts;
import module.FarmApplication;

/**
 * shim.AndroidHiddenUi —— android 界面隐藏面的判定核与接线（// issue
 * #465：write-tests 阶段立契约，implement 原地填实——shouldHide 闭集判
 * 定 + install 的 #if android visible 翻转；契约钉死在
 * test/shim/AndroidHiddenUiTest.hx）。
 *
 * 为什么存在（// issue #465，所有者 2026-12-29）：android 真机上右侧
 * 「好友和同学」侧边栏（收起时的竖条和展开后的面板）与右下角绿色圆形刷新
 * 按钮都用不上——隐藏掉，**功能不动**：好友模块与按钮的代码保留、照常
 * 加载、监听不动（按钮的 MSG_SWITCH_USER 金币同步监听正是 android 上在家
 * 刷新的回填通道，src/shim/RefreshButton.hx 类头 issue #465 节），只是看
 * 不见也点不到——visible = false 即两者兼得（openfl 命中测试跳过不可见
 * 对象）。deviation 候选「android 隐藏好友侧边栏和刷新按钮」在本类头点
 * 名，由人登记，agent 不写 spec/。
 *
 * html5 **不接本类**：issue 明确只在 android 生效（#if android）——场景
 * 对拍（tools/scenario.mjs clickRefresh 与好友相关场景）和画面基线都依赖
 * 两者可见。
 *
 * 判定核/接线分离（TouchGestureModel 判定核 + TouchInputRuntime 接线同款
 * 模式）：本类只答「该隐藏哪些」的纯问题（eval 可测），#if android 的接线
 *（farmView 层 visible 翻转 + 按钮本体 visible 翻转）归 implement 的
 * runtime 面——新接线点跟在 FarmApplication.startup 末尾现有的
 * shim.RefreshButton.install(this) 旁边（issue 实现方向，只加一行）。
 * 隐藏面闭集只有两个名字：
 *  - 好友层整层：Consts.LAYER_FRIEND（app.farmView.getLayerByName 取，
 *    module/FarmStage.hx:214 建层、ModuleFriends 装进去，FarmApplication
 *    .hx:922-925）。不改 FriendsView——收起态竖条与展开面板同层，整层
 *    visible=false 一并隐掉。
 *  - 刷新按钮本体：名 REFRESH_BUTTON_NAME，挂 LAYER_TOPMOST。**不隐藏
 *    LAYER_TOPMOST 本身**——重载转圈遮罩（UserChangingBar）与 GameGuide
 *    同层，整层隐了重载期间的遮罩就没了。
 * 任何别的名字一律不隐。
 */
class AndroidHiddenUi {
	/** 刷新按钮本体的定位名——shim.RefreshButton ctor 的 `this.name =
	 * "__refresh__"`（src/shim/RefreshButton.hx:114，tools/scenario.mjs
	 * clickRefresh 执行器与探针同键）。隐藏判定按名走，接线侧与判定核共
	 * 用本常量防两处字面漂移。 */
	public static final REFRESH_BUTTON_NAME:String = "__refresh__";

	/**
	 * android 构建里该名字的显示对象是否隐藏（// issue #465 隐藏面唯一判
	 * 定入口；闭集 = 好友层 Consts.LAYER_FRIEND + 刷新按钮本体名，见类
	 * 头）。入参是显示对象的 name（层名在 FarmStage 建层时按 Consts.
	 * LAYER_* 钉，FarmStage.hx:214 一系）。
	 */
	public static function shouldHide(param1:String):Bool {
		return param1 == Consts.LAYER_FRIEND || param1 == REFRESH_BUTTON_NAME;
	}

	/**
	 * 挂载 hook（// issue #465 实现方向「只加一行」）：跟在
	 * FarmApplication.startup 末尾 shim.RefreshButton.install(this) 旁
	 *（必须在其后——按钮实例先在 LAYER_TOPMOST 上存在，本钩才找得到）。
	 * 体整段 #if android（TouchInput.install 同款闸）：html5 编译进本类
	 * 但从不激活，场景对拍/画面基线不漂移；处理函数不加闸，html5/eval
	 * 构建替 android 挡常规类型错。两件隐藏逐字对应类头闭集：
	 *  - 好友层整层 visible=false——收起态竖条与展开面板同层，一并隐掉；
	 *    普查确认没有任何代码对该层写 visible（visible 写入全在
	 *    FriendsView 子件/窗口/光标件上，PR 说明登记），翻转一次即稳定。
	 *  - 刷新按钮本体按名隐——LAYER_TOPMOST 整层不隐（UserChangingBar
	 *    转圈遮罩与 GameGuide 同层，整层隐了重载遮罩就没了）。
	 * 隐藏判定经 shouldHide 单口路由：闭集表（AndroidHiddenUiTest）与
	 * 接线同一判定源，闭集外任何名字进不来。
	 */
	public static function install(app:FarmApplication):Void {
		#if android
		applyHiddenUi(app);
		#end
	}

	// 处理函数本体不加闸（TouchInput 同款纪律）：所有目标都参与类型检查，
	// html5/eval 构建替 android 挡住常规类型错——闸内只剩一行调用的形状；
	// android 专属面再由 cpp typer 全量扫描收口（tools/scan_cpp_typer.sh）。
	// 两件隐藏逐字对应类头闭集，判定经 shouldHide 单口路由——闭集表
	//（AndroidHiddenUiTest）与接线同一判定源，闭集外任何名字进不来
	private static function applyHiddenUi(app:FarmApplication):Void {
		if (app == null || app.farmView == null) {
			return;
		}
		if (shouldHide(Consts.LAYER_FRIEND) == true) {
			var friendLayer = app.farmView.getLayerByName(Consts.LAYER_FRIEND);
			if (friendLayer != null) {
				friendLayer.visible = false;
			}
		}
		if (shouldHide(REFRESH_BUTTON_NAME) == true) {
			var topLayer = app.farmView.getLayerByName(Consts.LAYER_TOPMOST);
			if (topLayer != null) {
				var button = topLayer.getChildByName(REFRESH_BUTTON_NAME);
				if (button != null) {
					button.visible = false;
				}
			}
		}
	}
}
