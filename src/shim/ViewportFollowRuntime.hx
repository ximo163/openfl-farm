package shim;

import com.qzone.qui.containers.TitleWindow;
import com.qzone.qui.managers.PopUpLayer;
import com.qzone.qui.managers.PopUpManager;
import framework.layers.FarmLayer;
import module.uitools.widgets.NavigationBar;
import module.uitools.widgets.ToolBar;
import module.warehouse.bag.MyBagView;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.Stage;
import openfl.events.Event;

/**
 * shim.ViewportFollowRuntime —— 视口高度重算后 UI 跟随者的通知接线（// issue
 * #483 要做什么 4；判定核 shim.ViewportRemapModel、执行 PlayerBox.
 * remapToWindow 都在别处，本类只做「跟着更新」这一段）。
 *
 * 为什么存在：视口重算改的是舞台逻辑高（Stage.__setLogicalSize →
 * stageHeight 407→461 一类），但工具栏/背包栏的锚定、qui 弹窗的居中、
 * FarmLayer 的 scrollRect 视口全是**各自建窗/建件时读一次 stageHeight**
 * 的（原版 Flash 播放器盒子钉死 860×500、舞台永不 resize，读一次就够——
 * AS3 全树只有 FriendsView 一处监听 stage Event.RESIZE，AppStage 的
 * handleResized 是空方法，见 main3 反编译普查）。#483 前视口只在 install
 * 落一次、此后不变，这个「读一次」约定无害；#483 起 remapToWindow 会把
 * 逻辑高改掉，锚定旧值的跟随者就浮在半空——issue 现象里「工具栏被抬到
 * 白边上方」正是 ToolBar 的 y=stageHeight-height+1 停在旧高上。
 *
 * 通知通道：stage 的 Event.RESIZE。openfl 只在逻辑尺寸真变了才派发它
 *（Stage.__resize 尾部 stageWidth/stageHeight 与缓存不同才 __dispatch，
 * 窗口 resize 而逻辑尺寸不变时**不**派发），而 install/remapToWindow 走的
 * __setLogicalSize 恰好必派发——本类监听它即「视口真的变了」的精确信号，
 * 已监听 RESIZE 的跟随者（FriendsView——原版自带；shim.RefreshButton——
 * 自家 onStageResized）自动跟上，不用本类管。
 *
 * 没监听的五件（issue 点名清单）本类逐个补通知——**不改它们的定位公式**：
 * 重算后把各自现成的公式重跑一遍（调用它们自己的方法，不在本类复写数值）：
 * - 工具栏 module.uitools.widgets.ToolBar.adjustPosition（y=stageHeight-
 *   height+1，底部锚——白边现象的主受害者）；
 * - 背包栏 module.warehouse.bag.MyBagView.adjustPosition（y=stageHeight-
 *   58-height，底部锚；不上树时不被走到，天然只在可见时管）；
 * - 右上角图标 module.uitools.widgets.NavigationBar.adjustPosition
 *   （x=stageWidth-width-gapH；remap 只改逻辑高、stageWidth 恒 1024，本件
 *   实际不动——issue 把它列进清单，照通知，重跑幂等）；
 * - 窗口居中 com.qzone.qui.managers.PopUpManager.centerPopUp——只对
 *   TitleWindow 族重跑（BaseWindow 全族 extends TitleWindow；ComboBox 的
 *   下拉是 addPopUp(param3=false) 从不居中、Sprite 浮件 dogTip/
 *   LevelUpWindow/MonthEndWin 不是「窗」，都不碰——详见下「范围外」）；
 * - 场景可拖动范围 framework.layers.FarmLayer（含 LAYER_WILD 那只）：
 *   视口宽高与拖动钳制都吃 buildLayers 建层时写的 width/height，重算后
 *   重赋 stage 现值 + reRoll()（FarmStage.buildLayers 的同一条公式）。
 *
 * 为什么走全树扫描而不是持引用：跟随者散在四五个模块里、按需建/按需上树
 *（MyBagView 第一次开背包才建），shim 持引用要在各模块装配点逐个接线；
 * 从 stage 扫一遍类型闭集（每次 RESIZE 一趟，android 会话里个位数次）
 * 自含且不漏。扫描不进匹配件的子树（它们的子件全是内容坐标，无 stage
 * 锚定件；FarmLayer 子树是全场景最重的一棵，跳过也是扫描成本的主要目的）。
 *
 * install 体整段 #if android（KeyboardRestoreRuntime/TouchInput 同款闸）：
 * html5/桌面编译进本类但从不激活（桌面 860 固定窗无重映射、html5 不重映射
 * ——remapToWindow 的调用方只在 android 闸内，RESIZE 根本不来），行为一
 * 字不变（issue 硬要求「html5 和桌面不变」）。
 *
 * —— 范围外（issue 未点名/改不动公式本体的，登记成 followup 不在本单扩）——
 * - UserChangingBar 的全屏遮罩/转圈（构造时一次 drawRect(0,0,stageW,stageH)
 *   + 居中，没有可重跑的现成方法；重算期间正在重载的遮罩会矮一截，重载结
 *   束自然换新）；
 * - ToolBoxBar（鼠标跟随件，每次现身自己 adjustPosition，旧值活不过一次
 *   交互）；Sprite 浮件弹窗（dogTip/LevelUpWindow/MonthEndWin）与 PopUpLayer
 *   的模态遮罩（addPopUp 时按当时舞台画的 Rectangle）；
 * - 牧场（Master2）同族跟随件——PlayerBox 是全局的但 issue 五件清单全是
 *   农场件，牧场另单；
 * - rasterScale 宽度变化面（issue 要做什么 5 按 issue 原文写成范围外事项：
 *   CacheHiRes/Scale9Skin 的缓存按启动 k 生成，宽度真变了只影响清晰度不
 *   影响布局，重建面大，见 handbook 画面适配页）。
 */
