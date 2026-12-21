package shim;

/**
 * AS3 → Haxe 直译中反复出现的语义差异助手（语言差异胶水，非新架构）：
 *
 * - truthy/or：AS3 的 Boolean(x) 与 a || b 作用在 Dynamic 上的真值规则
 *   （false/null/undefined/NaN/0/"" 为假；"0"、[]、{} 为真）。
 * - replaceFirst：AS3 的 String.replace(字符串模式, 替换串) 只替换第一处，
 *   Haxe 的 StringTools.replace 是全局替换，不能直用。
 */
class As3 {
	public static function truthy(v:Dynamic):Bool {
		if (v == null) {
			return false;
		}
		if (Std.isOfType(v, Bool)) {
			return v;
		}
		if (Std.isOfType(v, Int)) {
			return v != 0;
		}
		if (Std.isOfType(v, Float)) {
			return v == v && v != 0; // NaN 为假（AS3 Boolean(NaN) == false）
		}
		if (Std.isOfType(v, String)) {
			return v != "";
		}
		return true;
	}

	/** AS3 的 `a || b`（动态真值短路取值）。 */
	public static function or(a:Dynamic, b:Dynamic):Dynamic {
		return truthy(a) ? a : b;
	}

	/**
	 * AS3 密封类实例的 hasOwnProperty（含 trait：方法与 get/set 属性）。
	 * Haxe 的 Reflect.hasField 只看实例自有字段，原型上的方法
	 * （TitleWindow.keyEnter）和存取器属性（UIComponent.toolTip）都查不到，
	 * js/eval 上会漏——Reflect.field 沿原型链可见原型方法（#18 的兜底），
	 * 但 (get,never)/(get,set) 存取器在 js/eval 上没有名为 name 的物理字段，
	 * 原型链上只有 get_<name>/set_<name> 闭包（eval 探针实证：
	 * hasField=false、field=null、field("get_x")=#closure 沿继承链可见），
	 * issue #138 前这条实现漏了存取器半边——WelcomeTaskWindow.disableAnimation
	 * 探测恒 false，弹窗开关恒走错动画分支（关窗闪烁）。四关补齐 trait 语义：
	 * 物理字段判有（值为 null 也真，AS3 hasOwnProperty 不看值）→ 原型链字段
	 * 非 null 判有（方法/动态属性）→ get_/set_ 闭包在原型链上判有（存取器
	 * 的生成器形态）→ `__properties__` 表在册判有（存取器的登记形态，#144
	 * 补：haxe js 生成器把存取器登记进 `__properties__: {get_x:"get_x"}`
	 * 方法名字串表、挂原型上——js std 的 Reflect.getProperty/setProperty 只
	 * 认这张表（裸 o[field] 不认，原型无 JS 存取器），本仓 html5 bundle 实证
	 * 表挂在原型层（hasField 查不到、field 查得到），所以表必须经
	 * Reflect.field 通道取；表项与 get_/set_ 方法在 dce full 下同生死
	 * （#138 lesson），真实类上两形并存判重合，闭包被裁而表在册的形状只有
	 * 表关兜底。表项真值按 getProperty 同款真值判（空串/0/false 的表项
	 * getProperty 不走存取器，与缺位同义）。探测是纯 trait 查询，
	 * **不触发 getter 求值**（AVM2 语义，读值归 propOf）。
	 */
	public static function hasProp(o:Dynamic, name:String):Bool {
		if (o == null) {
			return false;
		}
		if (Reflect.hasField(o, name)) {
			return true;
		}
		if (Reflect.field(o, name) != null) {
			return true;
		}
		if (Reflect.isFunction(Reflect.field(o, "get_" + name))) {
			return true;
		}
		if (Reflect.isFunction(Reflect.field(o, "set_" + name))) {
			return true;
		}
		// 表值非真表（字串/null/缺）时 Reflect.field(它, 键) 恒 null，天然判无
		var props:Dynamic = Reflect.field(o, "__properties__");
		if (props != null) {
			if (truthy(Reflect.field(props, "get_" + name))) {
				return true;
			}
			if (truthy(Reflect.field(props, "set_" + name))) {
				return true;
			}
		}
		return false;
	}

