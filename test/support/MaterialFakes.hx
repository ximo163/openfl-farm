package support;

import common.MaterialLib;
import openfl.system.ApplicationDomain;

/**
 * MaterialLib 假域注入（issue #87 write-tests，牧场窗件/光标测试共用）：
 * MaterialLib 的 searchClass 逐 _materialArray 里的 ApplicationDomain 查
 * hasDefinition/getDefinition（MaterialLib.as:76-89），而 openfl 的
 * ApplicationDomain 两个方法都走 Type.resolveClass（openfl 9.5.2
 * ApplicationDomain.hx：hasDefinition = resolveClass(name) != null）——
 * 所以 push 一个普通 ApplicationDomain 后，编译表里与素材同名的 root 包
 * 类即被 getMaterial 取到（Type.createInstance 零参构造）。真素材绑定类
 * 已在 src/ root（SuccessIcon/ErrorIcon/ConfirmIcon/TipBg/ButtonOrange/
 * ButtonBlue，SymbolClass.bind 在 eval 只留痕不做事）；CursorTool 派生名
 * 的两张 Animal 光标假面在 test/ root（test/CursorTool_1_101.hx 等）。
 *
 * eval 按引用收模块：root 包符号类零静态引用不进编译表，resolveClass 得
 * null（容器内实测）——本类的 anchor 数组静态引用它们强制入表。
 *
 * 隔离：MaterialLib 是单例且表无清除口，install 重建 instance（空表起装），
 * reset 把 instance 复位 null——后续 getInstance 得全新空表（同表其他
 * 测试以「注册表为空」为前提：MaterialProxyTest/MoneyIconTest/
 * ValidateCodeWindowTest 等，用例结束必须归位）。
 */
@:access(common.MaterialLib)
class MaterialFakes {
	// 静态引用锚（见类头注）：把素材假类模块拉进 eval 编译表。
	// changed for #90：LevelAndExperienss 是 src/ 真身符号绑定类
	// （farmui_full_v_40 导出，SymbolClass.bind 在 eval 只留痕不做事——
	// ctor 出来的空 MovieClip 恰好就是假面语义，与 SuccessIcon 等同款）；
	// HouseIcon1/HouseIcon2/LExpTitle 是 #90 write-tests 在 test root
	// 平的假面（Update 库素材测试期无真绑定）
	static var anchor:Array<Class<Dynamic>> = [
		SuccessIcon, ErrorIcon, ConfirmIcon, ButtonOrange, ButtonBlue, TipBg,
		CursorTool_1_101, Animal_1001_1, Animal_1502_1,
		LevelAndExperienss, HouseIcon1, HouseIcon2, LExpTitle,
		// SellLockIcon 是 src/ 真身符号绑定类（farmui_full_v_40 导出，
		// lock/unlock 两帧标签——FruitItem ctor 取它挂上再 addChild，
		// 缺位时 eval 抛 #2007，与 AVM 同语义）：零静态引用不进 eval
		// 编译表，锚进来让假域按名解析到它（SymbolClass.bind eval
		// 留痕不做事，ctor 出的空 MovieClip 的 gotoAndStop 对无时间轴
		// 实例是 no-op，正好当假面）
		SellLockIcon,
		// ProductInfo/Animalnfo/Grass/GrassPointNew 是 #91 write-tests 在
		// test root 平的假面（牧场 farmui 库素材测试期无真绑定——
		// ProductInfo 供 HunterInfo/ProductInfo 提示窗、Animalnfo 供
		// AnimalInfo（原文素材名即缺 I 的 "Animalnfo"，AnimalInfo.as:43）、
		// Grass/GrassPointNew 供 GrassCutter 食槽）
		ProductInfo, Animalnfo, Grass, GrassPointNew,
		// Tool_12_5/Tool_12_9/Tool_2_1/Tool_2_34 是 #92 write-tests 在
		// test root 平的假面（PackItem type "12"/"2"|("7"&&id==34) 支
		// 的 "Tool_12_"+id/"Tool_2_"+id 素材名，真实符号在牧场 farmui
		// 库未绑定）
		Tool_12_5, Tool_12_9, Tool_2_1, Tool_2_34,
		// DataLoading 是 #92 write-tests 在 test root 平的假面——
		// mc.view.common.DataLoading ctor 按名取素材后 `.stop()`
		// （DataLoading.as:23-26），SelectWindow/BuyFoodWindow 的字段
		// 初始化器在真 ctor 链必跑（childClick/buyButtonClick 被测支路
		// 的 `new SelectWindow()`/`new BuyFoodWindow()` 无从绕开），
		// 素材库 eval 空载时 null.stop() 即 Null Access
		DataLoading,
		// changed for #92 (visit-5)：HelpAdd 是 #92 write-tests visit-5
		// 在 test root 平的假面——InsectScene.killInsect 按名取素材并写
		// 具名子件 num 的 text（InsectScene.as:288-291），假面 ctor
		// 挂 "num" 名 TextField 并经 lastNum 静态锚暴露断言面
		HelpAdd
	];

	public function new() {}

	// 重建单例并压入假域——此后 MaterialLib.getMaterial("SuccessIcon") 等按名命中
	public static function install():Void {
		MaterialLib.instance = null;
		MaterialLib.getInstance().push(new ApplicationDomain(null));
	}

	// 复位空表：MaterialLib 回到「无注册域」的基线态
	public static function reset():Void {
		MaterialLib.instance = null;
	}
}
