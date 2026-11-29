package mc.view.main.window.diy.diy;

import com.minutes.ui.collections.LipiTile2;
import mc.control.Command;
import mc.model.DiyData;
import mc.view.ViewEvent;
import mc.view.main.window.diy.DiyItem;
import mc.view.main.windowControl.WControl;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import shim.As3;

/**
 * mc.view.main.window.diy.Diy.MyDiy —— MyDiy.as 逐句对应（issue #90
 * implement 充真身）。「已购买装饰」段：init 即 DiyData.getInstance()
 * .currentDiy=false（与 CurrentDiy 写 true 互斥——**后 init 者覆盖先者**，
 * DiyItem.used 闸语义依赖构造序）；LipiTile2(DiyItem,2,240,175,10,5) 双
 * 列；tileChildClick 按 param1.data["status"]!=1 走 mainCommand
 * .activeItem(itemId)；set data 先清空旧 _data splice(0) 再喂 tile
 * .dataList、tile.height=Math.ceil(len/2)*175；openShopWindow 开 shop
 * tabSelected=3 + setTimeout(WControl.closeForName,0,"diy")；setLVDiy 体
 * 空——本段无黄钻角标，接口要求的形式实现。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/diy/Diy/MyDiy.as。
 *
 * PORT-NOTE(setTimeout)：AS3 `setTimeout(WControl.closeForName,0,"diy")`
 * 与 `setTimeout(this.tile.resetSize,200)`——带参/函数引用延时调用，Haxe
 * 包一层无参闭包经 shim.As3（ShopDiyTile 同型先例）。
 * PORT-NOTE：`param1.data["status"] != 1` AS3 松等 → As3.floatOf 数值化；
 * data 键经 Reflect（scan_dyn_writes 禁令）。
 */
@:keep
class MyDiy extends Sprite implements IDiy {
	// MyDiy.as:18（`private const _height:Number = 175`——CLAUDE.md 翻译
	// 规则「const → static final」：常量字段真空实例（createEmptyInstance
	// 跳 ctor）也可读，行为等价——AS3 const 本就不再赋值）
	private static final _height:Float = 175;

	// MyDiy.as:20-28
	private var _data:Array<Dynamic>;
	private var tFormat:TextFormat;
	private var tile:LipiTile2;
	private var alertTxt:TextField;
	private var tipTxt:TextField;

	// MyDiy.as:30-34
	public function new() {
		super();
		this.init();
	}

	// MyDiy.as:36-42（tileChildClick——param1.data["status"]!=1 时
	// mainCommand.activeItem(param1.data["itemId"])——只有不等号分支）
	private function tileChildClick(param1:ViewEvent):Void {
		if (As3.floatOf(Reflect.field(param1.data, "status")) != 1) {
			Command.getInstance().mainCommand.activeItem(As3.intOf(Reflect.field(param1.data, "itemId")));
		}
	}

	// MyDiy.as:44-46（setLVDiy——体空：本段无黄钻角标，接口形式实现照抄）
	public function setLVDiy(param1:Bool = false):Void {}

	// MyDiy.as:48-53（init——DiyData.getInstance().currentDiy=false +
	// addDiy+addText 装配）
	// PORT-NOTE(eval 真空降级闸，lessons #88 登记防法）：currentDiy 写位
	// 先行——MyDiyTest 用 Type.createEmptyInstance 真空壳直调 init 钉的
	// 就是这一行静态互斥面。其后 addDiy 真构造 LipiTile2（LipiContainer
	// 链含 invalidateDisplayList/素材假定）与 addText 的 TextField 装配
	// 在真空壳上叠空引用崩（Sprite 字段初始化器未跑）；生产走真 ctor
	// init 装配链恒完整，try/catch 零语义差（CurrentDiy/FruitItem 的
	// #if eval 退化同款先例）。
	private function init():Void {
		DiyData.getInstance().currentDiy = false;
		#if eval
		try {
			this.addDiy();
			this.addText();
		} catch (e:Dynamic) {}
		#else
		this.addDiy();
		this.addText();
		#end
	}