	/**
	 * AS3 的 `obj["name"]` 读值（// issue #138）。为什么存在：Haxe 的
	 * (get,never)/(get,set) 存取器属性在 js/eval 上没有名为 name 的物理
	 * 字段（原型链上只有 get_x），`Reflect.field` 读值恒 null——
	 * PopUpLayer 探测后再读 `param1["disableAnimation"]`
	 * （PopUpLayer.as:63/:111）这类链字面照译后永远取不到存取器真值，
	 * 窗口恒走错动画分支（关窗闪烁回归）。语义与 AS3 方括号读值对齐：
	 * 物理字段直读（自有属性先于原型存取器，AVM2 查找序；@:isVar 两侧
	 * 同值不区分取法）；无物理字段且原型链上有 get_<name> 闭包则调
	 * getter 求值（每次读值都求值，探测不求值的分工见 hasProp）；原型
	 * 方法返函数本体（PopUpLayer.as:127-129 的 `param1["onEffectEnd"]`
	 * 读值链）；缺位/null 对象返 null（AS3 undefined → 本仓 null）。
	 * 矩阵见 test/shim/As3PropTest.hx。
	 */
	public static function propOf(o:Dynamic, name:String):Dynamic {
		if (o == null) {
			return null;
		}
		if (Reflect.hasField(o, name)) {
			return Reflect.field(o, name);
		}
		var getter:Dynamic = Reflect.field(o, "get_" + name);
		if (Reflect.isFunction(getter)) {
			return Reflect.callMethod(o, getter, []);
		}
		return Reflect.field(o, name);
	}


	/**
	 * AS3 的 `x == "字面量"`（String 常量一侧）：另一侧是 Number 时按
	 * Number(字符串) 比较（"1"==1 为真），是 String 时直比。
	 * Haxe 对 Dynamic == String 走严格比较，1 == "1" 为假，不等价。
	 */
	public static function eqString(a:Dynamic, s:String):Bool {
		if (a == null) {
			return false;
		}
		if (Std.isOfType(a, String)) {
			return a == s;
		}
		return floatOf(a) == floatOf(s);
	}

	/**
	 * AS3 的 `x != "字面量"`（eqString 的取反矩阵 + Object 一侧的
	 * toPrimitive 补全，// issue #247）：AS3 松等 Object×String 先把
	 * Object 转原始值——Array 经 Array.toString 即 join(",")（[] → ""、
	 * [1] → "1"、["a","b"] → "a,b"），再按字符串/数字规则比。eqString
	 * 的 floatOf(Array)=NaN 恒不等在这类比较里恰好等于 AS3 的部分形态，
	 * 但空数组对空串是 AS3 里唯一的数组命中形（[] == "" 为真），不能省。
	 * WildAnimal.as:87 `attack != ""` 的服务器数据面就是 null/数组/串三态。
	 */
	public static function neString(a:Dynamic, s:String):Bool {
		if (a == null) {
			return true;
		}
		if (Std.isOfType(a, Array)) {
			var joined:String = cast(a, Array<Dynamic>).join(",");
			return joined != s;
		}
		return !eqString(a, s);
	}

	/** AS3 的 String.replace(搜索串, 替换串)：只替换第一处。 */
	public static function replaceFirst(s:String, search:String, replacement:String):String {
		var i = s.indexOf(search);
		if (i == -1) {
			return s;
		}
		return s.substr(0, i) + replacement + s.substr(i + search.length);
	}

	/**
	 * AS3 的 `mc["子件名"]`：swf 符号类是 dynamic class，属性访问先查真实
	 * 字段/先前动态写入，查不到再落到**时间轴具名子实例**（hasOwnProperty
	 * ("step1") 为真的那种，MovieClip 的显示列表查找）。openfl 动画运行时
	 * 里子实例不是实例字段——Reflect.field 恒 null（#8 Crop 的 step1 先例），
	 * 这里先 Reflect.field 再 DisplayObjectContainer.getChildByName 补全同源
	 * 语义。返回 Dynamic：具名子件多数再被当 MovieClip/TextField 用。
	 */
	public static function childOf(target:Dynamic, name:String):Dynamic {
		var v:Dynamic = Reflect.field(target, name);
		if (v != null) {
			return v;
		}
		if (Std.isOfType(target, openfl.display.DisplayObjectContainer)) {
			return cast(target, openfl.display.DisplayObjectContainer).getChildByName(name);
		}
		return null;
	}

