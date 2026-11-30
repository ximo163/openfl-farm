package mc.view.farm.packBar;

import com.minutes.ui.collections.SimpleCollection;
import com.minutes.ui.control.LipiButton;
import com.minutes.ui.core.LipiSkin;
import com.qzone.qui.controls.HList;
import com.qzone.qui.controls.Label;
import com.qzone.qui.events.ScrollEvent;
import com.qzone.utils.AlignUtil;
import common.CommonData;
import common.MaterialLib;
import common.Utils;
import mc.control.Command;
import mc.control.FarmCommand;
import mc.control.ViewControl;
import mc.events.CommonEvent;
import mc.events.TipEvent;
import mc.events.WindowEvent;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.common.DataLoading;
import mc.view.farm.research.ResearchModel;
import mc.view.main.windowControl.WControl;
import mc.view.main.cursor.Cursor;
import openfl.display.MovieClip;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;

/**
 * mc.view.farm.packBar.PackBar —— PackBar.as 逐句对应（issue #92 implement
 * 充真身）。物品背包条：normal/tool 双页过滤（fillterType/fillterData/
 * fillterDenShedData——fillter 拼写原版即如此）、scrollNum 与 hScrollBar
 * 联动、onUseAnimalCub 的数量递减与清零摘除、childClick 的牧草窗/
 * CursorTool 分流、nullTextClick 商店页签分流。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/packBar/PackBar.as。
 *
 * PORT-NOTE(动态键访问)：`param1.data["type"]`/`_loc3_[_loc6_]["tId"]` 等
 * 字符串键动态读写走 Reflect.field/Reflect.setField（数据对象是匿名结构，
 * 非显示对象——scan_dyn_writes 的 Dynamic 写禁律只管显示树件，数据对象写
 * 先例见 GetCropID.hx:720）。
 * PORT-NOTE(真值迭代)：`while(param1[_loc2_])` 遇 undefined/null 洞停步
 * ——_loc2_/_loc4_ 原文是 Number，索引是整数位，经 As3.arrAt(…, int) 读
 * （越界/洞返 null），自增位 As3.floatOf 保持 Number 语义。
 * PORT-NOTE(宽松等值)：`_loc5_.type == "4"` 等是 String 字面量一侧的 AS3
 * 宽松 ==（数值 4 亦真）→ As3.eqString（FRequest 同款先例）；`typeP == 1`/
 * `appid == 3` 是 Number 字面量一侧，数据真实形态即数值，Haxe Dynamic 严格
 * == 语义重合处直比。
 * PORT-NOTE(--amount 递减，:489-496)：`--_loc3_[i]["amount"]` 原文先自减
 * 再读判 0——自减写回数值后经 As3.floatOf 读判，字符串形态的 amount 与
 * AS3 的 NaN→减出 NaN 同语义（NaN == 0 恒 false 不摘除）。
 * PORT-NOTE(WControl 包名)：原文 import `mc.view.main.WindowControl.
 * WControl`——仓内落在 `mc.view.main.windowControl`（小写段先例）。
 * PORT-NOTE(Research 包名)：原文 import `mc.view.farm.Research.
 * ResearchModel`——仓内落在 `mc.view.farm.research`（小写段先例）。
 * PORT-NOTE(Date 解析，:430)：`new Date("7/26/2012 23:59:5")` 美式串经
 * As3.dateOf 解析（nc_addon jinPaiLand 同款先例）；该窗口 2012-07-26 即
 * 过期，closeBtnTips 永不显——原版同死支，照译不删。AS3 Invalid Date
 * time=NaN 比较恒 false 对应 dateOf null 不入支。
 * PORT-NOTE(setTimeout)：`flash.utils.setTimeout` → shim.As3.setTimeout
 * （haxe.Timer 垫片，ToolsPack 同款先例）。
 */
