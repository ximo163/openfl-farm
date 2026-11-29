package mc.view.farm.research;

import common.INI;
import mc.view.common.BaseWindow;
import mc.view.farm.GetCropID;
import mc.view.main.cursor.Cursor;
import openfl.display.Loader;
import openfl.display.LoaderInfo;
import openfl.display.MovieClip;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.net.URLRequest;
import shim.As3;

/**
 * mc.view.farm.Research.ResearchFirstOpen —— ResearchFirstOpen.as 逐句
 * 对应（issue #91 implement 充真身）。窝棚首开礼包窗 65 loc：外链 swf
 * （updataDen.@firstOpen）Loader 载入、closeBtn/shareBtn 两钮接线、
 * setTimeout(windowIn,500) 延迟亮窗。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/ResearchFirstOpen.as。
 *
 * PORT-NOTE(命名)：原包 `mc.view.farm.Research` 的 Research 段首字母大写，
 * Haxe 包段必须小写开头，落 `research`（ResearchModel 同款先例）。
 * PORT-NOTE(E4X→Xml)：`INI.getInstance().data.updataDen.@firstOpen`（:40）
 * 与 `@shareImg`（:53）是 XML 属性读——手译为 iniUpdataDenAttr 逐层
 * elementsNamed 取首元素再读属性（Hunter.iniHunterFoodText 同款先例）；
 * 属性缺失时 AS3 得空 XMLList→String 化 ""，此处 null→"" 同落。
 * `String(...)` 是 XMLList→String 转换——属性串直通。
 * PORT-NOTE(setTimeout)：`setTimeout(this.windowIn,500)`（:27）无附加
 * 参——As3.setTimeout(f, ms) 直通（无闭包包装需求）。
 * PORT-NOTE(具名子件)：`_theBox.closeBtn`/`shareBtn`（:47-48）是载入
 * swf 的时间轴具名子件——As3.childOf 取出 cast 类型化挂监听
 * （scan_dyn_writes 禁令）。
 */
@:keep
class ResearchFirstOpen extends BaseWindow {
	// ResearchFirstOpen.as:17（backing——_theBox 礼包剪辑私有声明）
	private var _theBox:MovieClip;

	// ResearchFirstOpen.as:19-29（ctor——closeVisible=false 宽高 0 模态
	// 隐 + setTimeout(windowIn,500) + addWindow()）
	public function new() {
		super();
		this.closeVisible = false;
		this.width = 0;
		this.height = 0;
		this.mode = true;
		this.visible = false;
		As3.setTimeout(this.windowIn, 500);
		this.addWindow();
	}

	// ResearchFirstOpen.as:31-34（closeClick——closeHandler 直通）
	private function closeClick(param1:MouseEvent):Void {
		this.closeHandler();
	}

	// ResearchFirstOpen.as:36-41（addWindow——Loader 载
	// addPrefix(updataDen.@firstOpen) COMPLETE 挂 winComplete）
	private function addWindow():Void {
		var _loc1_:Loader = new Loader();
		_loc1_.contentLoaderInfo.addEventListener(Event.COMPLETE, this.winComplete);
		_loc1_.load(new URLRequest(GetCropID.addPrefix(this.iniUpdataDenAttr("firstOpen"))));
	}

	// ResearchFirstOpen.as:43-49（winComplete——content as MovieClip 挂身
	// + closeBtn/shareBtn CLICK 接线（useWeakReference true 五参形照抄））
	private function winComplete(param1:Event):Void {
		var _content:Dynamic = cast(param1.currentTarget, LoaderInfo).content;
		this._theBox = Std.isOfType(_content, MovieClip) ? cast _content : null;
		addChild(this._theBox);
		cast(As3.childOf(this._theBox, "closeBtn"), MovieClip).addEventListener(MouseEvent.CLICK, this.closeClick, false, 0, true);
		cast(As3.childOf(this._theBox, "shareBtn"), MovieClip).addEventListener(MouseEvent.CLICK, this.shareClick, false, 0, true);
	}

	// ResearchFirstOpen.as:51-55（shareClick——shareHandler 五参逐字
	// （文案逐字）+ closeHandler）
	private function shareClick(param1:MouseEvent):Void {
		ResearchModel.gi().shareHandler("", "千呼万唤始出来~QQ牧场窝棚升级啦！还有科研新玩法！可以复活灭绝动物，培育新物种！", "点击进入牧场>>【窝棚升级真开心！】", "窝棚升级真开心", this.iniUpdataDenAttr("shareImg"));
		this.closeHandler();
	}

	// ResearchFirstOpen.as:57-61（windowIn——亮窗 + Cursor.useSystem(true)）
	private function windowIn():Void {
		this.visible = true;
		Cursor.useSystem(true);
	}

	// E4X `INI.data.updataDen.@<attr>` 手译——Document 穿透后
	// elementsNamed("updataDen") 取首元素读属性，缺失落 ""（见类头
	// PORT-NOTE）
	private function iniUpdataDenAttr(attr:String):String {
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
		for (e in root.elementsNamed("updataDen")) {
			var v:String = e.get(attr);
			return v == null ? "" : v;
		}
		return "";
	}
}