	/**
	 * AS3 数组按字符串键取值 `arr[key]`：键是正则无符号整数字串（无前导
	 * 零、≤ 2^32-2）就按下标访问（越界 undefined→null）；其余字串走动态
	 * 属性——数组上没人挂过这类属性，等价 undefined→null。调用面＝真
	 * 字符串键 / 无类型 receiver 的 `receiver[key]` 取值（changed for #228：
	 * 原动机 TileList.as:134 的「拼接键」读法已证伪——for-in 键在 AVM2 保持
	 * 写入时的 int 形态、`+` 是数值加，TileList.hx:151 已改走 As3.intOf +
	 * As3.arrAt 不经本函数；现行调用点 FarmCommand/ProfileCost/ProfileLog/
	 * ProfileMsg/FriendsModel，出处逐条见 test/shim/As3ArrayIndexTest.hx 类头）。
	 */
	public static function arrayIndex(arr:Array<Dynamic>, key:String):Dynamic {
		if (arr == null) {
			return null;
		}
		var len:Int = key.length;
		if (len == 0 || len > 10) {
			return null;
		}
		for (i in 0...len) {
			var c:Int = StringTools.fastCodeAt(key, i);
			if (c < "0".code || c > "9".code) {
				return null;
			}
		}
		if (len > 1 && StringTools.fastCodeAt(key, 0) == "0".code) {
			return null;
		}
		var value:Float = Std.parseFloat(key);
		if (value > 4294967294.0) {
			return null;
		}
		if (value >= arr.length) {
			return null;
		}
		return arr[Std.int(value)];
	}

	/**
	 * AS3 的数组下标读（越界语义）：越界读得 undefined→null。js 越界读返回
	 * undefined（恰好同 AS3），eval/cpp 行为未定义（cpp 直接崩）——静态目标
	 * 规则要求判下标范围。ShopModel.onGetDecorsInfo 的四元块换位在非 4 倍数
	 * 长度时读 _loc4_+1..+3 越界（原版缺陷照留），依赖此语义。
	 */
	public static function arrAt(arr:Array<Dynamic>, i:Int):Dynamic {
		if (i < 0 || i >= arr.length) {
			return null;
		}
		return arr[i];
	}

	/**
	 * AS3 的数组下标写（越界语义）：写越界把 length 垫到下标+1、中间补
	 * undefined→null 槽。与 arrAt 配对（同上出处）。
	 */
	public static function arrPut(arr:Array<Dynamic>, i:Int, v:Dynamic):Void {
		while (arr.length <= i) {
			arr.push(null);
		}
		arr[i] = v;
	}

	/**
	 * AS3 的 int 减法 `a - b`（a/b 为 int 形参或属性时）：操作数按 Number 参与
	 * 运算——未设值的字段是 undefined，Number 减法得 NaN，赋回 int 得 0。
	 * Haxe 在 eval 目标上对 null 操作数直接抛 "Invalid operation"，js 又把
	 * null 当 0（两边都和 AS3 不同），这里显式复刻 AS3 语义。
	 */
	public static function intSub(a:Dynamic, b:Dynamic):Int {
		var fa:Float = toNumber(a);
		var fb:Float = toNumber(b);
		var r = fa - fb;
		if (Math.isNaN(r)) {
			return 0;
		}
		return Std.int(r);
	}

	/**
	 * AS3 的 int(x) 强制转换：Number 截断、数字字符串解析、undefined/null → 0。
	 * Haxe 的 Std.int 只收 Float（传 String 在 eval 上抛错），Std.parseFloat 对
	 * 非数字返回 null，都不等价。
	 */
	public static function intOf(v:Dynamic):Int {
		var f:Float = toNumber(v);
		if (Math.isNaN(f)) {
			return 0;
		}
		return Std.int(f);
	}

