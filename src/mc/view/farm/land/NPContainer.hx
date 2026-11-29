package mc.view.farm.land;

import com.qzone.allianceActivity.framewrok.manager.ClickReportManager;
import com.qzone.corelib.js.JSProxy;
import common.CommonData;
import common.INI;
import common.LocalData;
import mc.model.MData;
import mc.view.farm.GetCropID;
import mc.view.main.cursor.Cursor;
import mc.view.proxy.GameProxy;
import openfl.display.DisplayObject;
import openfl.display.Loader;
import openfl.display.LoaderInfo;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.MouseEvent;
import openfl.net.URLRequest;
import openfl.system.ApplicationDomain;
import openfl.system.LoaderContext;
import openfl.system.SecurityDomain;
import shim.As3;

/**
 * mc.view.farm.land.NPContainer —— NPContainer.as 逐句对应（issue #91
 * implement 充真身）。NPC/广告容器 152 loc：INI.data.a361 活动窗期闸
 * （serverTime*1000 夹两 Date().time）+ addNPC 单 holder 叠加 + 361
 * 广告 swf 装载（点击弹 QZFL 对话 iframe）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/NPContainer.as。
 *
 * PORT-NOTE(Date 字符串解析，:44-45)：`new Date(_loc2_[0])` 是 AS3 的
 * 日期串构造——As3.dateOf 复刻（As3.hx:465）；解析失败回 null（原版
 * Invalid Date 的 time=NaN 比较恒 false、等价跳过窗口），两侧判 null
 * 后跳过加载与原行为一致（lessons #8「dateOf 调用点必须先判 null」）。
 * PORT-NOTE(E4X→Xml，:39)：`String(INI.getInstance().data.a361)` 原文是
 * XML 元素直下——手译为 iniA361Text 链取 a361 元素文本（Hunter
 * iniHunterFoodText 同款）。
 * PORT-NOTE(qq-outlet，:102-103)：JSProxy.addCallBackProxy 原版是宿主
 * 注入的绑定通道**函数字段**——独立部署无注入（null），注册支按 null
 * 判断跳过（MainCommand.shareWithCallBack 同款先例，宿主回调通道本就
 * 不存在）；ExternalInterface.call 的 QZFL 对话弹窗出口按统一决策落
 * shim.QQOutlets.call——独立部署无宿主不发送，与原版在非 QZone 页面
 * 的兜底一致。
 * PORT-NOTE(loaderInfo 闸，:123)：openfl Loader.load 首行读
 * `Lib.current.loaderInfo.url`——eval 下 Lib.current 是裸 MovieClip、
 * loaderInfo 为 null 会空引用崩（HunterInfo.hx:118 同款先例）。原版
 * Flash 恒有 loaderInfo，非空即原行为直通；空环境跳过实际网络装载。
 * PORT-NOTE(new Function 闭包，:68-113)：原文 loadComplete/errorHandler/
 * on361/on361Over/on361Out 是函数体内局部 Function 值（AS3 无闭包捕获
 * 语法差异），Haxe 落同形局部函数值。
 * PORT-NOTE(Boolean 松等，:128)：`param1 as Boolean == true` 是 AS3 的
 * as 转布尔后恒真比较——as 对非 Boolean 返 null、null == true 为 false；
 * 落 Std.isOfType 门 + 值比较等价（eval 裸 cast 不做检查时——lessons
 * #7「eval 裸 cast ≠ AS3 as」）。
 */
@:keep
class NPContainer extends Sprite {
	// NPContainer.as:28（backing——_holder 私有字段）
	private var _holder:Sprite;

	// NPContainer.as:30-51（ctor——npcLand 静态位写入 + CURRENT_USER_CHANGE
	// 监听 + a361 期闸分流加载）
	public function new() {
		var _loc2_:Array<Dynamic> = null;
		var _loc3_:Float = Math.NaN;
		var _loc4_:Date = null;
		var _loc5_:Date = null;
		super();
		GameProxy.npcLand = this;
		GameProxy.getInstance().addEventListener(GameProxy.CURRENT_USER_CHANGE, this.onUserChanged);
		var _loc1_:String = this.iniA361Text();
		if (_loc1_ != null && _loc1_ != "") {
			_loc2_ = _loc1_.split("-");
			_loc3_ = CommonData.serverTime * 1000;
			_loc4_ = As3.dateOf(_loc2_[0]);
			_loc5_ = As3.dateOf(As3.arrAt(_loc2_, 1));
			if (_loc4_ != null && _loc5_ != null && _loc3_ >= _loc4_.getTime() && _loc3_ <= _loc5_.getTime()) {
				this.loadAdvertiseIcon("module/ui/361.swf");
			}
		}
	}