class ViewportFollowRuntime {
	/** install 幂等标记（KeyboardRestoreRuntime.install 同款闸）。 */
	static var installed:Bool = false;

	/**
	 * 接线入口（Main 构造、PlayerBox.install 之后调用——install 那次
	 * RESIZE 在本监听挂上之前派发，此时树上还没有任何跟随者，不需要也
	 * 不该被本类看到；此后每次 remapToWindow 的 RESIZE 都会进本类）。
	 */
	public static function install(stage:Stage):Void {
		#if android
		if (installed || stage == null) {
			return;
		}
		installed = true;
		stage.addEventListener(Event.RESIZE, function(e:Event):Void {
			realignFollowers(stage);
		});
		#end
	}

	/** 视口变了：按新舞台读数把五件跟随者各自现成的定位公式重跑一遍。 */
	private static function realignFollowers(stage:Stage):Void {
		var stageW:Float = stage.stageWidth;
		var stageH:Float = stage.stageHeight;
		realignNode(stage, stageW, stageH);
	}

	/** 全树扫描（类型闭集，类头「为什么走全树扫描」）。匹配件不进子树。 */
	private static function realignNode(node:DisplayObjectContainer, stageW:Float, stageH:Float):Void {
		var i:Int = 0;
		while (i < node.numChildren) {
			var child:DisplayObject = node.getChildAt(i);
			if (Std.isOfType(child, ToolBar)) {
				// 工具栏：底部锚（私有方法即它自己的公式本体，@:privateAccess
				// 只打通调用、不改类——AndroidHiddenUi 不动 module.friend 同款边界）
				@:privateAccess cast(child, ToolBar).adjustPosition();
			} else if (Std.isOfType(child, NavigationBar)) {
				@:privateAccess cast(child, NavigationBar).adjustPosition();
			} else if (Std.isOfType(child, MyBagView)) {
				@:privateAccess cast(child, MyBagView).adjustPosition();
			} else if (Std.isOfType(child, FarmLayer)) {
				realignFarmLayer(cast(child, FarmLayer), stageW, stageH);
			} else if (Std.isOfType(child, PopUpLayer)) {
				recenterPopUps(cast(child, PopUpLayer));
			} else if (Std.isOfType(child, DisplayObjectContainer)) {
				realignNode(cast(child, DisplayObjectContainer), stageW, stageH);
			}
			i++;
		}
	}

	/** 场景滚动层：视口宽高重赋 stage 现值（FarmStage.buildLayers 同一条
	 * 公式的重跑——width/height 是公开量宽高存取器，set_width/set_height
	 * 被 FarmLayer 盖成存值语义）+ reRoll 把 scrollRect 换新。 */
	private static function realignFarmLayer(layer:FarmLayer, stageW:Float, stageH:Float):Void {
		layer.width = stageW;
		layer.height = stageH;
		layer.reRoll();
	}

	/** 窗口居中：弹窗宿主层上的 TitleWindow 族逐个重跑 PopUpManager.
	 * centerPopUp（居中公式的唯一本体）。PopUpLayer 在树上 ⇒ FarmStage.
	 * buildLayers 已跑过 PopUpManager.init（_stage 非空）。走树上识别而
	 * 不是 PopUpManager.items：items 是 {popUp,modal} 动态记录，裸读
	 * 字段要过 Dynamic 门；TitleWindow 类型识别把 ComboBox 下拉这类
	 * 从不居中的浮件天然排除在重跑之外（类头「范围外」）。 */
	private static function recenterPopUps(layer:PopUpLayer):Void {
		var i:Int = 0;
		while (i < layer.numChildren) {
			var child:DisplayObject = layer.getChildAt(i);
			if (Std.isOfType(child, TitleWindow)) {
				PopUpManager.centerPopUp(child);
			}
			i++;
		}
	}
}