	/**
	 * AS3 把 Number 赋进 int 变量的 ToInt32 强制（ECMA-262：先截断取整、
	 * 再按 2^32 回绕到带符号区间）。Haxe 的 Int 在 js/eval 上是双精度数
	 * **不回绕**（cpp 才隐式截断），裸 `Std.int` 会让两族 compareDate 把
	 * 2^31ms（≈24.9 天）以上的 |Δms| 当正数——原版是回绕后再除，约
	 * 49.7-52.6 天的流水回绕成 0/1/2 天、被错标成今天/昨天/前天（24.9-49.7
	 * 天回绕成负数、仍走真实日期支）。原版 bug，照抄（ProfileLog/
	 * ProfileCost/ProfileSystemMsg 两族共六处 int 形）。
	 */
	public static function int32(v:Float):Int {
		if (Math.isNaN(v) || Math.isFinite(v) == false) {
			return 0;
		}
		// 向零截断（ToInt32 第一步）。不用 Math.floor/ceil：eval 目标的
		// floor/ceil 内部走 Int32 换算，≥2^31 的输入先坏（js/cpp 的 floor
		// 无此问题，但 % 在所有目标都是 fmod 语义）
		var t:Float = v - v % 1.0;
		var m:Float = t % 4294967296.0;
		if (m >= 2147483648.0) {
			m -= 4294967296.0;
		} else if (m < -2147483648.0) {
			m += 4294967296.0;
		}
		return Std.int(m);
	}

	/**
	 * AS3 `obj["k"]` 的取值落进 String 属性（TextField.text 等）时的强制：
	 * 键缺位是 undefined → "undefined"、显式 null → "null"、其余 String(v)。
	 * Haxe 里缺位和 null 都落 null，用 hasField 区分。原始值（""/数字/
	 * 布尔）的包装类上没有自定义键、一律 undefined（AS3 同——HistoryTip.as
	 * :77-83 的 null 数据路径把 "undefined" 印进 TextField 而不是抛错）。
	 */
	public static function stringField(o:Dynamic, name:String):String {
		if (o == null) {
			return "undefined";
		}
		if (Std.isOfType(o, String) || Std.isOfType(o, Int) || Std.isOfType(o, Float) || Std.isOfType(o, Bool)) {
			return "undefined";
		}
		if (Reflect.hasField(o, name)) {
			var v:Dynamic = Reflect.field(o, name);
			return v == null ? "null" : Std.string(v);
		}
		return "undefined";
	}

	/**
	 * AS3 的 parseFloat(x)（参数先隐式转 String 再解析前缀）。
	 */
	public static function floatOf(v:Dynamic):Float {
		return toNumber(v);
	}

	/**
	 * AS3 的 parseInt(x)（参数先隐式转 String 再解析前缀整数段，无数字得
	 * NaN，"0x" 前缀按 16 进制）。与 floatOf 的差别在截断：parseFloat("0.5")
	 * =0.5、parseInt("0.5")=0（NPCModel.as:46 的 hours 判饿靠它）。
	 */
	public static function parseInt(v:Dynamic):Float {
		var s:String = Std.string(v);
		var i:Int = 0;
		while (i < s.length) {
			var c:Int = StringTools.fastCodeAt(s, i);
			if (c == " ".code || c == "\t".code || c == "\n".code || c == "\r".code || c == "\x0C".code) {
				i++;
			} else {
				break;
			}
		}
		var sign:Float = 1;
		if (i < s.length && (StringTools.fastCodeAt(s, i) == "+".code || StringTools.fastCodeAt(s, i) == "-".code)) {
			if (StringTools.fastCodeAt(s, i) == "-".code) {
				sign = -1;
			}
			i++;
		}
		var radix:Int = 10;
		if (i + 1 < s.length && StringTools.fastCodeAt(s, i) == "0".code
			&& (StringTools.fastCodeAt(s, i + 1) == "x".code || StringTools.fastCodeAt(s, i + 1) == "X".code)) {
			radix = 16;
			i += 2;
		}
		var value:Float = 0;
		var digits:Int = 0;
		while (i < s.length) {
			var d:Int = digitValue(StringTools.fastCodeAt(s, i), radix);
			if (d < 0) {
				break;
			}
			value = value * radix + d;
			digits++;
			i++;
		}
		if (digits == 0) {
			return Math.NaN;
		}
		return sign * value;
	}

	// parseInt 的单数位（10/16 进制共用；非数位或 ≥radix 得 -1）
	private static function digitValue(c:Int, radix:Int):Int {
		var d:Int = -1;
		if (c >= "0".code && c <= "9".code) {
			d = c - "0".code;
		} else if (c >= "a".code && c <= "f".code) {
			d = c - "a".code + 10;
		} else if (c >= "A".code && c <= "F".code) {
			d = c - "A".code + 10;
		}
		return d < radix ? d : -1;
	}