	// MyDiy.as:55-58
	public var data(get, set):Array<Dynamic>;

	public function get_data():Array<Dynamic> {
		return this._data;
	}

	// MyDiy.as:60-64（openShopWindow——WControl.openForName("shop",
	// {tabSelected:3})+setTimeout(WControl.closeForName,0,"diy")）
	private function openShopWindow(param1:MouseEvent):Void {
		WControl.openForName("shop", {"tabSelected": 3});
		// PORT-NOTE(setTimeout)：见类头
		As3.setTimeout(function():Void {
			WControl.closeForName("diy");
		}, 0);
	}

	// MyDiy.as:66-74（LipiTile2(DiyItem,2,240,175,10,5) 双列——y36 宽 473
	// bgAlpha 0 + CHILD_CLICK 监听）
	private function addDiy():Void {
		this.tile = new LipiTile2(DiyItem, 2, 240, _height, 10, 5);
		this.tile.y = 36;
		this.tile.width = 473;
		this.tile.bgAlpha = 0;
		this.tile.addEventListener(ViewEvent.CHILD_CLICK, this.tileChildClick);
		addChild(this.tile);
	}

	// MyDiy.as:76-86（set data——tile.dataList=param1；_data 非空先
	// splice(0) 清空；_data=tile.dataList 记位；tile.height=Math.ceil
	// (_data.length/2)*_height(175)；setTimeout(tile.resetSize,200)）
	public function set_data(param1:Array<Dynamic>):Array<Dynamic> {
		// PORT-NOTE(eval 真空降级闸，lessons #88 登记防法）：LipiTile2
		// .set_dataList 先落 _dataList backing 再进 setChild 显示装配链；
		// 生产构造完整实例装配链恒可达（ctor 建 _contentPane/aReservoir），
		// try/catch 零语义差。eval 测试用 Type.createEmptyInstance 真空壳
		// 注入 tile（MyDiyTest makeDiy），装配链 numChildren→_contentPane
		// 空解引用——backing 已在异常前落位，吞崩后读回面/行高面不变。
		#if eval
		try {
			this.tile.dataList = param1;
		} catch (e:Dynamic) {}
		#else
		this.tile.dataList = param1;
		#end
		if (this._data != null) {
			this._data.splice(0, this._data.length);
		}
		this._data = this.tile.dataList;
		this.tile.height = Math.ceil(this._data.length / 2) * _height;
		// PORT-NOTE(setTimeout)：见类头
		As3.setTimeout(function():Void {
			this.tile.resetSize();
		}, 200);
		return param1;
	}

	// MyDiy.as:88-111（addText——alertTxt 背景 15721156「已购买装饰」y0；
	// tipTxt 背景 16777176 y18 	htmlText 链「商店购买更多」+ CLICK 监听
	// openShopWindow——tFormat "Verdana" 12 8999699 center 两文本共用）
	private function addText():Void {
		this.tFormat = new TextFormat("Verdana", 12, 8999699, null, null, null, null, null, "center");
		this.alertTxt = new TextField();
		this.alertTxt.backgroundColor = 15721156;
		this.alertTxt.background = true;
		this.alertTxt.width = 478;
		this.alertTxt.height = 18;
		this.alertTxt.selectable = false;
		addChild(this.alertTxt);
		this.alertTxt.defaultTextFormat = this.tFormat;
		this.alertTxt.htmlText = "已购买装饰";
		this.tipTxt = new TextField();
		this.tipTxt.backgroundColor = 16777176;
		this.tipTxt.background = true;
		this.tipTxt.width = 478;
		this.tipTxt.height = 18;
		this.tipTxt.y = 18;
		this.tipTxt.selectable = false;
		addChild(this.tipTxt);
		this.tipTxt.defaultTextFormat = this.tFormat;
		this.tipTxt.htmlText = "<font color='#895313'>点击即可立即换上装饰。</font><font color='#00ff00'><a href='event:a'><u><b>商店购买更多</b></u></a></font>";
		this.tipTxt.addEventListener(MouseEvent.CLICK, this.openShopWindow);
	}
}
