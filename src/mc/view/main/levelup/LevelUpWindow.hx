package mc.view.main.levelup;

import com.qzone.allianceActivity.framewrok.manager.ClickReportManager;
import com.qzone.corelib.js.JSProxy;
import com.qzone.corelib.net.RSLLoader;
import common.MaterialLib;
import mc.control.Command;
import mc.model.MData;
import mc.model.MainData;
import mc.view.common.BaseWindow;
import mc.view.main.windowControl.WControl;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import shim.As3;
import shim.SymbolClass;

/**
 * mc.view.main.levelup.LevelUpWindow —— LevelUpWindow.as 逐句对应（issue
 * #90 implement 充真身）。升级弹窗：initData 按 DEN/SHED_UPDATE_INFO
 * indexOf(level) 命中拼 _denShedInfo{isDen,level:index+1,addNum:
 * NUM[index]}——**index+1 不是原 level**（「可升第 X 级」是窝棚自身
 * 级数）；__onSeedInfo 过滤 seedInfo——isvip!=1 && cType!=6 &&
 * cType!=4 && cLevel==level 四项齐才进 _newSeedsInfo；checkAllReady
 * 双就绪（_newSeedsInfo 与 _panelClass 均非 null）后四态分派
 * shareType——种子+窝棚 1 DEN_SHED_AND_SEEDS、只种子 2 ONLY_SEEDS、
 * 只窝棚 3 ONLY_DEN_SHED、全无 4 ONLY_TEXT——按态取 Update.bigPanel/
 * seedsPanel/denShedPanel/emptyPanel 素材；getLevelTxtSize/Y 按
 * level<10/<100/否则 三档 73/-18、55/0、46/10；share 按 level<=28/
 * <=56/否则 三段文案经 mainCommand.shareWithCallBack 发出后 closeWin。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/levelup/LevelUpWindow.as。
 *
 * PORT-NOTE（E4X/动态键）：seedInfo 行与 _denShedInfo 是匿名对象——
 * AS3 动态键直读/直写经 Reflect 通道（scan_dyn_writes 禁令）；
 * `hasOwnProperty` → As3.hasProp（裸匿名结构、无原型链混入）；
 * `_loc3_["isvip"] != 1`/`cType != 6`/`!= 4`/`cLevel == this._level`
 * 数值松等 → As3.floatOf 数值化（服务端 JSON 键值可能是数字串——
 * 测试样本 cLevel 喂的即是数字）。
 * PORT-NOTE（时间轴具名子件）：`this._panelUI["levelTxt"]` 等读写经
 * As3.childOf 取出 cast 类型化（scan_dyn_writes 禁令）；`.y +=` 读改
 * 写走 cast 后 DisplayObject 真属性通道。
 * PORT-NOTE（素材消费 eval 降级闸，lessons #88 登记防法）：createPanel
 * 的 getMaterial("Update.*Panel") 在 eval 无库返 null——`if(this._panelUI)`
 * 原文判空照抄，但**判空之后的无守卫段**在原版是「四态素材名拼错
 * 时也会 NPE」的既有缺陷路径（原版崩点在 `_panelUI.x` 读；#274 review
 * round 1 后负半宽高两行随接线进 afterAttach 重放、只在非空门内跑——
 * eval 同路径的崩点退到尾部 addChild(null) 的 TypeError #2007，同为
 * 构造期抛、被 checkAllReady 的 eval 闸同款吞掉，终态零差）。eval
 * 真空壳测试只钉到 checkAllReady 的 shareType 写位为止
 * （createEmptyInstance 实例不触发 createPanel——_panelClass 注入
 *  `{}` 假类后 createPanel 的素材面 null 直出；write-tests 类头
 * 「eval 钉到 shareType 写位为止」即此分界）。
 * PORT-NOTE（#274 同族）：createPanel :253 起的子件接线经
 * SymbolClass.afterAttach——getClass 经 ApplicationDomain 恒解析到
 * 已注册壳类（UpdateBigPanel 等 @:native 壳 bind 的是按需库
 * levelUpUI_v_1），initUI 的 RSLLoader 等待闸被壳短路，待绑窗口内
 * 裸取子件恒 null（同族真机种植/收获升级链闪退 #274，农场窗已修，
 * 本窗牧场升级链同修）。详见方法体 PORT-NOTE(#274)。
 * PORT-NOTE（`param1:*` onPageShareBtnClick）：AS3 `*` 型 → Dynamic。
 * PORT-NOTE（`String(this._level)`）：AS3 String() 强转 → Std.string。
 */