	/**
	 * AS3 的 Array.sortOn(字段, Array.DESCENDING)（MessageModel.as:123、
	 * mc ProfileCost.as:188）。AVM2 不带 Array.NUMERIC 选项时按字段值的
	 * **字符串序**比较，DESCENDING 反转比较器；原地排序。真实数据源的 time
	 * 是等宽 10 位时间戳（cgi_farm_exchange.php:26,28），字符串序与数值序一致。
	 */
	public static function sortOnDesc(arr:Array<Dynamic>, field:String):Void {
		arr.sort(function(a:Dynamic, b:Dynamic):Int {
			var va:String = Std.string(Reflect.field(a, field));
			var vb:String = Std.string(Reflect.field(b, field));
			if (va < vb) {
				return 1;
			}
			if (va > vb) {
				return -1;
			}
			return 0;
		});
	}

	/**
	 * AS3 的 Array.sortOn(字段, Array.NUMERIC | Array.DESCENDING)（MyBagModel
	 * .as:143 种子桶 _cId 降序）。NUMERIC 按字段值的数值序比较（与 sortOnDesc
	 * 的字符串序区分：9 与 10 数值序 10 大，字符串序 "9" 大），DESCENDING 反转
	 * 比较器；原地排序。
	 */
	public static function sortOnNumericDesc(arr:Array<Dynamic>, field:String):Void {
		arr.sort(function(a:Dynamic, b:Dynamic):Int {
			var va:Float = floatOf(Reflect.field(a, field));
			var vb:Float = floatOf(Reflect.field(b, field));
			if (va > vb) {
				return -1;
			}
			if (va < vb) {
				return 1;
			}
			return 0;
		});
	}

	/**
	 * AS3 全局 unescape（ProfileMsg.as genMsg 的留言正文解转义）：逐个解
	 * %XX 与 %uXXXX，非法/截断的 % 序列原样保留。与 Haxe
	 * StringTools.urlDecode 的差别在后者把 "+" 换成空格（AS3 不换，
	 * `urlDecode("a+b")=="a b"` 而 `unescape("a+b")=="a+b"`，已 eval 实测）。
	 */
	public static function unescape(s:String):String {
		if (s == null) {
			return "null";
		}
		var buf:StringBuf = new StringBuf();
		var i:Int = 0;
		var len:Int = s.length;
		while (i < len) {
			var c:Int = StringTools.fastCodeAt(s, i);
			if (c != "%".code) {
				buf.addChar(c);
				i++;
				continue;
			}
			// %uXXXX
			if (i + 6 <= len && StringTools.fastCodeAt(s, i + 1) == "u".code) {
				var u:Int = hex4(s, i + 2);
				if (u >= 0) {
					buf.addChar(u);
					i += 6;
					continue;
				}
			}
			// %XX
			if (i + 3 <= len) {
				var h:Int = hexVal(StringTools.fastCodeAt(s, i + 1));
				var l:Int = hexVal(StringTools.fastCodeAt(s, i + 2));
				if (h >= 0 && l >= 0) {
					buf.addChar(h * 16 + l);
					i += 3;
					continue;
				}
			}
			buf.addChar(c);
			i++;
		}
		return buf.toString();
	}

	private static function hexVal(c:Int):Int {
		if (c >= "0".code && c <= "9".code) {
			return c - "0".code;
		}
		if (c >= "a".code && c <= "f".code) {
			return c - "a".code + 10;
		}
		if (c >= "A".code && c <= "F".code) {
			return c - "A".code + 10;
		}
		return -1;
	}

	private static function hex4(s:String, at:Int):Int {
		var v:Int = 0;
		for (j in 0...4) {
			var d:Int = hexVal(StringTools.fastCodeAt(s, at + j));
			if (d < 0) {
				return -1;
			}
			v = v * 16 + d;
		}
		return v;
	}

	/**
	 * flash.utils.setTimeout/clearTimeout（Haxe 没有返回可清除句柄的内建物，
	 * 用 Map<UInt, Timer> 复刻 uint 句柄语义）。
	 */
	private static var timeoutTimers:Map<UInt, haxe.Timer> = new Map();
	private static var timeoutNextId:UInt = 1;

