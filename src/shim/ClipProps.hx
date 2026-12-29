package shim;

/**
 * 素材剪辑动态属性的等价物（issue #10 真机排查确立，2026-11-21）。
 *
 * 原版 AS3 在 swf 素材剪辑上随手挂动态属性——ToolBar/NavigationBar/
 * ToolBoxBar 的 `clip.tipText = ...`、FarmLandController 的 `dogTip.effect =
 * Move`——AS3 对象任意加字段。翻译后素材剪辑是编译类实例（swf.exporters.
 * animate.*）：html5/JS 上 Dynamic 裸写还能落自有字段，静态目标（android/
 * cpp）上对不存在的字段写入报 "Invalid field"（真机 logcat 实证：3 次
 * `Invalid field:tipText` 后进程死亡），写入被丢弃后读取拿回 null 再崩。
 *
 * 这里用侧表（对象 → {字段名: 值}）在**所有目标**上给出同一语义：读写都走
 * 这一条通道，html5 冒烟测的就是真机跑的同一条代码路径。键是对象引用
 * （同对象多次挂值、不同对象互不串）。
 *
 * #478 起（2026-12-29，内存泄漏治理配套）：键的引用强度按目标分流——
 * 侧表以显示对象为键，**不阻止回收**的存法才是对的：FriendItemRender
 *（:280 起）和 CardsGameWindow（:519 起）会随列表反复重建瓦片，强引用
 * 表把每个旧瓦片永久钉住（issue #478 同类检查）。
 * - cpp（android 真机目标）：`haxe.ds.WeakMap`——hxcpp 的对象哈希支持弱
 *   键（__object_hash_set 第四参 true，haxe std cpp/_std/haxe/ds/WeakMap
 *   .hx），键被回收后条目随 GC 脱落；
 * - html5/js：`js.lib.WeakMap`——JS 引擎原生弱键表，语义同上；
 * - eval（单测目标）：haxe std 的 WeakMap 在 eval 未实现（haxe/ds/
 *   WeakMap.hx 基体抛 NotImplementedException），**做不到的目标按 issue
 *   #478 裁决保持原样**（Map 强引用）——eval 只在单测进程里跑、测试
 *   进程短命，泄漏无实际影响；读写/覆盖/删除/存在性语义与弱键存法
 *   逐值一致（行为不变量钉在 test/shim/ClipPropsSemanticsTest.hx）。
 * 注意：值（字段表）里若存回键对象本身的引用（clip 的自引用属性），
 * 弱键也救不了——与 Flash 动态属性的回收语义同族，不按泄漏治理。
 */
class ClipProps {
	#if cpp
	static var table:haxe.ds.WeakMap<{}, Map<String, Dynamic>> = new haxe.ds.WeakMap();
	#elseif js
	// haxe 4.3.6 的 js.lib.WeakMap extern 只有值类型一个参数（键恒 {}）
	static var table:js.lib.WeakMap<Map<String, Dynamic>> = new js.lib.WeakMap();
	#else
	// eval：haxe.ds.WeakMap 未实现（见类头），保持 #478 前的 Map 存法
	static var table:Map<{}, Map<String, Dynamic>> = new Map();
	#end

	/** 挂值（同键覆写）。等价 AS3 的 `clip.name = value` 动态属性写。 */
	public static function set(clip:Dynamic, name:String, value:Dynamic):Void {
		var fields:Map<String, Dynamic> = table.get(clip);
		if (fields == null) {
			fields = new Map();
			table.set(clip, fields);
		}
		fields.set(name, value);
	}

	/** 取值；没挂过返回 null（等价 AS3 点取不存在的动态属性）。 */
	public static function get(clip:Dynamic, name:String):Dynamic {
		var fields:Map<String, Dynamic> = table.get(clip);
		return fields == null ? null : fields.get(name);
	}

	/** 挂过且键存在（等价 `clip["name"] != undefined` 的存在性判断）。 */
	public static function has(clip:Dynamic, name:String):Bool {
		var fields:Map<String, Dynamic> = table.get(clip);
		return fields != null && fields.exists(name);
	}

	/** 删键（等价 AS3 的 `delete clip["name"]`；没挂过也是无操作）。
	 *  issue #20 FriendItemRender.updateStatusFlag 起手删 status_mc["s_name"]。 */
	public static function remove(clip:Dynamic, name:String):Void {
		var fields:Map<String, Dynamic> = table.get(clip);
		if (fields != null) {
			fields.remove(name);
		}
	}
}
