package mc.api;

import common.INI;
import mc.control.Command;
import mc.control.MainCommand;
import mc.fBridge.FRequest;
import mc.model.MData;
import mc.model.MainData;
import mc.view.farm.GetCropID;
import openfl.events.EventDispatcher;
import openfl.events.IEventDispatcher;
import shim.As3;

/**
 * mc.api.WildCommand —— WildCommand.as 逐句对应（issue #90 充真身——原
 * 签名面 stub 的文件头注明「水晶卖出窗只需要 saleCrystal/getInstance
 * 两个签名面」，但 #90 验收测试钉死 saleCrystal 走 FRequest.postRequest
 * 同栈，stub 直抛过不了，故把卖出链（ctor/getInstance/showErr/
 * saleCrystal/saleCrystalFn）按原文充真身；**getCrystals/crystalFn 仍
 * 留 stub**——它们读写 this.wildData 的 crystalsLoading/crystals/
 * crystalsError 访问器，而 wildData 在原文 ctor 里**从未赋值**（原版
 * 死路径：reloadCrystal 初值 true，getCrystals 一进首支就 null 解引
 * 用），且访问器本体在 WildData stub 上不存在、归「野兽/野生动物」
 * 子系统后续片（wild-shell-ui.json 侧）连同 WildData 一起充）。
 * legacy/decompiled/Master2_v_142/scripts/mc/api/WildCommand.as。
 *
 * PORT-NOTE（`param1["ecode"] == 0` 松等——应答体 ecode 数字 0 与
 * 串 "0" 都进成功支）→ As3.floatOf 数值化比较（仓内 SellCubSureWin
 * .saleComplete 的 errorContent 404/501 判同款通道）；`param1
 * .hasOwnProperty("direction")` → As3.hasProp（含 null 值真字段判真
 * 语义）；`param1["direction"]`/`param1["info"]` 键读经 Reflect；
 * `iniData:XML` → Dynamic（INI stub 的 data 同型承接，eval 恒 null）。
 */
@:keep
class WildCommand extends EventDispatcher {
	// WildCommand.as:15
	private static var instance:WildCommand;

	// WildCommand.as:17-31（字段声明逐字——wildData 原文 ctor 不赋值，
	// 照抄不补）
	private var commURL:String;
	private var mainData:MainData;
	private var fr:FRequest;
	private var iniData:Dynamic;
	private var mainCommand:MainCommand;
	private var wildData:WildData;
	private var commURLnc:String;

	// WildCommand.as:33-41（ctor——单例群直取：FRequest/MData.mainData/
	// GetCropID 双 URL/Command.mainCommand/INI.data。原文无单例守卫）
	public function new(param1:IEventDispatcher = null) {
		super(param1);
		this.fr = FRequest.getInstance();
		this.mainData = MData.getInstance().mainData;
		this.commURL = GetCropID.getCommonUrlFarm();
		this.commURLnc = GetCropID.getCommonUrlNc();
		this.mainCommand = Command.getInstance().mainCommand;
		this.iniData = INI.getInstance().data;
	}

	// WildCommand.as:43-50
	public static function getInstance():WildCommand {
		if (instance == null) {
			instance = new WildCommand();
		}
		return instance;
	}

	// WildCommand.as:52-62（showErr——direction 键在则原样弹，否则
	// "系统繁忙,请重试。"——逗号是半角逐字）
	private function showErr(param1:Dynamic):Void {
		if (As3.hasProp(param1, "direction")) {
			this.mainCommand.alertWindow("error", Std.string(Reflect.field(param1, "direction")));
		} else {
			this.mainCommand.alertWindow("error", "系统繁忙,请重试。");
		}
	}

	// WildCommand.as:64-70（saleCrystal——postRequest(INI.getPostUrl()+
	// "cgi_farm_sell_crystal",{id,num},saleCrystalFn)——键名 **id** 非
	// cId，测试钉死）
	public function saleCrystal(param1:Int, param2:Int):Void {
		this.fr.postRequest(INI.getInstance().getPostUrl() + "cgi_farm_sell_crystal", {
			"id": param1,
			"num": param2
		}, this.saleCrystalFn);
	}

	// WildCommand.as:72-85（saleCrystalFn——ecode==0 成功支：floatWindow
	// (direction)+reloadCrystal=true+getUserMaterial()+addMoney；否则
	// showErr。floatWindow 实参 Dynamic 直传——原文 * 语义）
	private function saleCrystalFn(param1:Dynamic):Void {
		if (As3.floatOf(Reflect.field(param1, "ecode")) == 0) {
			this.mainCommand.floatWindow(Std.string(Reflect.field(param1, "direction")));
			WildData.reloadCrystal = true;
			this.mainCommand.getUserMaterial();
			this.mainCommand.addMoney(param1);
		} else {
			this.showErr(param1);
		}
	}

	// WildCommand.as:87-99（getCrystals——**仍是 stub**：见类头注——
	// 原文读写 this.wildData 访问器，但 wildData 在 ctor 从未赋值（原
	// 版死路径），且 WildData stub 尚无 crystalsLoading/crystals 访问
	// 器面，归野兽子系统后续片连同 WildData 充真身）
	public function getCrystals():Void {
		throw new openfl.errors.Error("not implemented");
	}
}