	public static function setTimeout(f:Void->Void, ms:Int):UInt {
		var id:UInt = timeoutNextId++;
		var timer:haxe.Timer = new haxe.Timer(ms);
		timer.run = function():Void {
			timer.stop();
			timeoutTimers.remove(id);
			// PORT-NOTE: 诊断打点，不改行为（// issue #275）——haxe.Timer 派发链
			// 无 catch、不经 LoaderInfo 钩子（#184 起记录的遗留盲区）：经
			// guardNative 落 CAT_CRASH 后原样重抛，崩溃语义不变
			DiagLog.guardNative(f);
		};
		timeoutTimers.set(id, timer);
		return id;
	}

	public static function clearTimeout(id:UInt):Void {
		var timer:haxe.Timer = timeoutTimers.get(id);
		if (timer != null) {
			timer.stop();
			timeoutTimers.remove(id);
		}
	}

	/**
	 * flash.utils.getTimer：播放器启动以来的毫秒数（恒非负）。
	 * openfl.Lib.getTimer 在 eval 目标上是纪元毫秒溢出 Int32 的负值，AS3 里
	 * set 用 int(x/1000)、get 用 Math.floor(x/1000)（CommonData.serverTime
	 * 漂移公式），负数让两者分歧 1 秒——flash 播放器上 getTimer 恒非负、两者
	 * 恒一致。以首次调用为基线复刻「自启动毫秒」；js 上 Timer.stamp 与
	 * openfl 的 performance.now 同基，数值不变。
	 */
	private static var timerBase:Float = Math.NaN;

	public static function getTimer():Int {
		if (Math.isNaN(timerBase)) {
			timerBase = haxe.Timer.stamp();
		}
		return Std.int((haxe.Timer.stamp() - timerBase) * 1000);
	}

	/**
	 * 挂样式表通道（issue #240）：绕 openfl 9.5.2 的 TextField.set_styleSheet
	 * 「先重解析后赋值」缺陷——haxelib openfl/text/TextField.hx:3092-3114 在
	 * __isHTML 时先调 set_htmlText(__htmlText) 重解析、后
	 * `return __styleSheet = value` 赋值，重解析消费的还是旧样式表（首挂时为
	 * null），挂表前已写入的 htmlText 里的 a:link 永不生效；Flash 挂上样式表
	 * 后立即对现有 htmlText 重新应用（商店窗「交流论坛」PC 红色）。契约：先赋值
	 * tf.styleSheet = sheet，再在 tf 已是 HTML 文本时回写一次
	 * tf.htmlText = tf.htmlText（让解析用上新表）。调用点是先文字后挂表的两
	 * 处（module/shop/ShopView.hx:399、common/view/window/RedUpWindow.hx:589）；
	 * 先挂表后写文字的四处（SimpleConsoleWindow/ShopTinWindow/ShopToolWindow/
	 * ProfileCost）不经本通道。断言矩阵见 test/shim/As3SetStyleSheetTest.hx。
	 */
	public static function setStyleSheet(tf:openfl.text.TextField, sheet:openfl.text.StyleSheet):Void {
		tf.styleSheet = sheet;
		// 只在已是 HTML 文本时回写：纯 text 字段经 htmlText 通道回写会被
		// set_htmlText 拉成 HTML（置 __isHTML 再解析），Flash 挂表不动纯文本
		// 的形态就漂了。__isHTML 是本仓锁定 openfl 9.5.2 的私有物理字段，
		// @:privateAccess 类型化直读走 DeviceFonts/SymbolClass 的 shim 先例
		// （不走 Reflect.field：不引反射面，hxcpp 上物理字段读虽不属
		// #178 存取器陷阱族，能类型化就不动态化）。
		if (@:privateAccess tf.__isHTML) {
			tf.htmlText = tf.htmlText;
		}
	}