@:keep
class PackBar extends SimpleCollection {
	// PackBar.as:41-81
	private var farmData:FarmData;
	private var mainData:MainData;
	private var lib:MaterialLib = MaterialLib.getInstance();
	private var hlist:HList;
	private var _closeBtnTipsBg:Sprite;
	private var _closeBtn:SimpleButton;
	private var hideTimer:UInt;
	private var dataLoading:DataLoading;
	private var lButton:SimpleButton;
	private var rButton:SimpleButton;
	private var m_mgrLabel:Label;
	private var nullText:TextField;
	private var _tab:MovieClip;
	private var childBar:Sprite;
	private var bakData:Array<Dynamic>;
	private var _selectData:Array<Dynamic>;
	private var _selectType:String = "normal";
	private var _scrollNum:Int;
	private var _showTipsEndTime:String = "7/26/2012 23:59:5";
	private var gotoButton:LipiButton;

	// PackBar.as:83-161（ctor——底图/关闭钮/管理链接/HList/空文案/去商店钮/
	// 载入圈/种子监听/tab 装配 + 首跑 setVisible）
	public function new() {
		super();
		bg = cast this.lib.getMaterial("PackBarBg");
		width = 390;
		height = 120;
		bg.y = -30;
		this.mainData = MData.getInstance().mainData;
		Command.getInstance().mainCommand.addEventListener(FarmData.USE_ANIMAL_CUB, this.onUseAnimalCub, false, 0, true);
		ViewControl.getInstance().addEventListener("animal_change", this.onAnimalChange, false, 0, true);
		this._closeBtn = cast this.lib.getMaterial("PackClose");
		this._closeBtn.addEventListener(MouseEvent.CLICK, this.onClose);
		addChild(this._closeBtn);
		this._closeBtn.x = 370;
		this._closeBtn.y = -10;
		this.m_mgrLabel = new Label("到仓库管理", this.onMgrLinkClicked);
		this.m_mgrLabel.textDefaultFormat.color = 30148;
		this.m_mgrLabel.x = AlignUtil.right(width, this.m_mgrLabel.width) - 10;
		this.m_mgrLabel.y = -20;
		this.m_mgrLabel.useHandCursor = true;
		addChild(this.m_mgrLabel);
		this.hlist = new HList();
		this.hlist.defaultSkin = null;
		this.hlist.itemRenderer = PackItem;
		this.hlist.x = 35;
		this.hlist.y = 5;
		this.hlist.rowCount = 5;
		this.hlist.rowHeight = 63;
		this.hlist.height = 80;
		addChild(this.hlist);
		this.nullText = new TextField();
		this.nullText.autoSize = TextFieldAutoSize.LEFT;
		this.nullText.visible = false;
		this.nullText.defaultTextFormat = new TextFormat("Verdana", 16, null, null, null, null, null, null, TextFormatAlign.CENTER);
		this.nullText.height = 35;
		this.nullText.y = 25;
		this.nullText.x = 20;
		this.nullText.htmlText = "<a href='event:1'><font color='#FF6600'>包里什么都没有，赶快去商店吧</font></a>";
		this.nullText.addEventListener(MouseEvent.CLICK, this.nullTextClick);
		addChild(this.nullText);
		this.gotoButton = new LipiButton();
		this.gotoButton.visible = false;
		this.gotoButton.addEventListener(MouseEvent.CLICK, this.nullTextClick);
		this.gotoButton.bgAlpha = 0;
		this.gotoButton.bgSkin = new LipiSkin(MaterialLib.getInstance().getClass("ButtonBlue"));
		this.gotoButton.label = "去商店";
		this.gotoButton.textColor = 16777215;
		this.gotoButton.x = this.nullText.x + this.nullText.width + 5;
		this.gotoButton.y = 24;
		this.gotoButton.width = 60;
		this.gotoButton.height = 24;
		addChild(this.gotoButton);
		this.dataLoading = new DataLoading();
		this.dataLoading.addEventListener(ViewEvent.LINK_CLICK, this.linkClick);
		this.dataLoading.x = width / 2;
		this.dataLoading.y = height / 2;
		this.dataLoading.visible = false;
		addChild(this.dataLoading);
		this.farmData = MData.getInstance().farmData;
		if (this.farmData.userSeed != null) {
			this.hlist.dataProvider = this.farmData.userSeed;
		}
		this.farmData.addEventListener(FarmData.USER_SEED, this.userSeedChange, false, 0, true);
		this.farmData.addEventListener(FarmData.USER_SEED_LOADING, this.userSeedLoading, false, 0, true);
		this.farmData.addEventListener(FarmData.USER_SEED_ERR, this.userSeedErr, false, 0, true);
		addEventListener(MouseEvent.ROLL_OVER, this.onOver);
		addEventListener(MouseEvent.CLICK, this.onClick);
		addEventListener(ViewEvent.CHILD_CLICK, this.childClick);
		addEventListener(ViewEvent.CHILD_OVER, this.childOver);
		addEventListener(ViewEvent.CHILD_OUT, this.childOut);
		this._tab = cast MaterialLib.getInstance().getMaterial("PackageTab");
		this._tab.addEventListener("tool", this.selectNormal);
		this._tab.addEventListener("tool2", this.selectTool);
		this._tab.x = 35;
		this._tab.y = -28;
		addChild(this._tab);
		this.setVisible();
	}

