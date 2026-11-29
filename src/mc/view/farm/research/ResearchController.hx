package mc.view.farm.research;

import common.INI;
import common.LocalData;
import mc.control.Command;
import mc.fBridge.EventRecorder;
import mc.fBridge.FRequest;
import mc.model.MainData;
import mc.view.main.windowControl.WControl;
import shim.As3;

/**
 * mc.view.farm.Research.ResearchController —— ResearchController.as 逐句
 * 对应（issue #91 implement 充真身）。科研所租用槽位 Q 点支付链 103 loc：
 * verifyQBRequest 的 reclaimType→档位映射（3/1→15、4/2→16、余 0）与
 * payitem 拼装（档*10000+1+"-"+1+"-租用槽位"）、diyBuyVerifyFn 应答整形、
 * returnFn 的 open=="1" 续付（cgi_pasture_shop_pay + inGameBuy 登记）与
 * logic/system 错误 alertWindow。openFirstWindow 首开礼包窗。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/ResearchController.as。
 *
 * PORT-NOTE(命名)：原包 `mc.view.farm.Research` 的 Research 段首字母大写，
 * Haxe 包段必须小写开头，落 `research`（ResearchModel 同款先例）。
 * PORT-NOTE(payitem 拼链，:35/:60)：原文 `_loc3_ * 10000 + 1 + "-" + 1 +
 * "-租用槽位"` 是左结合算术先行——15*10000+1=150001 再字符串拼接
 * "150001" + "-" + "1" + "-租用槽位"；Haxe Int+String 混合加在 "+" 左数
 * 右串时也按字符串拼接（类型单向推导），但两数先加须显式括号保算术序，
 * 落 `(档 * 10000 + 1) + "-" + 1 + "-租用槽位"`——第一加号左 Int 右 String
 * 编译不过（Haxe String concat 要求一侧显式 String），Std.string 显式化
 * 数值段，拼接结果逐字同原文。
 * PORT-NOTE(param1["postValue"]["type"]，:64)：postValue 是 diyBuyVerifyFn
 * 整形时塞进的**控制器自存 _postValue**（:80——只有 payitem 一键），type
 * 键恒缺位 → undefined→null；原文语义照抄（不是应答里的 type 字段，
 * write-tests 注释 :122-124 钉此面）。Reflect.field(null,"type") 在 eval
 * 返 null 不抛——与原文 undefined 读取同结局。
 * PORT-NOTE(E4X verifyRequest，:25)：`INI.getInstance().data.postUrl.
 * @verifyRequest` 手译 iniNormalize/childNamed 取 postUrl 元素属性
 * （ResearchWin/FarmCommand 同款元件，类尾私有助手）；缺失 → 空串
 * （E4X 空 XMLList 串化同值）。
 */
@:keep
class ResearchController {
	// ResearchController.as:14（backing——_postValue 租用支付体）
	private var _postValue:Dynamic;

	// ResearchController.as:16-19（ctor——super() 空体原文照抄）
	public function new() {}

	// ResearchController.as:21-37（verifyQBRequest——url 取
	// INI.data.postUrl.@verifyRequest；reclaimType 3/1 → 档 15、4/2 →
	// 档 16、**0/其他值档位不赋保持 0**（int 默认零值——payitem
	// 0*10000+1=1 边界）；payitem=档*10000+1+"-"+1+"-租用槽位" 存
	// _postValue 发 postRequest2(url,_postValue,diyBuyVerifyFn)。
	// param1 形参 358 原文声明而全文无消费（死形参）照抄）
	public function verifyQBRequest(param1:Int = 358):Void {
		var _loc3_:Int = 0;
		var _loc2_:String = "";
		var postUrl:Xml = childNamed(iniNormalize(INI.getInstance().data), "postUrl");
		_loc2_ = postUrl == null || postUrl.get("verifyRequest") == null ? "" : postUrl.get("verifyRequest");
		if (LocalData.reclaimType == 3 || LocalData.reclaimType == 1) {
			_loc3_ = 15;
		} else if (LocalData.reclaimType == 4 || LocalData.reclaimType == 2) {
			_loc3_ = 16;
		}
		this._postValue = {};
		Reflect.setField(this._postValue, "payitem", Std.string(_loc3_ * 10000 + 1) + "-" + 1 + "-租用槽位");
		FRequest.getInstance().postRequest2(_loc2_, this._postValue, this.diyBuyVerifyFn);
	}