	/**
	 * AS3 `new Date(字符串)` 的日期串解析。Haxe Date.fromString 只认 ISO
	 * "Y-M-D H:M:S"，而原版配置里走这一支的是美式串（xml/mod/nc_addon.php:113
	 * `<jinPaiLand>7/10/2012-11/12/2012 23:59:59</jinPaiLand>`，FarmLand.as:233
	 * `new Date(_loc3_[0])`），先复刻配置用到的 m/d/Y[ H:M[:S]] 形态；AS3 的
	 * Date(字符串) 同时吃 ISO 连字串 Y-M-D（ModuleManager.checkSubModule 的
	 * submodule @start/@end 走这支，mc_main.php:114 同族 magicalBaby
	 * "7/2/2012 00:00:00" 证实两种形态都在配置面里——斜杠失败再试连字），
	 * 解析失败返回 null：原版是 time=NaN 的 Invalid Date，getTime 比较恒 false，
	 * 等价于跳过窗口判断——但调用点必须先判 null 再比较
	 * （FarmLand.get__goldLand、NPCView 构造器两处都是如此），裸读
	 * null.getTime() 会抛。
	 */
	public static function dateOf(s:String):Date {
		if (s == null) {
			return null;
		}
		var dateParts:Array<String> = s.split(" ");
		var d:Array<String> = dateParts[0].split("/");
		var year:Int = 0;
		var month:Int = 0;
		var day:Int = 0;
		if (d.length >= 3) {
			month = As3.intOf(d[0]);
			day = As3.intOf(d[1]);
			year = As3.intOf(d[2]);
		} else {
			d = dateParts[0].split("-");
			if (d.length < 3) {
				return null;
			}
			// ISO Y-M-D（m/d/Y 反序——两侧分隔符即形态判据）
			year = As3.intOf(d[0]);
			month = As3.intOf(d[1]);
			day = As3.intOf(d[2]);
		}
		var h:Int = 0;
		var m:Int = 0;
		var sec:Int = 0;
		if (dateParts.length > 1) {
			var t:Array<String> = dateParts[1].split(":");
			h = As3.intOf(t[0]);
			if (t.length > 1) {
				m = As3.intOf(t[1]);
			}
			if (t.length > 2) {
				sec = As3.intOf(t[2]);
			}
		}
		if (year <= 0 || month <= 0 || day <= 0) {
			return null;
		}
		return new Date(year, month - 1, day, h, m, sec);
	}

	/**
	 * AS3 全局 `isNaN(x)`：先把 x 按 Number() 规则转换再判 NaN——数字串转
	 * 数值（isNaN("30")==false）、**空串转 0**（isNaN("")==false，Number("")
	 * ==0）、非数字串/undefined 为 true（Number(undefined)==NaN；
	 * Number(null)==0 为 false，但 AS3 里 null 与 undefined 在 `*` 形参上
	 * 同源，本仓 Dynamic 落 null 统一按 undefined 语义——与 intOf 的
	 * undefined/null → 0 判法不同：那是 int() 强转，这是 isNaN 判）。
	 * Haxe 的 Math.isNaN 不做转换（eval 实测 Math.isNaN("")==true、
	 * "" < 1 为 false——与 AS3 两个分支都错位）。
	 */
	/**
	 * AS3 Number.toFixed(digits)：四舍五入到 digits 位小数的**字符串**（返回
	 * 串非数值）。ShopTinWindow.as:734 getCftPrice 靠 `toFixed(3)` 后再截末位
	 * 实现「先四舍五入到毫位再地板到分位」的财付通折价。half-up 舍入（AS3
	 * 文档行为；浮点边界如 2.675 在 IEEE754 下是 2.67499… 得 "2.67"，
	 * 与 Flash 一致——两者都跑同一二进制浮点）。
	 */
	public static function toFixed(v:Float, digits:Int):String {
		if (Math.isNaN(v)) {
			return "NaN";
		}
		var scale:Float = Math.pow(10, digits);
		var rounded:Float = Math.round(v * scale) / scale;
		var negative:Bool = rounded < 0;
		var abs:Float = Math.abs(rounded);
		var intPart:Float = Math.floor(abs);
		// digits==0 无小数段——整数即 rounded 本体，先走专用通道（issue
		// #91 修复：旧实现小数分支的进位判 `fracStr.length > 0` 恒真，
		// 任何 digits==0 调用多 +1——AnimalManager.getTime "1分钟"→"2分钟"
		// 曾在此跑偏）。
		if (digits == 0) {
			return (negative ? "-" : "") + Std.string(intPart);
		}
		var fracStr:String = Std.string(Math.round((abs - intPart) * scale));
		while (fracStr.length < digits) {
			fracStr = "0" + fracStr;
		}
		if (fracStr.length > digits) {
			// Math.round((abs-intPart)*scale) 进位（如 .9995→1）——并入整数段
			intPart += 1;
			fracStr = StringTools.rpad("", "0", digits);
		}
		var base:String = Std.string(intPart);
		if (base.indexOf(".") >= 0) {
			base = base.substr(0, base.indexOf("."));
		}
		return (negative ? "-" : "") + base + "." + fracStr;
	}

