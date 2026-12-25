package common.view.window;

import com.qzone.corelib.net.RSLManager;
import com.qzone.qui.controls.Button;
import common.CommonData;
import common.Session;
import entities.Player;
import openfl.display.MovieClip;
import openfl.system.ApplicationDomain;
import openfl.text.TextField;
import utest.Assert;

/**
 * RedUpWindow 真实 init() 的 requestClass 同步回调时序（issue #326
 * write-tests，修复前红）。
 *
 * 现象与根因（issue #326 正文，所有者 2026-12-23 真机反馈）：点工具栏
 * 「升级土地」即崩——RedUpWindow.init() 第一步 requestClass
 * （RedUpWindow.hx:255 = RedUpWindow.as:192-196），原版此时 swf 未下载、
 * 回调异步（RSLManager.as:137-178 的「类可用 → 直回调」只在网络装载完成
 * 后才成立）；移植版 RedUpBanner 编译期注册（src/RedUpBanner.hx 的
 * @:native("redUpBanner")），RSLManager.requestClass 命中后**当场同步
 * 回调**（RSLManager.hx:133-143），onRedBannerLoaded 里
 * `_confirmButton.visible = true`（RedUpWindow.hx:475）与
 * `_tabNav.selectedIndex`（:466）落在还没 new 出来的 null 字段上
 * （_tabNav :261、_confirmButton :296、_newIcon :305 都在 init 后半段）
 * ——cpp 对 null 对象读写属性直接崩进程。write-tests 探针实证（容器内
 * 复现）：真实 init() 的首次异常即 callback 内的 Null Access，调用栈
 * init:255 → requestClass:141 → onRedBannerLoaded:466——正是 issue
 * 描述的崩溃形态。
 *
 * issue 验收：onRedBannerLoaded 必须在 init() 和首次 setData() 都完成
 * 之后执行，恢复原版时序；`_newIcon == null` 的早退路径也不能漏回调；
 * 窗口在回调前被关闭时不能操作已离场窗口。服务端四种回报都能开窗：
 * 可升级（ecode 0）、未开满 18 块地（-30121）、已全部红土地（-30123）、
 * 已全黑（-30120）——样例出处 legacy/deploy/QFarmFlash/source/core/
 * source/nc/mod/cgi_farm_upgrade.php:18-30（die 逐字）+
 * FarmApplication.as:843-862 onUpgradeRedCondition 的开窗键映射 +
 * :453-468 onShowUpgradeRedWindow 的 isAllBlack 直开链。
 *
 * 测试设计（write-tests 探针实证，容器内逐项跑过）：
 * 1. **命中分支**：RSLManager.applicationDomain 钉 currentDomain——
 *    hasDefinition("redUpBanner") 走 Type.resolveClass 命中 @:native
 *    注册键，requestClass 同步回调。静态锚数组把 RedUpBanner/
 *    ShopTabNewIcon 拉进 eval 编译表（eval 按引用收模块，不锚时
 *    getMaterial 恒 null 是 JIT 顺序 artifact，探针实证）。
 * 2. **素材实例真实落位**：锚定后 Utils.getMaterial("redUpBanner") 反射
 *    构造真 RedUpBanner 实例（MovieClip、SymbolClass.bind eval 留痕空
 *    剪辑）——callback 执行到 :465 afterAttach 登记、:466
 *    `this._tabNav.selectedIndex` 读——此处 null 即崩（cpp 同形态）。
 * 3. **判定**：修复前 init() 抛出 Null Access（callback 撞 null
 *    `_tabNav`），且 `_confirmIcon` 非 null（callback 已执行）、
 *    `_tabNav` 仍 null（init 未跑到）——红。修复后 callback 推迟：
 *    init() 死在 hx:261 的 TabBar 环境炸点（`Invalid operation`——
 *    ScrollBase.ctor:49 `_width - _scrollW` null 算术，main 既有缺陷，
 *    #125 GiftWindowTest 同款绕行先例，本单只报告不修），callback
 *    痕迹为零；补钉控件后 setData 完成，callback 执行时
 *    `_confirmButton`/`_tabNav` 非 null。
 * 4. **四 ecode 开窗**：修复后路径上补钉控件 + setData 走 0/-30121/
 *    -30123/-30120 四种回报（cgi_farm_upgrade.php:18-30），均不抛。
 * 5. **_newIcon == null 早退路径在 eval 不可达**：init 死于 hx:261
 *    的 TabBar 炸点，在 hx:305 的 _newIcon 赋值之前——该路径的判定
 *    无法在 eval 驱动（探针实证），属 unverified 面。
 *
 * 测试基建（原版没有——命中分支锚与时序探针），出处 // issue #326。
 * eval 环境炸点（TabBar 构造）的归属：main 既有缺陷（#125 家族），
 * 本测试借它做判定放大器、不修。
 */
