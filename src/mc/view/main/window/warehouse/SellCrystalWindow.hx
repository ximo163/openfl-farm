package mc.view.main.window.warehouse;

import com.minutes.ui.core.UIEvent;
import mc.view.common.BaseWindow;
import openfl.events.MouseEvent;

/**
 * mc.view.main.window.warehouse.SellCrystalWindow —— SellCrystalWindow.as 的
 * 签名面 stub（issue #90 write-tests 立，implement 充真身）。
 * legacy 出处：decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/SellCrystalWindow.as
 * （190 行——水晶卖出窗（野生动物掉落材料）：numChange income.text=
 * data["price"]*get_num（**无半价、无 sprice 分支**——与 SellCropWindow/
 * SellCubWindow 两族相异）；confirmButtonClick 走 WildCommand.getInstance()
 * .saleCrystal(cId,get_num)（**非 mainCommand**——野生动物物独立命令线），
 * 派 WindowEvent.CLOSE；keyEnter 无锁判直确认（与两族区别）。
 */
@:keep
class SellCrystalWindow extends BaseWindow {
	// 私有件签名面（SellCrystalWindow.as:33-43 字段声明逐字——_form
	// 是 SellCrystalForm 素材剪辑，AS3 类型 MovieClip 照翻）
	// ——stub 期不装配，write-tests 经 @:access 注入测试件
	private var _form:openfl.display.MovieClip;
	private var _material:mc.view.common.MaterialLoaderProxy;
	private var tipText:openfl.text.TextField;
	private var directionText:openfl.text.TextField;
	private var numbericStepper:com.minutes.ui.control.NumbericStepper;
	private var confirmButton:com.minutes.ui.control.LipiButton;
	public function new() {
		super();
	}

	// SellCrystalWindow.as:67-70（numChange——income.text=data["price"]*
	// numbericStepper.get_num——无半价、无 sprice 分支）
	private function numChange(param1:UIEvent):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// SellCrystalWindow.as:175-181（confirmButtonClick——WildCommand
	// .getInstance().saleCrystal(data["cId"],numbericStepper.get_num)，
	// 派 WindowEvent.CLOSE）
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// SellCrystalWindow.as:49-52（keyEnter——无条件 confirmButtonClick()
	// ——无 lock/isLock 判，与 SellCropWindow/SellCubWindow 两族区别）
	override public function keyEnter():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// SellCrystalWindow.as:137-173（setData——materialProxy.setContent
	// ("wild_drop",cId,data)、stepper max/get 喂 amount、price/income 直乘
	// 无半价、directionText Language.replaceText("sellNum",{minNum:1,
	// maxNum:amount})）
	private function setData():Void {
		throw new openfl.errors.Error("not implemented");
	}
}