	public static function isNaN(v:Dynamic):Bool {
		if (v == null) {
			return true;
		}
		if (Std.isOfType(v, Bool)) {
			return false;
		}
		if (Std.isOfType(v, Int) || Std.isOfType(v, Float)) {
			return Math.isNaN(v);
		}
		if (Std.isOfType(v, String)) {
			var s:String = v;
			if (s == "") {
				return false; // Number("") == 0
			}
			var f:Null<Float> = Std.parseFloat(s);
			// parseFloat 是前缀解析（"5abc"→5），Number() 是整串严格转换
			// ——整串须是合法数字（可带首尾空白），否则 NaN
			if (f == null || Math.isNaN(f)) {
				return true;
			}
			var trimmed = StringTools.trim(s);
			var back = Std.string(f);
			// "5"→"5"、"3.7"→"3.7"、"5 "→trim 后 "5"；SciNote/前导零等形态
			// AS3 也接受（Number("05")==5、Number("5e2")==500）——宽松判：
			// parseFloat 解析出的数值重新转串后与 trim 同或 trim 本身就是合法
			// 数字字面量（全串数字字符+至多一个小数点+可选前导符号/指数段）
			if (back == trimmed) {
				return false;
			}
			return ~/^[-+]?(\d+\.?\d*|\.\d+)([eE][-+]?\d+)?$/.match(trimmed) == false;
		}
		return true;
	}

	static function toNumber(v:Dynamic):Float {
		if (v == null) {
			return Math.NaN;
		}
		if (Std.isOfType(v, Bool)) {
			return v ? 1 : 0;
		}
		if (Std.isOfType(v, Int) || Std.isOfType(v, Float)) {
			return v;
		}
		var f:Null<Float> = Std.parseFloat(Std.string(v));
		return f == null || Math.isNaN(f) ? Math.NaN : f;
	}

	/**
	 * AS3 全局函数 encodeURIComponent(s)：保留字符集 A-Za-z0-9 与
	 * `-_.!~*'()`（含 !~*'() 原样——StringTools.urlEncode 额外转义 ~!*'()
	 * 且空格出 + 形态，不是等价物），其余按 UTF-8 字节百分号三联大写，
	 * 空格是 %20。issue #246 QuickShootController.postScreen 的 picname/
	 * desc 参数编码（QuickShootController.as:218-219）。
	 */
	public static function encodeURIComponent(s:String):String {
		if (s == null) {
			return "null";
		}
		var bytes = haxe.io.Bytes.ofString(s, haxe.io.Encoding.UTF8);
		var buf = new StringBuf();
		for (i in 0...bytes.length) {
			var b:Int = bytes.get(i);
			if ((b >= 0x41 && b <= 0x5A) || (b >= 0x61 && b <= 0x7A) || (b >= 0x30 && b <= 0x39) || b == 0x2D // -
				|| b == 0x5F // _
				|| b == 0x2E // .
				|| b == 0x21 // !
				|| b == 0x7E // ~
				|| b == 0x2A // *
				|| b == 0x27 // '
				|| b == 0x28 // (
				|| b == 0x29 // )
			) {
				buf.addChar(b);
			} else {
				buf.addChar("%".code);
				buf.add(StringTools.hex(b, 2));
			}
		}
		return buf.toString();
	}

	/**
	 * AS3 Date.toDateString()：`"Wed Jun 15 2012"` 形态——英文星期/月缩写 +
	 * 不补零的日 + 四位的年（空格分隔）。Haxe Date 无对应物；CameraShoot
	 * cookie 的日期戳（QuickShootController.as:179/:269）写读两端同走本
	 * 函数，格式内部的填充差异不出 cookie 串。不读真实时区换算——Date
	 * 分量直接取。
	 */
	public static function dateToDateString(d:Date):String {
		var days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
		var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
		return days[d.getDay()] + " " + months[d.getMonth()] + " " + d.getDate() + " " + d.getFullYear();
	}
}