	// PackBar.as:163-172（scrollNum setter——hScrollBar 缺位归零；trace 原文
	// 照留）
	public var scrollNum(get, set):Int;

	private function set_scrollNum(param1:Int):Int {
		if (this.hlist.hScrollBar != null) {
			this._scrollNum = param1;
		} else {
			this._scrollNum = 0;
		}
		trace("set _scrollNum:" + this._scrollNum);
		return param1;
	}

	// PackBar.as:174-177
	private function hideThis():Void {
		this.visible = false;
	}

	// PackBar.as:179-194（childOver——MouseTip 文本拼装：tDesc 缺省空串 +
	// type "10" 且 appid==3 的驱赶武器覆盖文案）
	private function childOver(param1:ViewEvent):Void {
		var _loc3_:String = null;
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc2_.tipType = "MouseTip";
		if (As3.hasProp(param1.data, "type")) {
			_loc3_ = As3.truthy(Reflect.field(param1.data, "tDesc")) ? Reflect.field(param1.data, "tDesc") : "";
			if (As3.eqString(Reflect.field(param1.data, "type"), "10") && Reflect.field(param1.data, "appid") == 3) {
				_loc3_ = "\n 驱赶武器，去扩展场景使用";
			}
			_loc2_.tipArgument = Reflect.field(param1.data, "tName") + "\n" + _loc3_;
		}
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// PackBar.as:196-203（scrollNum getter——maxScrollPosition 截断，int()
	// 取整经 As3.intOf）
	private function get_scrollNum():Int {
		if (this.hlist.hScrollBar != null) {
			return this._scrollNum < this.hlist.hScrollBar.maxScrollPosition ? this._scrollNum : As3.intOf(this.hlist.hScrollBar.maxScrollPosition);
		}
		return 0;
	}

	// PackBar.as:205-228（selectNormal——切页归零/normal 过滤（好友场再过
	// fillterData 三件锁）+ dataProvider 灌入 + 滚动位回填）
	private function selectNormal(param1:Event = null):Void {
		if (this._selectType != "normal") {
			this.scrollNum = 0;
		}
		this._selectType = "normal";
		if (this.farmData.userSeed != null) {
			if (this.mainData.me) {
				this._selectData = this.fillterType(this.bakData, "normal");
			} else {
				this._selectData = this.fillterData(this.fillterType(this.bakData, "normal"));
			}
			this.hlist.dataProvider = this._selectData;
			if (this.hlist.hScrollBar != null) {
				this.hlist.hScrollBar.scrollPosition = this.scrollNum;
			}
		}
		this.m_mgrLabel.visible = true;
		this.setVisible();
		this.setButtonEnabled();
	}

	// PackBar.as:230-243（fillterDenShedData——type "12" 科研件锁提示原位
	// 写回；while 真值迭代遇洞停步）
	private function fillterDenShedData(param1:Array<Dynamic>):Array<Dynamic> {
		var _loc2_:Float = 0;
		while (As3.truthy(As3.arrAt(param1, As3.intOf(_loc2_)))) {
			if (As3.eqString(Reflect.field(As3.arrAt(param1, As3.intOf(_loc2_)), "type"), "12")) {
				Reflect.setField(As3.arrAt(param1, As3.intOf(_loc2_)), "tDesc", "点击9级以上的窝棚，在科研时使用。");
				Reflect.setField(As3.arrAt(param1, As3.intOf(_loc2_)), "lock", true);
			}
			_loc2_++;
		}
		return param1;
	}

	// PackBar.as:245-266（fillterData——好友牧场三件锁：7 只能自己用/
	// 9 只能放入自己牧场/2 请在活动界面使用，原位写回）
	private function fillterData(param1:Array<Dynamic>):Array<Dynamic> {
		var _loc2_:Float = 0;
		while (As3.truthy(As3.arrAt(param1, As3.intOf(_loc2_)))) {
			if (As3.eqString(Reflect.field(As3.arrAt(param1, As3.intOf(_loc2_)), "type"), "7")) {
				Reflect.setField(As3.arrAt(param1, As3.intOf(_loc2_)), "tDesc", "只能在自己牧场使用");
				Reflect.setField(As3.arrAt(param1, As3.intOf(_loc2_)), "lock", true);
			}
			if (As3.eqString(Reflect.field(As3.arrAt(param1, As3.intOf(_loc2_)), "type"), "9")) {
				Reflect.setField(As3.arrAt(param1, As3.intOf(_loc2_)), "tDesc", "只能放入自己牧场");
				Reflect.setField(As3.arrAt(param1, As3.intOf(_loc2_)), "lock", true);
			}
			if (As3.eqString(Reflect.field(As3.arrAt(param1, As3.intOf(_loc2_)), "type"), "2")) {
				Reflect.setField(As3.arrAt(param1, As3.intOf(_loc2_)), "tDesc", "请在活动界面使用");
				Reflect.setField(As3.arrAt(param1, As3.intOf(_loc2_)), "lock", true);
			}
			_loc2_++;
		}
		return param1;
	}

	// PackBar.as:268-287（fillterType——normal 保 type "4"/"9"；tool 保
	// typeP==1 或 type "12"/"7"/"10"/"2"；while 真值迭代遇洞停步）
	private function fillterType(param1:Array<Dynamic>, param2:String = "normal"):Array<Dynamic> {
		var _loc5_:Dynamic = null;
		var _loc3_:Array<Dynamic> = [];
		var _loc4_:Float = 0;
		while (As3.truthy(As3.arrAt(param1, As3.intOf(_loc4_)))) {
			_loc5_ = As3.arrAt(param1, As3.intOf(_loc4_));
			if (param2 == "normal" && (As3.eqString(Reflect.field(_loc5_, "type"), "4") || As3.eqString(Reflect.field(_loc5_, "type"), "9"))) {
				_loc3_.push(_loc5_);
			} else if (param2 == "tool"
				&& (Reflect.field(_loc5_, "typeP") == 1
					|| As3.eqString(Reflect.field(_loc5_, "type"), "12")
					|| As3.eqString(Reflect.field(_loc5_, "type"), "7")
					|| As3.eqString(Reflect.field(_loc5_, "type"), "10")
					|| As3.eqString(Reflect.field(_loc5_, "type"), "2"))) {
				_loc3_.push(_loc5_);
			}
			_loc4_++;
		}
		return _loc3_;
	}

	// PackBar.as:289-294
	private function childOut(param1:ViewEvent):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// PackBar.as:296-298（setButtonEnabled——原文空体照译）
	private function setButtonEnabled():Void {}

	// PackBar.as:300-309（nullTextClick——normal 页商店 tab1/tool 页 tab2）
	private function nullTextClick(param1:Event):Void {
		if (this._selectType == "normal") {
			WControl.openForName("shop", {"tabSelected": 1});
		} else {
			WControl.openForName("shop", {"tabSelected": 2});
		}
	}

	// PackBar.as:311-314
	private function ScrollHandler(param1:ScrollEvent):Void {
		this.scrollNum = As3.intOf(param1.position);
	}

	// PackBar.as:316-330（userSeedChange——bakData 深拷 + 按当前页签重选）
	private function userSeedChange(param1:Event = null):Void {
		if (this.farmData.userSeed != null) {
			this.bakData = cast Utils.objectCopy(this.farmData.userSeed);
		}
		if (this._selectType == "normal") {
			this._tab.gotoAndStop(1);
			this.selectNormal();
		} else {
			this._tab.gotoAndStop(2);
			this.selectTool();
		}
	}

	// PackBar.as:332-335
	private function rButtonClick(param1:MouseEvent):Void {
		this.setButtonEnabled();
	}

	// PackBar.as:337-376（setVisible——载入中显转圈/有数据显列表/空显
	// 空文案+去商店钮 三面；hScrollBar 监听的摘除-重挂去幂等原文照抄）
	private function setVisible():Void {
		if (this.farmData.userSeedLoading == true) {
			this.hlist.visible = false;
			this.dataLoading.visible = true;
			this.gotoButton.visible = this.nullText.visible = false;
			if (this.hlist.hScrollBar != null) {
				this.hlist.hScrollBar.removeEventListener(ScrollEvent.SCROLL, this.ScrollHandler);
			}
		} else if (this._selectData != null && this._selectData.length > 0) {
			this.hlist.visible = true;
			this.dataLoading.visible = false;
			this.gotoButton.visible = this.nullText.visible = false;
			if (this.hlist.hScrollBar != null) {
				this.hlist.hScrollBar.removeEventListener(ScrollEvent.SCROLL, this.ScrollHandler);
				this.hlist.hScrollBar.addEventListener(ScrollEvent.SCROLL, this.ScrollHandler);
			}
		} else {
			this.hlist.visible = false;
			this.dataLoading.visible = false;
			this.gotoButton.visible = this.nullText.visible = true;
			if (this.hlist.hScrollBar != null) {
				this.hlist.hScrollBar.removeEventListener(ScrollEvent.SCROLL, this.ScrollHandler);
			}
		}
	}

	// PackBar.as:378-384
	private function stageClick(param1:MouseEvent):Void {
		this.visible = false;
		if (stage != null) {
			stage.removeEventListener(MouseEvent.CLICK, this.stageClick);
		}
	}

	// PackBar.as:386-414（selectTool——切页归零/tool 过滤（好友场再过三件锁）
	// + 科研件锁 + dataProvider 灌入 + 滚动位回填；m_mgrLabel 隐）
	private function selectTool(param1:Event = null):Void {
		if (this._selectType != "tool") {
			this.scrollNum = 0;
		}
		this._selectType = "tool";
		this.m_mgrLabel.visible = false;
		if (this.farmData.userSeed != null) {
			if (this.mainData.me) {
				this._selectData = this.fillterType(this.bakData, "tool");
			} else {
				this._selectData = this.fillterData(this.fillterType(this.bakData, "tool"));
			}
			this._selectData = this.fillterDenShedData(this._selectData);
			this.hlist.dataProvider = this._selectData;
			if (this.hlist.hScrollBar != null) {
				this.hlist.hScrollBar.scrollPosition = this.scrollNum;
			}
		}
		this.setVisible();
		this.setButtonEnabled();
	}

	// PackBar.as:416-423（linkClick——"reload" 重取种子 + 显转圈）
	private function linkClick(param1:ViewEvent):Void {
		if (param1.data == "reload") {
			Command.getInstance().farmCommand.getUserSeed(true);
			this.dataLoading.visible = true;
		}
	}

	// PackBar.as:425-456（showCloseBtnTips——2012-07-26 截止的关闭引导气泡，
	// 过期死支照译；3 秒后自摘的闭包取原文 _closeBtnTipsBg 即 this 字段）
	private function showCloseBtnTips():Void {
		var text:TextField = null;
		var now:Float = CommonData.serverTime * 1000;
		var end:Date = As3.dateOf(this._showTipsEndTime);
		if (end != null && now < end.getTime()) {
			this._closeBtnTipsBg = new Sprite();
			this._closeBtnTipsBg.graphics.beginFill(16777215, 0.8);
			this._closeBtnTipsBg.graphics.drawRoundRect(0, 0, 80, 23, 10, 10);
			this._closeBtnTipsBg.graphics.endFill();
			text = new TextField();
			text.text = "点击这里关闭";
			text.height = 20;
			this._closeBtnTipsBg.addChild(text);
			text.y = 1;
			addChild(this._closeBtnTipsBg);
			this._closeBtnTipsBg.x = this._closeBtn.x - 37;
			this._closeBtnTipsBg.y = this._closeBtn.y - 40;
			As3.setTimeout(function():Void {
				if (_closeBtnTipsBg.parent != null) {
					_closeBtnTipsBg.parent.removeChild(_closeBtnTipsBg);
					_closeBtnTipsBg = null;
				}
			}, 3000);
		}
	}

	// PackBar.as:458-461
	private function userSeedLoading(param1:Event):Void {
		this.setVisible();
		this.setButtonEnabled();
	}

	// PackBar.as:463-479（onAnimalChange——窝棚双满才 hideThis：den/shed
	// 位取科研档，容量对 host animal1/animal2）
	private function onAnimalChange(param1:Event):Void {
		var _loc2_:Bool = false;
		var _loc3_:ResearchModel = ResearchModel.gi();
		var _loc4_:Int = As3.intOf(Reflect.field(_loc3_.DenShedLevel, "den"));
		var _loc5_:Int = As3.intOf(MData.getInstance().mainData.getAnimalNum(_loc4_, "窝"));
		var _loc6_:Int = As3.intOf(Reflect.field(MData.getInstance().mainData.host, "animal1"));
		if (_loc6_ == _loc5_) {
			_loc2_ = true;
		}
		_loc4_ = As3.intOf(Reflect.field(_loc3_.DenShedLevel, "shed"));
		_loc5_ = As3.intOf(MData.getInstance().mainData.getAnimalNum(_loc4_, "棚"));
		_loc6_ = As3.intOf(Reflect.field(MData.getInstance().mainData.host, "animal2"));
		if (_loc2_ && _loc6_ == _loc5_) {
			this.hideThis();
		}
	}

	// PackBar.as:481-521（onUseAnimalCub——按 cId 匹 tId 松等，--amount
	// 到 0 splice 摘除 + dataProvider 重灌 + 滚动位回填；第二段轮 hlist
	// 第 0 子件内瓦片，命中支 data 自赋值触发重绘）
	private function onUseAnimalCub(param1:CommonEvent):Void {
		var _loc5_:Dynamic = null;
		var _loc7_:PackItem = null;
		var _loc2_:String = Reflect.field(param1.data, "cId");
		var _loc3_:Array<Dynamic> = this.hlist.dataProvider;
		var _loc4_:Int = As3.intOf(_loc3_.length);
		var _loc6_:Int = 0;
		while (_loc6_ < _loc4_) {
			if (_loc2_ == Reflect.field(_loc3_[_loc6_], "tId")) {
				// --amount 原位自减写回（见类头 PORT-NOTE）
				Reflect.setField(_loc3_[_loc6_], "amount", As3.floatOf(Reflect.field(_loc3_[_loc6_], "amount")) - 1);
				if (As3.floatOf(Reflect.field(_loc3_[_loc6_], "amount")) == 0) {
					_loc3_.splice(_loc6_, 1);
					this.hlist.dataProvider = _loc3_;
					if (this.hlist.hScrollBar != null) {
						this.hlist.hScrollBar.scrollPosition = this.scrollNum;
					}
				}
				break;
			}
			_loc6_++;
		}
		_loc4_ = cast(this.hlist.getChildAt(0), Sprite).numChildren;
		_loc6_ = 0;
		while (_loc6_ < _loc4_) {
			_loc7_ = cast(cast(this.hlist.getChildAt(0), Sprite).getChildAt(_loc6_), PackItem);
			if (Reflect.field(_loc7_.data, "tId") == _loc2_) {
				_loc7_.data = _loc7_.data;
			}
			_loc6_++;
		}
	}

	// PackBar.as:523-544（childClick——type "4" 且 tId "40" 开牧草窗挂
	// selectMuCao；"4"/"7"/"9" 其余进 CursorTool；无 type 键静默）
	private function childClick(param1:ViewEvent):Void {
		var _loc2_:SelectWindow = null;
		if (As3.hasProp(param1.data, "type")) {
			if (As3.eqString(Reflect.field(param1.data, "type"), "4") && As3.eqString(Reflect.field(param1.data, "tId"), "40")) {
				_loc2_ = new SelectWindow();
				_loc2_.confirmFn = this.selectMuCao;
				WControl.open(_loc2_);
			} else if (As3.eqString(Reflect.field(param1.data, "type"), "4")) {
				Cursor.setCursor("CursorTool", param1.data);
			} else if (As3.eqString(Reflect.field(param1.data, "type"), "7")) {
				Cursor.setCursor("CursorTool", param1.data);
			} else if (As3.eqString(Reflect.field(param1.data, "type"), "9")) {
				Cursor.setCursor("CursorTool", param1.data);
			}
		}
	}

	// PackBar.as:546-549
	private function onClose(param1:MouseEvent):Void {
		this.hideThis();
	}

	// PackBar.as:551-554
	private function onOver(param1:MouseEvent):Void {
		Cursor.useSystem(true);
	}

	// PackBar.as:556-561
	private function onMgrLinkClicked(param1:Event):Void {
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.OPEN);
		_loc2_.windowName = "sellCub";
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// PackBar.as:563-566
	private function userSeedErr(param1:Event):Void {
		this.dataLoading.errorText = this.farmData.userSeedErr;
	}

	// PackBar.as:568-575（visible setter——显则挂关闭引导气泡检查）
	private override function set_visible(param1:Bool):Bool {
		if (param1) {
			this.showCloseBtnTips();
		}
		super.set_visible(param1);
		return param1;
	}

	// PackBar.as:577-582（selectMuCao——addFood(param1) 单参直通，type 走
	// 缺省 0；Number→Int 形参经 As3.intOf）
	private function selectMuCao(param1:Float):Void {
		var _loc2_:FarmCommand = null;
		_loc2_ = Command.getInstance().farmCommand;
		_loc2_.addFood(As3.intOf(param1));
	}

	// PackBar.as:584-587
	private function onClick(param1:MouseEvent):Void {
		param1.stopPropagation();
	}

	// PackBar.as:589-592（visible getter——原文覆写直通 super）
	private override function get_visible():Bool {
		return super.get_visible();
	}

	// PackBar.as:594-598
	private function lButtonClick(param1:MouseEvent):Void {
		this.setButtonEnabled();
	}
}