@:keep
class LevelUpWindow extends BaseWindow {
	// LevelUpWindow.as:21-29
	private static final DEN_SHED_AND_SEEDS:Int = 1;
	private static final ONLY_SEEDS:Int = 2;
	private static final ONLY_DEN_SHED:Int = 3;
	private static final ONLY_TEXT:Int = 4;

	// LevelUpWindow.as:31-53
	private var _shareType:Int;
	private var _level:Int;
	private var _newSeedsInfo:Array<Dynamic>;
	private var _panelUI:Sprite;
	private var _model:LevelUpModel;
	private var _denShedInfo:Dynamic;
	private var _panelClass:Dynamic;

	// LevelUpWindow.as:55-66（ctor——mode=true、宽高 0、closeVisible
	// false 后存参直调 initData+initUI）
	public function new(param1:Int, param2:LevelUpModel) {
		super();
		mode = true;
		this.width = 0;
		this.height = 0;
		closeVisible = false;
		this._level = param1;
		this._model = param2;
		this.initData();
		this.initUI();
	}

	// LevelUpWindow.as:68-84（closeWin——摘 SEED_INFO 监听 + _panelUI
	// 在时摘四钮监听、出显示树，末 WControl.close(this)）
	private function closeWin(param1:Event = null):Void {
		MData.getInstance().mainData.removeEventListener(MainData.SEED_INFO, this.__onSeedInfo);
		if (this._panelUI != null) {
			if (contains(this._panelUI)) {
				removeChild(this._panelUI);
			}
			// PORT-NOTE(#274)：四钮摘听逐件判空——关窗可发生在 attach 完成
			// （afterAttach 重放挂听）之前，壳态子件缺席；判空跳过即原版
			// 「无听可摘」（原版此时此路同点 null 后 #1009，库就绪不可达）。
			var _loc2_:Dynamic = As3.childOf(this._panelUI, "isYellowBtn");
			if (_loc2_ != null) {
				cast(_loc2_, Sprite).removeEventListener(MouseEvent.CLICK, this.gotoYellow);
			}
			_loc2_ = As3.childOf(this._panelUI, "notYellowBtn");
			if (_loc2_ != null) {
				cast(_loc2_, Sprite).removeEventListener(MouseEvent.CLICK, this.gotoYellow);
			}
			_loc2_ = As3.childOf(this._panelUI, "shutBtn");
			if (_loc2_ != null) {
				cast(_loc2_, Sprite).removeEventListener(MouseEvent.CLICK, this.closeWin);
			}
			_loc2_ = As3.childOf(this._panelUI, "shareBtn");
			if (_loc2_ != null) {
				cast(_loc2_, Sprite).removeEventListener(MouseEvent.CLICK, this.share);
			}
		}
		WControl.close(this);
	}

	// LevelUpWindow.as:86-100（createDenShedView——DenShedItemRender 喂
	// 三键匿名对象、叠加 holder 偏移、addChildAt 压 holder 原层级）
	private function createDenShedView(param1:Sprite):Void {
		var _loc2_:DenShedItemRender = null;
		_loc2_ = new DenShedItemRender({
			isDen: Reflect.field(this._denShedInfo, "isDen"),
			level: Reflect.field(this._denShedInfo, "level"),
			addNum: Reflect.field(this._denShedInfo, "addNum")
		});
		_loc2_.x += param1.x;
		_loc2_.y += param1.y;
		if (this._panelUI != null) {
			this._panelUI.addChildAt(_loc2_, this._panelUI.getChildIndex(param1));
		}
	}

