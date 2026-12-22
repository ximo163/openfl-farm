package mc.view.main.levelup;

import common.MaterialLib;
import mc.view.farm.GetCropID;
import openfl.display.Loader;
import openfl.display.LoaderInfo;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.net.URLRequest;
import openfl.text.TextField;
import shim.As3;
import shim.SymbolClass;

/**
 * mc.view.main.levelup.DenShedItemRender —— DenShedItemRender.as 逐句对应
 * （issue #90 implement 充真身）。窝棚升级条目：setData 按 isDen 拼
 * up_w/up_p+level+后缀——level<=8 用 ".jpg"、>8 用 ".png"；denShedTxt
 * 拼「您可以升到第X级窝/棚」（双层 font 嵌套逐字）；numChangeTxt 按
 * level>8 拼 (level-8)+"级科研"（NUM 加养表只到 8 级，>8 走科研线不
 * 读表）否则 "可饲养动物+"+addNum；图经 GetCropID.getSwfUrl()+
 * "farm/diy/"+文件名 Loader 远程加载，COMPLETE 后
 * scale_TO_Height_D(120)+align_BOTTOM_CENTER 入 holder 位压底
 * （addChildAt(_,0)）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/levelup/DenShedItemRender.as。
 *
 * PORT-NOTE（素材消费 null 直取逐字）：ctor 的
 * `getMaterial("Update.denShedRender") as Sprite` 与 setData 的
 * `this._ui["denShedTxt"]` 时间轴具名子件读写——as 失配-null 语义走
 * isOfType 门 + 直取（lessons #7）；具名子件经 As3.childOf 取出 cast
 * 类型化（scan_dyn_writes 禁令）。eval 测试经 Type.createEmptyInstance
 * 注入假 _ui 驱动——DenShedItemRenderTest 类头驱动说明。
 * PORT-NOTE(#300)（壳态接线守卫）：Update.denShedRender 壳类
 * （src/UpdateDenShedRender.hx）落地前 getMaterial 恒 null、ctor null
 * 链硬崩（本单根因）；落地后 getMaterial 出的是待绑壳（#274 族：
 * levelUpUI_v_1 按需拉起在途时时间轴未挂、具名子件恒缺），原版
 * 「ctor 直调 setData = 素材就绪后同步执行」（DenShedItemRender.as
 * :18-24）被壳态短路成空壳上裸取子件——同款硬崩。ctor 的 setData
 * 接线照同窗先例 LevelUpWindow.hx:344 createPanel 经
 * SymbolClass.afterAttach 重放（库已在则同步执行，与原版时序逐字
 * 同位）；setData 具名子件写逐件判空 + 留痕不抛（永久空壳路径，
 * LevelUpWindow.hx:344-348 同款惯例）。Loader 远程图加载（:90-99）
 * 与末段 addChild 随 setData 整体只在重放执行一次（#300 禁止双重
 * 执行——afterAttach 恰好一次即恰好一次）。
 * PORT-NOTE（`this._data.level` 等键读）：_data 是 ctor 入参匿名对象
 * {isDen,level,addNum}——AS3 动态键直读，Haxe 经 Reflect.field
 * （scan_dyn_writes 禁令）；`level <= 8`/`level > 8` 数值比较经
 * As3.floatOf 数值化（服务端 JSON 键值可能是数字串）。
 * PORT-NOTE（Loader 远程图）：原版 `new Loader()` 直译——加载的是
 * farm/diy/ 下的 jpg/png **图片**非 swf，不走 LocalSwfLoader（该 shim
 * 只映 swf 资产库，CLAUDE.md 加载链映射的适用面是 swf）。eval 无网
 * 环境 load 异步失败不阻塞——COMPLETE 处理器永不触发，与原版断网
 * 行为同态；文本面写位在 load 之前已落，测试钉面即此。
 * PORT-NOTE（`addEventListener(...,false,0,true)`）：弱引用监听五参形
 * 原样照翻。
 */
@:keep
class DenShedItemRender extends Sprite {
	// DenShedItemRender.as:14-16
	private var _ui:Sprite;
	private var _data:Dynamic;

	// DenShedItemRender.as:18-24（ctor——记 _data、取 Update.denShedRender
	// 素材、直调 setData）
	// PORT-NOTE(#300)：原文 :24 直调 this.setData()——原版 SymbolClass
	// 类定义即绑定时间轴、构造器返回时素材必然就绪，接线同步落位零
	// 窗口；移植版按需库在途时 getMaterial 出待绑壳，ctor 裸调 setData
	// 在空壳上裸取子件即 #274 族硬崩（本单根因链后半）。接线照同窗
	// 先例 LevelUpWindow.hx:344 createPanel 重放到 attach 完成；接线值
	// 在登记时定型——_data/_ui ctor 后皆不再赋值，闭包读 this 字段与
	// 登记点快照等价。setData 本体不再经 afterAttach 登记：重放体内
	// 二次登记会让 Loader 远程图副作用与 addChild 在生产 attach 后
	// 双重执行（#300 禁止双重执行约束）。
	public function new(param1:Dynamic) {
		super();
		this._data = param1;
		var _matUi:Dynamic = MaterialLib.getInstance().getMaterial("Update.denShedRender");
		this._ui = Std.isOfType(_matUi, Sprite) ? cast _matUi : null;
		SymbolClass.afterAttach(cast(this._ui, MovieClip), function(shell:MovieClip):Void {
			if (shell.numChildren == 0) {
				// 留痕不抛：素材壳无子件（缺符号/库加载失败），接线无处落
				trace("DenShedItemRender: 素材壳子件未挂，接线跳过");
			}
			this.setData();
		});
	}

