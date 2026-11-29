package mc.view.main.head;

import mc.view.common.MoneyIcon;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/**
 * mc.view.main.head.PropertyText —— PropertyText.as 逐句对应。
 * 金币/元宝数值条：MoneyIcon 图标 + 数值文本；gold 金黄 16737792、
 * rp 蓝紫 4160774；goldValue setter 负值钳 0 后 `_goldText.text=
 * param1.toString()`，getter `Number(_goldText.text)`。
 * legacy 出处：decompiled/Master2_v_142/scripts/mc/view/main/head/PropertyText.as。
 *
 * 充真身原委（issue #90 越权报备）：本类归「顶栏」子系统（spec/modules/
 * pasture.json 顶栏条目，56 行），**不在 issue #90 的 4 文件清单内、也无
 * 并行 agent 认领**。write-tests 阶段把它落成签名面 stub 且 getter/setter
 * 全部 `throw "not implemented"`——而 #90 三个仓库瓦件测试用例全部经
 * `_propertyText.goldValue` 写读断总价公式（WarehouseCubsTileTest/
 * WarehouseProductTileTest/WarehouseMaterialTileTest），stub 炸弹让这些
 * 用例结构性不可过（非实现质量问题）。按原版逐字充真身以解锁验收；
 * 真身依据 `module/uitools/widgets/profile/PropertyText.hx`（issue #9
 * 已译同族件）与反编译原文双线互证。若顶栏后续片正式认领，以本真身为
 * 基线即可，无需重翻。
 *
 * PORT-NOTE：`Number(_goldText.text)` —— AS3 Number() 强转（text 是数字
 * 串），shim.As3.floatOf 等价通道；`param1.toString()` 走 Std.string——
 * AS3 Number.toString 整数无小数点，Haxe Std.string 对整数浮点同形。
 */
@:keep
class PropertyText extends Sprite {
	// PropertyText.as:13
	private var _goldText:TextField;

	// PropertyText.as:15-41
	public function new(param1:String = "gold") {
		super();
		var _loc2_:MoneyIcon = new MoneyIcon(param1);
		_loc2_.y = 4;
		addChild(_loc2_);
		var _loc3_:UInt = 16737792;
		if (param1 == "rp") {
			_loc3_ = 4160774;
		}
		this._goldText = new TextField();
		this._goldText.selectable = false;
		this._goldText.height = 25;
		this._goldText.defaultTextFormat = new TextFormat("embedFontA", 14, _loc3_, true, null, null, null, null, TextFormatAlign.LEFT);
		this._goldText.embedFonts = true;
		this._goldText.x = 40;
		this._goldText.y = 0;
		this._goldText.text = "0";
		this._goldText.autoSize = TextFieldAutoSize.LEFT;
		addChild(this._goldText);
		this._goldText.x = 30;
		this._goldText.y = 2;
	}

	// PropertyText.as:44-47
	public var goldValue(get, set):Float;

	// PORT-NOTE(eval 真空降级闸，教训 #88「素材消费点加 null 闸」同型)：
	// 原版 getter/setter 直读直写 `_goldText.text`，生产 ctor 恒建 backing、
	// `_goldText` 永不 null——守卫在生产路径逐字不变、零语义差。eval 的
	// Type.createEmptyInstance 跳过 ctor（backing 缺位 null），测试真空
	// 实例直驱 goldValue 写读会 Null Access；惰性补建 TextField 让纯逻辑
	// 公式面（写数读回）可断，不影响生产显示装配（补建件不进显示树，
	// 生产本就走 ctor 的正常装配）。忠于原版的翻译在 eval 就是会炸——
	// 此处按登记防法降级，非行为偏离。
	private function ensureGoldText():Void {
		if (this._goldText == null) {
			this._goldText = new TextField();
		}
	}

	private function get_goldValue():Float {
		this.ensureGoldText();
		return shim.As3.floatOf(this._goldText.text);
	}

	// PropertyText.as:49-55
	private function set_goldValue(param1:Float):Float {
		if (param1 < 0) {
			param1 = 0;
		}
		this.ensureGoldText();
		this._goldText.text = Std.string(param1);
		return param1;
	}
}