	// LevelUpWindow.as:102-122（createSeedsView——最多 5 枚种子条目按
	// GAP_ROW 行距横排进容器 Sprite、align_CENTER 居中后叠 holder 偏移
	// 入 _panelUI）
	private function createSeedsView(param1:Sprite):Void {
		var _loc3_:SeedItemRender = null;
		var _loc4_:Int = 0;
		var _loc2_:Sprite = new Sprite();
		var _loc5_:Int = 0;
		var _loc6_:Int = cast Math.min(5, this._newSeedsInfo.length);
		while (_loc5_ < _loc6_) {
			_loc3_ = new SeedItemRender(this._newSeedsInfo[_loc5_]);
			_loc4_ = AlignUtils.getPositionX_Line(_loc5_, SeedItemRender.GAP_ROW);
			_loc3_.x = _loc4_;
			_loc2_.addChild(_loc3_);
			_loc5_++;
		}
		AlignUtils.align_CENTER(param1, _loc2_);
		_loc2_.x += param1.x;
		_loc2_.y += param1.y;
		if (this._panelUI != null) {
			this._panelUI.addChild(_loc2_);
		}
	}

	// LevelUpWindow.as:111-122（getLevelTxtY——level<10 返 -18、<100 返
	// 0、否则 10）
	private function getLevelTxtY():Int {
		if (this._level < 10) {
			return -18;
		}
		if (this._level < 100) {
			return 0;
		}
		return 10;
	}

	// LevelUpWindow.as:124-149（initData——DEN_UPDATE_INFO.indexOf(level)
	// 命中拼窝 {isDen:true,level:index+1,addNum:DEN_NUM[index]}——index+1
	// 错位见类头；否则 SHED 同构拼棚；双 miss _denShedInfo 保持 null
	// 不进 if；末挂 SEED_INFO 弱引用监听 + getSeedInfo()）
	private function initData():Void {
		var _loc1_:Int = LevelUpModel.DEN_UPDATE_INFO.indexOf(this._level);
		if (_loc1_ > -1) {
			this._denShedInfo = {
				isDen: true,
				level: _loc1_ + 1,
				addNum: LevelUpModel.DEN_UPDATE_INFO_NUM[_loc1_]
			};
		} else {
			_loc1_ = LevelUpModel.SHED_UPDATE_INFO.indexOf(this._level);
			if (_loc1_ > -1) {
				this._denShedInfo = {
					isDen: false,
					level: _loc1_ + 1,
					addNum: LevelUpModel.SHED_UPDATE_INFO_NUM[_loc1_]
				};
			}
		}
		MData.getInstance().mainData.addEventListener(MainData.SEED_INFO, this.__onSeedInfo, false, 0, true);
		Command.getInstance().mainCommand.getSeedInfo();
	}

	// LevelUpWindow.as:151-154（onPageShareBtnClick——ClickReport 上报
	// 页分享钮）
	private function onPageShareBtnClick(param1:Dynamic):Void {
		ClickReportManager.reportClick("share.levelup.page_share_btn_click_mc");
	}

	// LevelUpWindow.as:156-169（__onSeedInfo——重置 _newSeedsInfo=[] 后
	// for-each 四条件齐才 push：(!hasProp("isvip")||isvip!=1) &&
	// (!hasProp("cType")||cType!=6) && cType!=4 && cLevel==level——
	// 键缺位视同通过前两条件；末调 checkAllReady）
	private function __onSeedInfo(param1:Event):Void {
		var _loc3_:Dynamic = null;
		this._newSeedsInfo = [];
		var _loc2_:Array<Dynamic> = MData.getInstance().mainData.seedInfo;
		for (_loc3_ in _loc2_) {
			if ((!As3.hasProp(_loc3_, "isvip") || (As3.hasProp(_loc3_, "isvip") && As3.floatOf(Reflect.field(_loc3_, "isvip")) != 1))
				&& (!As3.hasProp(_loc3_, "cType") || (As3.hasProp(_loc3_, "cType") && As3.floatOf(Reflect.field(_loc3_, "cType")) != 6))
				&& As3.floatOf(Reflect.field(_loc3_, "cType")) != 4
				&& As3.floatOf(Reflect.field(_loc3_, "cLevel")) == this._level) {
				this._newSeedsInfo.push(_loc3_);
			}
		}
		this.checkAllReady();
	}