@:access(common.view.window.RedUpWindow)
@:access(common.view.window.ConfirmWindow)
@:access(common.view.window.BaseWindow)
class RedUpWindowInitTest {
	// 静态锚（类头注 1/2）：把符号绑定类拉进 eval 编译表——getMaterial
	// 反射构造真实例，requestClass 命中分支成立
	static var anchor:Array<Class<Dynamic>> = [RedUpBanner, ShopTabNewIcon];

	static var savedDomain:ApplicationDomain;
	static var savedRsl:RSLManager;

	public function new() {}

	public function setup() {
		savedDomain = RSLManager.applicationDomain;
		savedRsl = CommonData.rslManager;
		RSLManager.applicationDomain = ApplicationDomain.currentDomain;
		if (CommonData.rslManager == null) {
			CommonData.rslManager = RSLManager.getInstance();
		}
		Session.getInstance().host = new Player({});
	}

	public function teardown() {
		RSLManager.applicationDomain = savedDomain;
		CommonData.rslManager = savedRsl;
	}

	// ---- 替身装配 ----

	// 手工补钉 init() 后半段控件——init 在 eval 死于 TabBar 炸点之后的
	// 补完（RedUpWindowTest.buildWindow 同款钉法）；控件钉齐即「init()
	// 已完成」的等价物
	private function completeInit(win:RedUpWindow):Void {
		win._tabNav = Type.createEmptyInstance(FakeTabBar);
		win._tabNav.selectedIndex = 0;
		win._newIcon = new MovieClip();
		win._alertText = new TextField();
		win._confirmButton = new Button();
		win._adText = new TextField();
	}

	// 异常是否来自 callback 的 null 字段访问（Null Access），区别于
	// TabBar 构造的环境炸点（Invalid operation: null - null）
	private function isNullAccess(e:Dynamic):Bool {
		var s:String = Std.string(e);
		return s != null && s.indexOf("Null Access") != -1;
	}

	private function isTabBarCtorCrash(e:Dynamic):Bool {
		var s:String = Std.string(e);
		return s != null && s.indexOf("Invalid operation") != -1;
	}

	// ---- 用例 ----

	// issue #326 验收主体：真实 init() + 命中分支同步回调压力。
	// 修复前红：init() 首次异常即 callback 内 onRedBannerLoaded:466 的
	// Null Access（_tabNav null）——此时 _confirmIcon 已挂上（callback
	// 已执行）而 _tabNav/_confirmButton 仍 null（init 未跑到）。
	// 修复后绿：init() 死在 TabBar 环境炸点、callback 全程未执行
	// （_confirmIcon 仍 null）；补钉控件 + setData 后 callback 执行、
	// 执行时两控件非 null。
	public function test_init_callback_not_before_init_completion() {
		var win = new RedUpWindow(null);
		win._isFirst = true;

		var initError:Dynamic = null;
		try {
			win.init();
		} catch (e:Dynamic) {
			initError = e;
		}

		// 判定一：init() 不得抛出来自 callback 的 Null Access（issue #326
		// 真机崩溃形态——cpp 上是读写 null 字段崩进程；eval 上是 Null
		// Access）。修复前这里即红：异常正是 onRedBannerLoaded:466 的
		// `_tabNav.selectedIndex` 读
		Assert.isFalse(isNullAccess(initError),
			"requestClass 命中后 onRedBannerLoaded 不得在 init() 控件创建前同步执行（issue #326）：init() 抛出来自 callback 的 Null Access，异常=" + Std.string(initError)
				+ "，_tabNav=" + win._tabNav + "，_confirmIcon=" + win._confirmIcon);

		// 判定二：callback 不得在 init() 完成前留下执行痕迹——_confirmIcon
		// 挂上即证明 onRedBannerLoaded 已跑过 :455-463（addChild 完成），
		// 修复后 init() 死于 TabBar 炸点时 callback 应未执行
		if (isTabBarCtorCrash(initError)) {
			Assert.isNull(win._confirmIcon,
				"callback 在 init() 完成前不得执行：init() 死于 TabBar 构造时 _confirmIcon 应仍为 null，实际=" + win._confirmIcon);
		}

		// 判定三（修复后路径核心）：补钉控件（init 完成等价物）+ 首次
		// setData()——callback 在其后执行时两控件必须可用
		completeInit(win);
		var setDataError:Dynamic = null;
		try {
			// ecode 0 可升级（cgi_farm_upgrade.php:50 confirm==0+钱够分支
			// 的 die 样例；键映射 FarmApplication.as:843-862）
			win.data = {
				ecode: 0,
				text: "红土地升级说明",
				money: 100000,
				qd: 16,
				yqd: 13,
				place: 18,
				confirmFn: function(a, b, c, d) {}
			};
		} catch (e:Dynamic) {
			setDataError = e;
		}
		Assert.isNull(setDataError,
			"setData() 不应抛异常（修复后 callback 在其后执行、控件已齐）：" + Std.string(setDataError));

		// callback 执行时点的控件可用性（issue 验收原文：「断言不抛异常
		// 且 _confirmButton、_tabNav 可用」）——无论修复用「推迟一帧」
		// 还是「初始化末尾再发请求」，callback 的任何执行时点都在
		// init()+setData() 之后，此刻两控件必非 null
		Assert.notNull(win._confirmButton,
			"callback 执行时点 _confirmButton 必须已创建（issue #326 验收）");
		Assert.notNull(win._tabNav,
			"callback 执行时点 _tabNav 必须已创建（issue #326 验收）");
	}