	// ResearchController.as:39-43（openFirstWindow——首开礼包窗经
	// WControl 开门）
	public function openFirstWindow():Void {
		var _loc1_:ResearchFirstOpen = new ResearchFirstOpen();
		WControl.open(_loc1_);
	}

	// ResearchController.as:45-71（returnFn——open=="1" → payitem 同式
	// 重构 + payType:1 发 cgi_pasture_shop_pay（回包
	// mainCommand.onInGamePreCheckSuccess）、inGameBuyType 登记
	// "UpdateHireSlot"、inGameBuyObject.itemType 取 postValue.type
	// （恒 null 见类头 PORT-NOTE）后 return；errorType logic/system →
	// alertWindow("error",direction)；无 open 键静默）
	private function returnFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = null;
		var _loc3_:Int = 0;
		if (As3.eqString(Reflect.field(param1, "open"), "1")) {
			_loc2_ = {};
			if (LocalData.reclaimType == 3 || LocalData.reclaimType == 1) {
				_loc3_ = 15;
			} else if (LocalData.reclaimType == 4 || LocalData.reclaimType == 2) {
				_loc3_ = 16;
			}
			Reflect.setField(_loc2_, "payitem", Std.string(_loc3_ * 10000 + 1) + "-" + 1 + "-租用槽位");
			Reflect.setField(_loc2_, "payType", 1);
			FRequest.getInstance().postRequest2("cgi_pasture_shop_pay", _loc2_, Command.getInstance().mainCommand.onInGamePreCheckSuccess);
			MainData.inGameBuyType = "UpdateHireSlot";
			Reflect.setField(MainData.inGameBuyObject, "itemType", Reflect.field(Reflect.field(param1, "postValue"), "type"));
			return;
		}
		if (As3.eqString(Reflect.field(param1, "errorType"), "logic") || As3.eqString(Reflect.field(param1, "errorType"), "system")) {
			Command.getInstance().mainCommand.alertWindow("error", Reflect.field(param1, "direction"));
		}
	}

	// ResearchController.as:73-94（diyBuyVerifyFn——整形回包：code 键在
	// → recordSueecssEvent("160953") + {code:1,postValue:_postValue}、
	// open 键在且 =="1" 透传 open；errorType 键在 →
	// recordErrorEvent("160953",0,14) + {code:0,errorType,direction:
	// errorContent}；整形后调 returnFn）
	private function diyBuyVerifyFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = {};
		if (As3.hasProp(param1, "code")) {
			EventRecorder.recordSueecssEvent("160953", 0);
			Reflect.setField(_loc2_, "code", 1);
			Reflect.setField(_loc2_, "postValue", this._postValue);
			if (As3.hasProp(param1, "open") && As3.eqString(Reflect.field(param1, "open"), "1")) {
				Reflect.setField(_loc2_, "open", Reflect.field(param1, "open"));
			}
		} else if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160953", 0, 14);
			Reflect.setField(_loc2_, "code", 0);
			Reflect.setField(_loc2_, "errorType", Reflect.field(param1, "errorType"));
			Reflect.setField(_loc2_, "direction", Reflect.field(param1, "errorContent"));
		}
		this.returnFn(_loc2_);
	}

	// ResearchController.as:96-99（shouComplete——直通
	// ResearchModel.gi().shouComplete）
	public function shouComplete(param1:Array<Dynamic>):Void {
		ResearchModel.gi().shouComplete(param1);
	}

	// ----------------------------------------------------------------
	// E4X 手译助手（类内私有——ResearchWin/FarmCommand 同款元件）
	// ----------------------------------------------------------------

	// INI.data 归一：Xml.parse 产物是 Document 节点，firstElement() 才是
	// 配置根；Element 直返
	private static function iniNormalize(x:Dynamic):Xml {
		if (x == null) {
			return null;
		}
		var xml:Xml = cast x;
		if (xml.nodeType == Xml.Document) {
			return xml.firstElement();
		}
		return xml;
	}

	// parent 的第一个名为 name 的元素子件；parent null 或缺位 → null
	private static function childNamed(parent:Xml, name:String):Xml {
		if (parent == null) {
			return null;
		}
		for (e in parent.elementsNamed(name)) {
			return e;
		}
		return null;
	}
}