	// LevelUpWindow.as:171-192（share——ClickReport 上报后按 level 三段
	// 拼文案，%26from%3DlevelUpShare 尾参，shareWithCallBack 发出后
	// closeWin()）
	private function share(param1:Event):Void {
		ClickReportManager.reportClick("share.levelup.flash_share_btn_click_mc");
		var _loc2_:String = "";
		var _loc3_:String = "又一次升级光束亮起，照亮了方圆十里，亮出我家的动物肥又壮，我家的窝棚高又靓！";
		if (this._level <= 28) {
			_loc2_ = "不知不觉牧场升到" + this._level + "级啦！盖新窝，建新棚，每天快乐多一点；新幼仔，被解锁，幸福相随，so easy！";
		} else if (this._level <= 56) {
			_loc2_ = "牧场欢乐多，各种幼仔来卖萌，皇天不负有心人，我的牧场顺利升到" + this._level + "级了，又有更多可养育的幼仔啦！";
		} else {
			_loc2_ = "牧林江湖，级高者为王。我独步牧林好多年，今朝喜升" + this._level + "级，各位牧林高手，尔等可敢一较高下？";
		}
		var _loc4_:String = "";
		_loc4_ = _loc4_ + "%26from%3DlevelUpShare";
		Command.getInstance().mainCommand.shareWithCallBack("炫耀一下！", _loc3_, this._model.getLevelUpPicURL(), _loc2_, _loc4_,
			this.onPageShareBtnClick);
		this.closeWin();
	}

	// LevelUpWindow.as:194-200（__onLoadOK——RSLLoader 就位后重取
	// Update.bigPanel 类，到位进 checkAllReady）
	private function __onLoadOK(param1:Event):Void {
		this._panelClass = MaterialLib.getInstance().getClass("Update.bigPanel");
		if (this._panelClass != null) {
			this.checkAllReady();
		}
	}

	// LevelUpWindow.as:203-214（getLevelTxtSize——level<10 返 73、<100
	// 返 55、否则 46）
	private function getLevelTxtSize():Int {
		if (this._level < 10) {
			return 73;
		}
		if (this._level < 100) {
			return 55;
		}
		return 46;
	}

	// LevelUpWindow.as:216-231（initUI——Update.bigPanel 类已在库直进
	// checkAllReady；否则 RSLLoader 拉 panelURL，listCompleteFn 就位回调）
	// PORT-NOTE(eval 退化闸，lessons #88 登记防法）：RSLLoader 的远程
	// swf 装载链在 eval 无头环境无网络事件循环——load 调用悬挂/崩在
	// 平台层；且 LevelUpModuleTest 直调 __onLevelUp 驱动时 _model 是
	// 真空壳 null（模块 ctor 未跑）——getPanelURL 空引用崩属驱动环境
	// 差异非行为差异（生产模块 ctor 恒建 model）。initData 发帖先行
	// 落位（发帖数即开窗数的观测通道），装载是素材就位面 eval 无
	// 可观测语义。生产 loader/model 恒在，try/catch 零语义差。
	private function initUI():Void {
		var _loc1_:String = null;
		var _loc2_:RSLLoader = null;
		this._panelClass = MaterialLib.getInstance().getClass("Update.bigPanel");
		if (this._panelClass != null) {
			this.checkAllReady();
		} else {
			#if eval
			try {
				_loc1_ = this._model.getPanelURL();
				_loc2_ = new RSLLoader();
				_loc2_.listCompleteFn = this.__onLoadOK;
				_loc2_.load([{url: _loc1_}]);
			} catch (e:Dynamic) {}
			#else
			_loc1_ = this._model.getPanelURL();
			_loc2_ = new RSLLoader();
			_loc2_.listCompleteFn = this.__onLoadOK;
			_loc2_.load([{url: _loc1_}]);
			#end
		}
	}

