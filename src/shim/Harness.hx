package shim;

import common.Session;
import openfl.display.DisplayObject;
import openfl.events.Event;
#if html5
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
#end

/**
 * harness 冒烟约定的注入点（平台差异胶水，非新架构）。
 *
 * window.__openflFarmReady 原是 issue #1 探针页的约定（进第一帧置位）；V2 起
 * 预加载器文档类替换探针页，标记改到「主程序 main3 第一帧出现」置位（issue #3
 * 任务书）：FarmLite.startMain 把 module.Main 实例 addChild 后，其第一个
 * ENTER_FRAME 到来时置位——此刻主程序首帧已进入显示列表。
 *
 * window.__openflFarmDrive：nodeboot --drive（tools/nodeboot/drive-chain9.mjs
 * 等本地交互链驱动）的句柄。构建产物把 Haxe 类全关进 lime 的 IIFE 闭包，node
 * 侧够不到 openfl.events.* 构造器也拿不到 stage；这里在同一个注入点把驱动链
 * 需要的引用挂上 window。CI/浏览器侧无人读它，纯本地证据链胶水。
 *
 * readHostMoney（// issue #230）：host._money 的窄口读取闭包——场景对拍要读
 * host 账户（刷新回填金币检查点），而 Session 是单例非显示对象、显示树沿行
 * 走不到，Haxe 存取器 host 的 js 产物又是 get_host() 方法裸读恒 undefined
 *（#144 acc() 同款坑）；不给整个 Session 类出闭包而给单值读取函数，是
 * 不想让 harness 变成通用后门。host 缺位回落 NaN（读取失败 = 判定材料，
 * 不静默落 0）。
 *
 * 调用点在 module.Main（现为 main3 最小 stub）构造器；main3 正式翻译后该调用
 * 仍是保留的 harness 注入点（stub/正式类头注释都标了）。
 */
class Harness {
	public static function markMainFirstFrame(main:DisplayObject):Void {
		// `once` 先声明再赋值：匿名函数自引用的惯用写法（同 LoadManager 的
		// arguments.callee 注）
		var once:Event->Void = null;
		once = function(param1:Event):Void {
			main.removeEventListener(Event.ENTER_FRAME, once);
			#if html5
			Reflect.setField(js.Browser.window, "__openflFarmReady", true);
			Reflect.setField(js.Browser.window, "__openflFarmDrive", {
				"stage": main.stage,
				"MouseEvent": MouseEvent,
				"KeyboardEvent": KeyboardEvent,
				"readHostMoney": function():Float {
					// issue #230：host._money 窄口读取（类头注）——Session
					// 单例非显示对象走不到，host 是 Haxe 存取器裸读 undefined
					var host = Session.getInstance().host;
					return host == null ? Math.NaN : host._money;
				}
			});
			#end
		};
		main.addEventListener(Event.ENTER_FRAME, once);
	}
}
