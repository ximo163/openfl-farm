package wild.com.shell.command;

import openfl.display.Sprite;
import openfl.events.EventDispatcher;
import shim.As3;
import wild.com.shell.DataShell;
import wild.com.shell.business.analyzer.setup.ParserBeast;
import wild.com.shell.model.beast.BeastBase;
import wild.com.shell.model.beast.BeastInfo;
import wild.com.shell.stage.FarmStage;
import wild.com.tools.DataTools;

/**
 * wild.com.Shell.command.CmdSetup —— 1:1 翻译（issue #247）。
 * 出自 legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Shell/
 * command/CmdSetup.as（213 行），规格 spec/modules/wild-shell-ui.json
 * 「壳命令：setup/render/时间到点回发/昵称拉取」。
 *
 * PORT-NOTE(E4X)：getWildIcon/getWildAnimalIcon 的 `_API.iniData.folder.@url`
 * 是 E4X 属性轴——手译为「根元素首个 folder 子元素的 url 属性」（McAPI
 * 先例，缺失落空串）。
 * PORT-NOTE(键读)：`x["returntime"]` 式 Dynamic 字符串键下标一律走
 * Reflect.field（cpp 险点分流，CLAUDE.md）；`<=`/`==` 跨类型比较走
 * As3.floatOf 两侧数值化（AS3 比较运算符数值化语义，WildCommand 先例）。
 * for-in 数组循环原文迭代下标键（:194/:202），密排数组语义即 0..length-1
 * 序号循环。
 */
@:native("wild.com.Shell.command.CmdSetup")
@:keep
class CmdSetup extends EventDispatcher {
	// CmdSetup.as:15
	private static var _API:IBeastAPI;

	// CmdSetup.as:17
	private static var instance:CmdSetup;

	// CmdSetup.as:19
	private var _isHappyAnimals:Bool = false;

	// CmdSetup.as:21
	private var _dataShell:DataShell;

	// CmdSetup.as:23
	private var _farmStage:FarmStage;

	// CmdSetup.as:25
	private var _parser:ParserBeast;

	// CmdSetup.as:27-33（ctor 原文全文——CmdAPI 闭包桥装配，无网络无显示）
	public function new() {
		super();
		_API = CmdAPI.getInstance().api;
		CmdAPI.getInstance().addEventListener("ShowText", this.setShowText);
		CmdAPI.getInstance().addEventListener("RemoveText", this.setRemoveText);
	}

	// `_API.iniData.folder.@url` 手译（E4X 属性轴，McAPI xmlNormalize 同款
	// Document 穿透；缺失链落空串——E4X 空 XMLList String 化 ""）
	private static function folderAttrUrl():String {
		var ini:Xml = _API.iniData;
		if (ini == null) {
			return "";
		}
		if (ini.nodeType == Xml.Document) {
			ini = ini.firstElement();
		}
		if (ini == null) {
			return "";
		}
		for (e in ini.elementsNamed("folder")) {
			var url:String = e.get("url");
			return url == null ? "" : url;
		}
		return "";
	}

	// CmdSetup.as:35-41
	public static function getWildIcon(param1:String, param2:Int, param3:String):String {
		var _loc4_:String = "";
		_loc4_ = folderAttrUrl();
		_loc4_ = _API.addPrefix(_loc4_);
		return _loc4_ + ("farm/wild/pic/" + param1 + "_" + param3 + "_" + param2 + ".jpg");
	}

	// CmdSetup.as:43-50
	public static function getInstance():CmdSetup {
		if (instance == null) {
			instance = new CmdSetup();
		}
		return instance;
	}

	// CmdSetup.as:52-58
	public static function getWildAnimalIcon(param1:String, param2:Int):String {
		var _loc3_:String = "";
		_loc3_ = folderAttrUrl();
		_loc3_ = _API.addPrefix(_loc3_);
		return _loc3_ + ("farm/wild/pic/" + param1 + "_" + param2 + ".jpg");
	}

	// CmdSetup.as:60-62（原文空体照录——回发应答无处理）
	private function upFn(param1:Dynamic):Void {}

	// CmdSetup.as:64-75（`Boolean(_loc1_)` 数组真值即非 null——空数组也
	// truthy，但 length>0 合取后真值等价于「非空」）
	public function setWildAnimal():Void {
		var _loc1_:BeastInfo = this._dataShell.data.info;
		if (_loc1_ != null && _loc1_.length > 0) {
			this._dataShell.animals = _loc1_;
		} else {
			this._dataShell.animals = new BeastInfo();
		}
	}

	// CmdSetup.as:77-80
	public function showText(param1:Sprite, param2:String, param3:Int = 0):Void {
		this._farmStage.showText(param1, param2, param3);
	}

	// CmdSetup.as:82-88（common="mc" 语义标记原样，spec note 3）
	public function updateServer():Void {
		_API.postRequest("cgi_farm_hpage_beast", {
			isfarm: _API.ISFARM,
			ownerId: Reflect.field(_API.currentUser, "uId")
		}, this.upFn, null, "mc");
	}