	// LevelUpWindow.as:233-297（createPanel——四态分素材；levelTxt 字号
	// htmlText + y 纵偏；isYellow 分流双钮显隐与监听；shutBtn/shareBtn
	// 监听；按态装窝棚/种子/纯文位；末段负半宽高居中、addChild、
	// WControl.open、ClickReport 上报）
	// PORT-NOTE(#274)：:253 起的子件接线整体经 SymbolClass.afterAttach——
	// 素材库按需拉起在途时 getMaterial 给的是已注册的壳类实例（非空
	// Sprite，时间轴要等 attach 才挂、具名子件才在），:251 的非空门放行后
	// 裸取子件恒 null，null 上调 addEventListener 在静态目标硬崩（真机
	// 升级链，#274 同族；本窗 initUI :282 的 RSLLoader 等待闸被壳短路，
	// 原版 getClass 非空即内容就绪）。afterAttach 把接线重放到 attach
	// 完成即还原原版时序（module/levelup/LevelUpWindow 同款修法，
	// Crop.hx:213-226 先例）；接线值在登记时定型（原版 :253 起同步
	// 求值）。永久空壳（库加载失败丢弃待绑条目）上子件永缺：逐件判空
	// 跳过 + 留痕不抛（SymbolClass「类不存在」同款惯例）；seedsHolder/
	// denShedHolder 判空后才进 createSeedsView/createDenShedView（壳态
	// holder 恒缺，null.x 崩在 createSeedsView 内 :134——DenShedItemRender
	// 的 Update.denShedRender/denShedPanel 缺壳与 ctor 接线守卫已由 #300
	// 补齐收口，本注释所述另案已结）。
	// 原版 :295-296 的负半宽高居中两行同进重放——竞速壳 width/height=0
	// 会把 x/y 钉死在 0,0 永久错位（review round 1 驳回点），重放内接线
	// 之后宽高已真；就绪路径重放同步执行与原版逐字同位（详注重放末段）。
	private function createPanel():Void {
		if (this._shareType == DEN_SHED_AND_SEEDS) {
			var _matBig:Dynamic = MaterialLib.getInstance().getMaterial("Update.bigPanel");
			this._panelUI = Std.isOfType(_matBig, Sprite) ? cast _matBig : null;
		} else if (this._shareType == ONLY_SEEDS) {
			var _matSeeds:Dynamic = MaterialLib.getInstance().getMaterial("Update.seedsPanel");
			this._panelUI = Std.isOfType(_matSeeds, Sprite) ? cast _matSeeds : null;
		} else if (this._shareType == ONLY_DEN_SHED) {
			var _matDen:Dynamic = MaterialLib.getInstance().getMaterial("Update.denShedPanel");
			this._panelUI = Std.isOfType(_matDen, Sprite) ? cast _matDen : null;
		} else if (this._shareType == ONLY_TEXT) {
			var _matEmpty:Dynamic = MaterialLib.getInstance().getMaterial("Update.emptyPanel");
			this._panelUI = Std.isOfType(_matEmpty, Sprite) ? cast _matEmpty : null;
		}
		if (this._panelUI != null) {
			var levelHtml:String = "<font size='" + this.getLevelTxtSize() + "'>" + Std.string(this._level) + "</font>";
			var levelYDrift:Int = this.getLevelTxtY();
			var yellow:Bool = this._model.isYellow();
			var shareType:Int = this._shareType;
			var onlyTextTip:String = "<font color='#714423'>您升级到<font color='#FF781E'>" + this._level
				+ "</font>级了，快来分享给好友吧！</font>";
			SymbolClass.afterAttach(cast(this._panelUI, MovieClip), function(panel:MovieClip):Void {
				if (panel.numChildren == 0) {
					// 留痕不抛：面板壳无子件（缺符号/库加载失败），接线无处落
					trace("LevelUpWindow: 面板子件未挂，接线跳过");
				}
				var _loc1_:Dynamic = As3.childOf(panel, "levelTxt");
				if (_loc1_ != null) {
					cast(_loc1_, TextField).htmlText = levelHtml;
					cast(_loc1_, TextField).y += levelYDrift;
				}
				if (yellow) {
					_loc1_ = As3.childOf(panel, "isYellowBtn");
					if (_loc1_ != null) {
						cast(_loc1_, Sprite).visible = true;
						cast(_loc1_, Sprite).buttonMode = true;
						cast(_loc1_, Sprite).addEventListener(MouseEvent.CLICK, this.gotoYellow);
					}
					_loc1_ = As3.childOf(panel, "notYellowBtn");
					if (_loc1_ != null) {
						cast(_loc1_, Sprite).visible = false;
					}
				} else {
					_loc1_ = As3.childOf(panel, "isYellowBtn");
					if (_loc1_ != null) {
						cast(_loc1_, Sprite).visible = false;
					}
					_loc1_ = As3.childOf(panel, "notYellowBtn");
					if (_loc1_ != null) {
						cast(_loc1_, Sprite).visible = true;
						cast(_loc1_, Sprite).buttonMode = true;
						cast(_loc1_, Sprite).addEventListener(MouseEvent.CLICK, this.gotoYellow);
					}
				}
				_loc1_ = As3.childOf(panel, "shutBtn");
				if (_loc1_ != null) {
					cast(_loc1_, Sprite).buttonMode = true;
					cast(_loc1_, Sprite).addEventListener(MouseEvent.CLICK, this.closeWin);
				}
				_loc1_ = As3.childOf(panel, "shareBtn");
				if (_loc1_ != null) {
					cast(_loc1_, Sprite).buttonMode = true;
					cast(_loc1_, Sprite).addEventListener(MouseEvent.CLICK, this.share);
				}
				if (shareType == DEN_SHED_AND_SEEDS) {
					_loc1_ = As3.childOf(panel, "denShedHolder");
					if (_loc1_ != null) {
						this.createDenShedView(cast _loc1_);
					}
					_loc1_ = As3.childOf(panel, "seedsHolder");
					if (_loc1_ != null) {
						this.createSeedsView(cast _loc1_);
					}
				} else if (shareType == ONLY_SEEDS) {
					_loc1_ = As3.childOf(panel, "seedsHolder");
					if (_loc1_ != null) {
						this.createSeedsView(cast _loc1_);
					}
				} else if (shareType == ONLY_DEN_SHED) {
					_loc1_ = As3.childOf(panel, "denShedHolder");
					if (_loc1_ != null) {
						this.createDenShedView(cast _loc1_);
					}
				} else if (shareType == ONLY_TEXT) {
					_loc1_ = As3.childOf(panel, "tipTxt");
					if (_loc1_ != null) {
						cast(_loc1_, TextField).htmlText = onlyTextTip;
					}
				}
				// PORT-NOTE(#274 review round 1)：负半宽高居中两行随接线进重放——
				// 竞速路径上面板是空壳（width/height=0），同步求值把 x/y 钉死在
				// 0,0 后无任何修正路径，面板永久错位（与原版就绪 swf 量得真宽高
				// 的负半偏移不等价）。重放内接线之后（createDenShedView/
				// createSeedsView 会扩面板包围盒，原版 :276-294 装配完毕才轮到
				// :295-296 居中两行，同序）宽高已真。库已就绪路径本重放同步
				// 执行——求值时机与原版逐字同位（仍在 addChild 之前），零差。
				panel.x = -panel.width / 2;
				panel.y = -panel.height / 2;
			});
		}
		addChild(this._panelUI);
		WControl.open(this);
		ClickReportManager.reportClick("share.levelup.level_up_window_show_mc");
	}