	// NPContainer.as:53-63（addNPC——holder 单例叠加挂位偏移；二次调用
	// 不叠加（if 只闸首建），原文行为照抄）
	public function addNPC(param1:DisplayObject, param2:Float = 0, param3:Float = 0):Void {
		if (this._holder == null) {
			this._holder = new Sprite();
			this._holder.x = param2;
			this._holder.y = param3;
			addChild(this._holder);
			this._holder.addChild(param1);
		}
	}

	// NPContainer.as:65-124（loadAdvertiseIcon——361 广告 swf 装载：
	// COMPLETE 落 x100 y580 挂 CLICK/OVER/OUT 三弱监听；点击经
	// ExternalInterface 弹 QZFL iframe 对话 + ClickReport 打点）
	private function loadAdvertiseIcon(param1:String):Void {
		var loader:Loader = null;
		var loadComplete:Dynamic = null;
		var errorHandler:Dynamic = null;
		var on361:Dynamic = null;
		var on361Over:Dynamic = null;
		var on361Out:Dynamic = null;
		var url:String = param1;
		loadComplete = function(param1:Event):Void {
			var _loc2_:DisplayObject = null;
			if (Std.isOfType(param1.target, LoaderInfo)) {
				_loc2_ = cast(param1.target, LoaderInfo).content;
			}
			if (_loc2_ == null) {
				return;
			}
			_loc2_.x = 100;
			_loc2_.y = 580;
			addChild(_loc2_);
			_loc2_.addEventListener(MouseEvent.CLICK, on361, false, 0, true);
			_loc2_.addEventListener(MouseEvent.MOUSE_OVER, on361Over, false, 0, true);
			_loc2_.addEventListener(MouseEvent.MOUSE_OUT, on361Out, false, 0, true);
		};
		errorHandler = function(param1:IOErrorEvent):Void {};
		on361 = function(param1:MouseEvent):Void {
			var _loc2_:String = "";
			if (LocalData.mode == "qzone" || LocalData.xymode == "qq.com") {
				_loc2_ = "";
			}
			if (JSProxy.addCallBackProxy != null) {
				var cb:Dynamic = JSProxy.addCallBackProxy;
				Reflect.callMethod(null, cb, ["getGiftBack", this.on361Callback]);
			}
			shim.QQOutlets.call("QZFL.dialog.create(''," + "'<iframe src=" + _loc2_ + "&id=1"
				+ " style=\"width:570px; height:460px; border:0px\" scrolling=no border=0 frameBorder=no allowTransparency=true></iframe>', {width:570,height:460,noBorder:true})");
			ClickReportManager.reportClick("361_Click_Icon_MC");
		};
		on361Over = function(param1:MouseEvent):Void {
			Cursor.useSystem(true);
		};
		on361Out = function(param1:MouseEvent):Void {
			Cursor.useSystem(false);
		};
		if (url == "" || url == null) {
			return;
		}
		url = GetCropID.addPrefix(url);
		loader = new Loader();
		loader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, errorHandler);
		// PORT-NOTE: IOErrorEvent.NETWORK_ERROR 在 openfl 被裁（AIR 专有，
		// 值 "networkError" 恒定——NPCView.hx:243 同注）——按 AS3 常量值
		// 照挂；openfl 网络错误统一走 ioError，此串不会触发
		loader.contentLoaderInfo.addEventListener("networkError", errorHandler);
		loader.contentLoaderInfo.addEventListener(Event.COMPLETE, loadComplete);
		if (openfl.Lib.current != null && openfl.Lib.current.loaderInfo != null) {
			loader.load(new URLRequest(url), new LoaderContext(true, ApplicationDomain.currentDomain, SecurityDomain.currentDomain));
		}
	}

	// NPContainer.as:126-132（on361Callback——回传真值 → reloadUserSeed
	// 置 true）
	private function on361Callback(param1:Dynamic):Void {
		if (Std.isOfType(param1, Bool) && param1 == true) {
			MData.getInstance().farmData.reloadUserSeed = true;
		}
	}

	// NPContainer.as:134-148（onUserChanged——me 切主 holder 显隐）
	private function onUserChanged(param1:Event):Void {
		var _loc2_:GameProxy = GameProxy.getInstance();
		if (this._holder != null) {
			if (_loc2_.me == true) {
				this._holder.visible = true;
			} else {
				this._holder.visible = false;
			}
		}
	}

	// iniA361Text——`String(INI.getInstance().data.a361)` 的 E4X 手译
	// （NPContainer.as:39）：元素缺失/文本缺失回 ""（E4X 空 XMLList 的
	// String 化）。Hunter.iniHunterFoodText 同族。
	private function iniA361Text():String {
		if (INI.getInstance().data == null) {
			return "";
		}
		var root:Xml = cast INI.getInstance().data;
		if (root.nodeType == Xml.Document) {
			root = root.firstElement();
		}
		if (root == null) {
			return "";
		}
		for (a in root.elementsNamed("a361")) {
			return a.firstChild() == null ? "" : a.firstChild().nodeValue;
		}
		return "";
	}
}