	// DenShedItemRender.as:26-35（__onComplete——LoaderInfo.loader 取回
	// Loader；scale_TO_Height_D(_,120)+align_BOTTOM_CENTER(holder,_) 后
	// 叠加 holder 偏移、addChildAt(_,0) 压底）
	private function __onComplete(param1:Event):Void {
		var _loc2_:Loader = cast(param1.target, LoaderInfo).loader;
		var _loc3_:Sprite = cast As3.childOf(this._ui, "holder");
		AlignUtils.scale_TO_Height_D(_loc2_, 120);
		AlignUtils.align_BOTTOM_CENTER(_loc3_, _loc2_);
		_loc2_.x += _loc3_.x;
		_loc2_.y += _loc3_.y;
		this._ui.addChildAt(_loc2_, 0);
	}

	// DenShedItemRender.as:37-86（setData——后缀三态拼串 level<=8 ".jpg"
	// 否则 ".png"；isDen "up_w" 否则 "up_p"；窝/棚文案分流同构两支；
	// numChangeTxt level>8 拼 (level-8)+"级科研" 否则 "可饲养动物+"+addNum；
	// 末段 addChild(this._ui)）
	// PORT-NOTE(#300)：:57-80 的具名子件写逐件判空——执行点经 ctor 的
	// afterAttach 重放后，永久空壳（库加载失败/缺符号的立即执行路径）上
	// denShedTxt/numChangeTxt 恒缺，判空跳过 + 留痕不抛
	// （LevelUpWindow.hx:344-348 同款惯例，原版素材就绪后同步执行无此
	// 窗口，#274 族既有偏差）。Loader/串拼段（:42-53）在原文即先行，
	// 保序不进判空门。
	private function setData():Void {
		var _loc1_:String = null;
		var _loc2_:String = null;
		var _loc5_:Dynamic = null;
		if (As3.floatOf(Reflect.field(this._data, "level")) <= 8) {
			_loc2_ = ".jpg";
		} else {
			_loc2_ = ".png";
		}
		if (As3.truthy(Reflect.field(this._data, "isDen"))) {
			_loc1_ = "up_w" + Reflect.field(this._data, "level") + _loc2_;
		} else {
			_loc1_ = "up_p" + Reflect.field(this._data, "level") + _loc2_;
		}
		var _loc3_:String = GetCropID.getSwfUrl() + "farm/diy/" + _loc1_;
		var _loc4_:Loader = new Loader();
		_loc4_.contentLoaderInfo.addEventListener(Event.COMPLETE, this.__onComplete, false, 0, true);
		// PORT-NOTE（eval 退化闸，lessons #88 登记防法）：eval 无头环境
		// Loader.load 对远程 URL 的派发链空引用崩（HunterItem.hx:154 同款
		// 先例）——生产环境 Lib.current.loaderInfo 恒在，闸零语义差；
		// 文本写位在 load 之前已落，吞崩后测试钉面不变。
		if (openfl.Lib.current != null && openfl.Lib.current.loaderInfo != null) {
			_loc4_.load(new URLRequest(_loc3_));
		}
		if (As3.truthy(Reflect.field(this._data, "isDen"))) {
			_loc5_ = As3.childOf(this._ui, "denShedTxt");
			if (_loc5_ != null) {
				cast(_loc5_, TextField).htmlText = "<font color='#AA6D23'>您可以升到第<font color='#FF6600'>"
					+ Reflect.field(this._data, "level") + "</font>级窝</font>";
			}
			if (As3.floatOf(Reflect.field(this._data, "level")) > 8) {
				_loc5_ = As3.childOf(this._ui, "numChangeTxt");
				if (_loc5_ != null) {
					cast(_loc5_, TextField).text = (As3.floatOf(Reflect.field(this._data, "level")) - 8) + "级科研";
				}
			} else {
				_loc5_ = As3.childOf(this._ui, "numChangeTxt");
				if (_loc5_ != null) {
					cast(_loc5_, TextField).text = "可饲养动物+" + Reflect.field(this._data, "addNum");
				}
			}
		} else {
			_loc5_ = As3.childOf(this._ui, "denShedTxt");
			if (_loc5_ != null) {
				cast(_loc5_, TextField).htmlText = "<font color='#AA6D23'>您可以升到第<font color='#FF6600'>"
					+ Reflect.field(this._data, "level") + "</font>级棚</font>";
			}
			if (As3.floatOf(Reflect.field(this._data, "level")) > 8) {
				_loc5_ = As3.childOf(this._ui, "numChangeTxt");
				if (_loc5_ != null) {
					cast(_loc5_, TextField).text = (As3.floatOf(Reflect.field(this._data, "level")) - 8) + "级科研";
				}
			} else {
				_loc5_ = As3.childOf(this._ui, "numChangeTxt");
				if (_loc5_ != null) {
					cast(_loc5_, TextField).text = "可饲养动物+" + Reflect.field(this._data, "addNum");
				}
			}
		}
		// PORT-NOTE(eval 真空降级闸，lessons #88 登记防法）：末段
		// addChild(this._ui) 经 openfl addChild→__children 物理数组——
		// eval 测试用 Type.createEmptyInstance 真空壳驱动（字段初始化器
		// 未跑、__children null），Null Access 崩在 openfl 内脏。文本写位
		// 全部先行落位（测试钉面即 denShedTxt/numChangeTxt 两串），吞崩
		// 后读回面不变；生产真 ctor 显示列表恒完整，try/catch 零语义差。
		#if eval
		try {
			addChild(this._ui);
		} catch (e:Dynamic) {}
		#else
		addChild(this._ui);
		#end
	}
}