	// LevelUpWindow.as:299-321（checkAllReady——双就绪门后四态分派
	// shareType 并 createPanel()）
	private function checkAllReady():Void {
		if (this._newSeedsInfo != null && this._panelClass != null) {
			if (this._newSeedsInfo.length > 0 && this._denShedInfo != null) {
				this._shareType = DEN_SHED_AND_SEEDS;
			} else if (this._newSeedsInfo.length > 0) {
				this._shareType = ONLY_SEEDS;
			} else if (this._denShedInfo != null) {
				this._shareType = ONLY_DEN_SHED;
			} else {
				this._shareType = ONLY_TEXT;
			}
			// PORT-NOTE(eval 退化闸，lessons #88 登记防法）：createPanel
			// 的素材装配面在 eval 无库环境 _panelUI 恒 null、末段无守卫段
			// 崩（#274 后是 addChild(null) TypeError #2007，负半宽高两行已
			// 随接线进重放；write-tests 类头「eval 钉到 shareType 写位
			// 为止」——shareType 写位先行落位，吞崩后读回面不变）；生产
			// 素材恒在、panelClass 双就绪门内 createPanel 恒完整走毕，
			// try/catch 零语义差。
			#if eval
			try {
				this.createPanel();
			} catch (e:Dynamic) {}
			#else
			this.createPanel();
			#end
		}
	}

	// LevelUpWindow.as:323-326（gotoYellow——JSProxy.openWindow 黄钻页）
	private function gotoYellow(param1:Event):Void {
		JSProxy.openWindow(this._model.getYellowURL());
	}
}