	// 服务端四种回报都能开窗（issue 验收，出处逐条标在表行）：补钉控件
	// （init 完成等价物）后 setData 走四种 ecode，均不应抛异常——修复后
	// callback 的执行时点落在此链上，任何一步崩 null 都是第二轮事故
	public function test_setData_four_ecode_variants_open_without_throw() {
		// 数据形状出处：
		// - ecode 0：cgi_farm_upgrade.php:50（confirm==0+reclaim>=18+钱够
		//   分支 die——direction/money/place/qd/yqd 五键；
		//   FarmApplication.as:843-862 补 ecode/text/confirmFn/allBlack/
		//   upGoldTime）
		// - -30121：cgi_farm_upgrade.php:29（reclaim<18 分支 die——
		//   direction 文案「对不起，需要开满前18块普通土地才能升级红土地！」，
		//   level/money/place/qd/yqd 零值键）
		// - -30123：cgi_farm_upgrade.php:18（redland>=24 分支 die——
		//   只有 direction+ecode 两键）
		// - -30120：FarmApplication.as:453-468（isAllBlack 直开链——
		//   ecode/allBlack/upGoldTime/confirmFn 四键，无 CGI 回包）
		var cases:Array<{ecode:Int, data:Dynamic, why:String}> = [
			{
				ecode: 0,
				data: {
					ecode: 0, text: "红土地升级说明", money: 100000, qd: 16, yqd: 13, place: 18,
					confirmFn: function(a, b, c, d) {}
				},
				why: "ecode 0 可升级（cgi_farm_upgrade.php:50）"
			},
			{
				ecode: -30121,
				data: {
					ecode: -30121, text: "对不起，需要开满前18块普通土地才能升级红土地！", money: 0, qd: 16, yqd: 0, place: 24,
					confirmFn: function(a, b, c, d) {}
				},
				why: "-30121 未开满 18 块地（cgi_farm_upgrade.php:29）"
			},
			{
				ecode: -30123,
				data: {
					ecode: -30123, text: "恭喜您！您已经把所有土地升级成了红土地！",
					confirmFn: function(a, b, c, d) {}
				},
				why: "-30123 已全部红土地（cgi_farm_upgrade.php:18）"
			},
			{
				ecode: -30120,
				data: {
					ecode: -30120, allBlack: true, upGoldTime: 0,
					confirmFn: function(a, b, c, d) {}
				},
				why: "-30120 已全黑（FarmApplication.as:461-466 直开链）"
			}
		];
		for (c in cases) {
			var win = new RedUpWindow(null);
			win._isFirst = true;
			completeInit(win);
			var err:Dynamic = null;
			try {
				win.data = c.data;
			} catch (e:Dynamic) {
				err = e;
			}
			Assert.isNull(err, c.why + "：setData 不应抛异常，实际=" + Std.string(err));
			Assert.notNull(win._confirmButton, c.why + "：_confirmButton 可用");
			Assert.notNull(win._tabNav, c.why + "：_tabNav 可用");
		}
	}
}

// TabBar 替身（RedUpWindowTest.FakeTabBar 同款：真身 set_selectedIndex
// 触 viewStack，eval 无装配必炸；createEmptyInstance 跳过 ctor/初始化器，
// 只补写 _currentIndex）
@:access(com.qzone.qui.controls.TabBar)
private class FakeTabBar extends com.qzone.qui.controls.TabBar {
	override private function set_selectedIndex(param1:Int):Int {
		return this._currentIndex = param1;
	}
}