	// CmdSetup.as:90-118（returntime 剔除/stealtime+3600 到点回发两门独立
	// 原文；写回同一 BeastBase 就地替换 info，返回即入参）
	public function checkUpdate(param1:BeastBase, param2:Bool = true):BeastBase {
		var _loc3_:Array<Dynamic> = param1.info;
		var _loc4_:BeastInfo = new BeastInfo();
		var _loc5_:Bool = false;
		var _loc6_:Int = 0;
		while (_loc6_ < _loc3_.length) {
			if (As3.floatOf(Reflect.field(_loc3_[_loc6_], "returntime")) <= _API.serverTime) {
				_loc5_ = true;
			} else {
				_loc4_.push(_loc3_[_loc6_]);
			}
			if (As3.floatOf(Reflect.field(_loc3_[_loc6_], "stealtime")) + 3600 <= _API.serverTime) {
				_loc5_ = true;
			}
			_loc6_++;
		}
		param1.info = _loc4_;
		if (_loc5_ && param2) {
			this.updateServer();
		}
		return param1;
	}

	// CmdSetup.as:120-125
	private function render():Void {
		this._farmStage = new FarmStage(this._isHappyAnimals);
		_API.animalContainer.addChild(this._farmStage);
		this.setWildAnimal();
	}

	// CmdSetup.as:127-137（hasOwnProperty → As3.hasProp 原型链语义，类头）
	private function showErr(param1:Dynamic):Void {
		if (As3.hasProp(param1, "direction")) {
			_API.alertWindow("error", Reflect.field(param1, "direction"));
		} else {
			_API.alertWindow("error", "系统繁忙,请重试。");
		}
	}

	// CmdSetup.as:139-142
	public function removeText():Void {
		this._farmStage.removeText();
	}

	// CmdSetup.as:144-157（common="mc" 语义标记原样；回调 ecode==0 门是
	// 松等，数值化比对）
	public function getNick():Void {
		var postValue:Dynamic = {
			ownerId: Reflect.field(_API.currentUser, "uId"),
			isfarm: _API.ISFARM
		};
		_API.postRequest("cgi_farm_beast_getnick", postValue, function(param1:Dynamic):Void {
			if (As3.floatOf(Reflect.field(param1, "ecode")) == 0) {
				_dataShell.addNickList(Reflect.field(_API.currentUser, "uId"), Reflect.field(param1, "info"));
			}
		}, null, "mc");
	}

	// CmdSetup.as:159-162
	private function setRemoveText(param1:EvtAPI):Void {
		this._farmStage.removeText();
	}

	// CmdSetup.as:164-168（data 载荷键读经 Reflect——Parent/type/num 原文
	// 键名照录，首字母大写 Parent 是原文 quirk）
	private function setShowText(param1:EvtAPI):Void {
		var _loc2_:Dynamic = param1.data;
		this._farmStage.showText(Reflect.field(_loc2_, "Parent"), Reflect.field(_loc2_, "type"), Reflect.field(_loc2_, "num"));
	}

	// CmdSetup.as:170-209（for-in 下标键循环 → 序号循环，类头；status 松等
	// 数值化；`++canReleaseNum` 前缀自增经 getter+setter 对展开——setter
	// 侧派发副作用每次照发，原文同效）
	public function setup(param1:BeastBase, param2:Bool):Void {
		this._isHappyAnimals = param2;
		if (param1 == null) {
			return;
		}
		this._dataShell = DataShell.getInstance();
		this._dataShell.data = param1;
		this.render();
		var _loc3_:Array<Dynamic> = this._dataShell.data.bReturn;
		var _loc5_:EvtAPI = null;
		var _loc6_:Bool = false;
		var _loc4_:Int = 0;
		while (_loc4_ < _loc3_.length) {
			if (As3.floatOf(Reflect.field(_loc3_[_loc4_], "status")) == 3) {
				_loc5_ = new EvtAPI(EvtAPI.REWARD_CHANGE);
				_loc5_.data = "3";
				CmdAPI.getInstance().api.dispatchEvent(_loc5_);
				return;
			}
			_loc4_++;
		}
		_loc6_ = false;
		_loc4_ = 0;
		while (_loc4_ < _loc3_.length) {
			if (As3.floatOf(Reflect.field(_loc3_[_loc4_], "status")) == 1) {
				var _tools:DataTools = DataTools.getInstance();
				_tools.canReleaseNum = _tools.canReleaseNum + 1;
				_loc6_ = true;
			}
			_loc4_++;
		}
		if (_loc6_) {
			_loc5_ = new EvtAPI(EvtAPI.REWARD_CHANGE);
			_loc5_.data = "1";
			CmdAPI.getInstance().api.dispatchEvent(_loc5_);
		}
	}
}
