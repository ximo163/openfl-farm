package mc.view.main.friend;

import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.text.TextField;
import mc.model.MData;
import utest.Assert;

/**
 * mc.view.main.friend.Friend 纯逻辑（issue #93 write-tests，对 stub
 * 失败）：好友列表行的 friendData setter 链——用户名全角/半角宽度截断
 * 与 ".." 补尾、userName 缺省回填、yellowlevel/yellowstatus null 化零、
 * setMC 未开通牧场灰化；以及 userlevel setter 的分档字号/颜色/y 位表。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/friend/Friend.as
 * —— set friendData :409-480（vipLevel/vipStatus 由 yellowlevel/
 *   yellowstatus 取、**null 化零** :415-429；icon=headPic、userlevel=
 *   sort :431-432；userName 缺省回填 "牧场玩家" :434-436；长度 >4 才进
 *   截断循环 :438——逐字符 charCodeAt>255 计全角 1 否则半角计 1，
 *   宽度判定 `_loc4_ + _loc5_ / 2 > 4` **先判后收**：超限即 break、
 *   已收进 _loc6_ 的字符含触发字符本身（:447-458 循环序：先计数、再
 *   判定、未超才 charAt 追加——**重读原文**：计数在 :447-453、判定
 *   break 在 :455-457、追加在 :458——触发字符已计入宽度但**不进**
 *   串）；截断尾部补 ".." :460-466；长度 ≤4 原样直通——宽度超 4 也
 *   不截 :468-471；setStatus/setMC 尾链 :477-479）；
 * —— set userlevel :286-333（基色 39423；isMe 恒 13369344 覆盖 :289-293；
 *   ≤3 级白 16777215（isMe 仍 13369344）+ 字号 16 bold true、y=5
 *   :295-307；<10 字号 16 bold、y=5 :307-310；<100 字号 13 bold、
 *   y=7 :312-316；<1000 字号 10 bold、y=8 :317-321；<10000 字号 8
 *   **bold false**、y=9 :322-326；else 字号 6 bold false、y=10
 *   :327-330）；
 * —— setMC :657-677（pf 缺位或 0 → ColorMatrixFilter 灰度矩阵 20 元
 *   逐字 + 四件同滤镜、hasMC=false、userName.alpha=0.5、
 *   useHandCursor=false、mouseEnabled=false、nc_btn.alpha=0.6、
 *   vip.alpha=0.6；pf 非 0 → 整段不执行）；
 * —— set icon :586-619（**param1 null 在清 userIcon 后直返**——不建
 *   Loader、不发网络请求，headPic null 的测试数据即走此支路）。
 *
 * 驱动说明：ctor 走 List_Item 素材链（stub 期空 ctor、真身装配素材
 * 取件）——测试经 Type.createEmptyInstance 跳过 ctor（WhistleManagerTest
 * 同款手法），@:access 注入真构造的 userName/leve（TextField 无头可
 * 构造——GameGuideTest:196 先例）与 vip/userIcon/nc_btn/leveBg/
 * status_mc（Sprite/MovieClip 无头可构造——probe 实证）。mainData
 * 注 MData 真身单例（friendStatus 缺省 null → setStatus 空走——
 * 行首 `status_mc.numChildren > 0` 对 0 子件恒 false，链安全）。数据
 * 一律 pf:1 跳过灰化段（灰化单列用例）；headPic 恒 null 走 icon
 * 早返支路——测试零网络。userName 截断用例的 vip 装配段（vipStatus
 * !=0）不进——yellowstatus 恒缺省/null 化零。eval 裸 cast 不做运行
 * 时检查（lessons #7 条）——注入件类型与 stub 字段类型对齐，不做负例。
 */
@:access(mc.view.main.friend.Friend)
class FriendTest {
	public function new() {}

	function setup() {
		MData.getInstance().mainData.friendStatus = null;
	}

	function teardown() {
		MData.getInstance().mainData.friendStatus = null;
	}

	/** 空实例 + 全套注入件。mainData 注真身单例。 */
	function makeFriend():Friend {
		var f:Friend = cast Type.createEmptyInstance(Friend);
		f.userName = new TextField();
		f.leve = new TextField();
		f.vip = new Sprite();
		f.userIcon = new Sprite();
		f.nc_btn = new Sprite();
		f.leveBg = new Sprite();
		f.status_mc = new MovieClip();
		f.mainData = MData.getInstance().mainData;
		return f;
	}

	/** 基础数据：pf:1（跳灰化）、me:false、headPic:null（icon 早返零网络）、
	 * yellow 两键缺省（化零）。userName/sort 由用例覆盖。 */
	function baseData():Dynamic {
		return {uId: "1001", uin: "1001", pf: 1, me: false, headPic: null, sort: 5, userName: "abc"};
	}

	// set friendData :438/:455-466（宽字符截断："牧场abcde"——牧/场 各
	// 计 1、a/b/c/d 半角各 0.5；收到 d 后宽度 2+2=4 未超、d 入串；e 计入
	// 后 4.5>4 触发 break、e 不入串——落 "牧场abcd.."）
	public function test_friendData_truncates_wide_name_at_width() {
		var f = makeFriend();
		var data = baseData();
		data.userName = "牧场abcde";
		f.friendData = data;
		Assert.equals("牧场abcd..", f.user);
	}

	// 截断判定逐字（:455——**严格大于**：宽度恰 4 不截。"abcdefgh" 八半角
	// 宽度恰 4.0 → 循环走完不触发、宽度判决 false → 原样直通 :464-466 的
	// else 支）——注意这是原版 bug 级行为（宽度已超视觉容量仍不截），照钉
	public function test_friendData_width_exactly_four_not_truncated() {
		var f = makeFriend();
		var data = baseData();
		data.userName = "abcdefgh";
		f.friendData = data;
		Assert.equals("abcdefgh", f.user);
	}

	// 半角九件截断（:455-466——九件宽度 4.5 触发，触发件 i 不入串：
	// 落八件 + ".."）
	public function test_friendData_nine_narrow_chars_truncates_after_eight() {
		var f = makeFriend();
		var data = baseData();
		data.userName = "abcdefghi";
		f.friendData = data;
		Assert.equals("abcdefgh..", f.user);
	}

	// 长度闸先于宽度（:438——`_loc3_ > 4` 才进循环；四件宽名 "牧场ab"
	// 长度 4、宽度 5 仍直通，视觉超宽不截——原版 quirks 照钉）
	public function test_friendData_length_four_wide_name_passes_verbatim() {
		var f = makeFriend();
		var data = baseData();
		data.userName = "牧场ab";
		f.friendData = data;
		Assert.equals("牧场ab", f.user);
	}

	// 五件半角直通（:438 进循环但宽度 2.5 恒未超——循环走完判决 false、
	// 落原文支 :464-466）
	public function test_friendData_five_narrow_chars_pass_verbatim() {
		var f = makeFriend();
		var data = baseData();
		data.userName = "abcde";
		f.friendData = data;
		Assert.equals("abcde", f.user);
	}

	// userName 缺省回填（:434-436——`!param1.userName` → 写回数据对象
	// "牧场玩家"；四件长度不截直通 user）
	public function test_friendData_missing_username_backfills_default() {
		var f = makeFriend();
		var data = baseData();
		Reflect.deleteField(data, "userName");
		f.friendData = data;
		Assert.equals("牧场玩家", f.user);
		// 回填写进原数据对象（:435 是对 param1 的赋值——后续 setMC/
		// showNameTip 消费同一对象）
		Assert.equals("牧场玩家", data.userName);
	}

	// yellow 两键缺省化零（:415-429——hasOwnProperty 无关、null 判定
	// 直通：vipLevel/vipStatus 落 0；值存在则透传）
	public function test_friendData_yellow_null_zeroes_and_value_passes() {
		var f = makeFriend();
		var data = baseData();
		f.friendData = data;
		Assert.equals(0, f.vipLevel);
		Assert.equals(0, f.vipStatus);

		// vipLevel 透传（:417-421——yellowlevel 非 null 原样落位；vipStatus
		// 保持 0——vipStatus!=0 会触发 user setter 的 VipL 素材装配支
		// （:152-169 try/catch 内），该支是素材链不进本测试面）
		var f2 = makeFriend();
		var data2 = baseData();
		data2.yellowlevel = 5;
		f2.friendData = data2;
		Assert.equals(5, f2.vipLevel);
	}

	// setMC 灰化段（:657-677——pf 缺位：灰度矩阵 20 元逐字、四件同滤镜、
	// hasMC/mouseEnabled/useHandCursor false、alpha 三件 0.5/0.6/0.6）
	public function test_friendData_no_pf_grays_out_and_disables() {
		var f = makeFriend();
		var data = baseData();
		Reflect.deleteField(data, "pf");
		f.friendData = data;
		Assert.isFalse(f.hasMC);
		Assert.isFalse(f.mouseEnabled);
		Assert.isFalse(f.useHandCursor);
		Assert.equals(0.5, f.userName.alpha);
		Assert.equals(0.6, f.nc_btn.alpha);
		Assert.equals(0.6, f.vip.alpha);
		var filters:Array<Dynamic> = cast f.userName.filters;
		Assert.equals(1, filters.length);
		// matrix 是 openfl 的 get/set 属性——Dynamic 反射读恒 null
		// （lessons #8 条），强类型读出
		var cmf:openfl.filters.ColorMatrixFilter = cast filters[0];
		var matrix = cmf.matrix;
		Assert.equals(20, matrix.length);
		// :659 矩阵逐字——行首三件 0.3/0.59/0.11（RGB 亮度权重）、
		// alpha 行 [0,0,0,1,0]
		Assert.floatEquals(0.3, matrix[0]);
		Assert.floatEquals(0.59, matrix[1]);
		Assert.floatEquals(0.11, matrix[2]);
		Assert.equals(1, matrix[18]);
		// 同一滤镜装到四件（:660-663——openfl set_filters 逐件克隆数组，
		// 引用相等不可钉；钉四件各带一枚 ColorMatrixFilter）
		for (piece in [cast(f.userIcon, openfl.display.DisplayObject), cast(f.leveBg, openfl.display.DisplayObject),
				cast(f.leve, openfl.display.DisplayObject)]) {
			var pf:Array<Dynamic> = cast piece.filters;
			Assert.equals(1, pf.length);
			Assert.isTrue(Std.isOfType(pf[0], openfl.filters.ColorMatrixFilter));
		}
	}

	// pf 非 0 跳过灰化（:658——`!hasOwnProperty("pf") || pf == 0` 双条件
	// 皆否 → 整段不进：滤镜位空、mouseEnabled 未被写 false）
	public function test_friendData_pf_nonzero_skips_gray() {
		var f = makeFriend();
		f.friendData = baseData();
		var filters:Array<Dynamic> = cast f.userName.filters;
		Assert.equals(0, filters.length);
	}

	// userlevel 分档表（:295-310——4 级 isMe false：字号 16/bold true/
	// y=5/色 39423 基色）
	public function test_userlevel_under_ten_format() {
		var f = makeFriend();
		f.userlevel = 4;
		var fmt = f.leve.getTextFormat();
		Assert.equals(16, fmt.size);
		Assert.isTrue(fmt.bold);
		Assert.equals(39423, fmt.color);
		Assert.equals(5, f.leve.y);
	}

	// ≤3 白字（:295-307——3 级：色 16777215 覆盖基色、字号 16/y=5 不变）
	public function test_userlevel_three_or_less_white() {
		var f = makeFriend();
		f.userlevel = 3;
		var fmt = f.leve.getTextFormat();
		Assert.equals(16777215, fmt.color);
		Assert.equals(16, fmt.size);
		Assert.equals(5, f.leve.y);
	}

	// 分档边界逐字（:312-330——10→13/7、100→10/8、1000→8/9 且 bold false、
	// 10000→6/10）
	public function test_userlevel_size_tiers() {
		var f = makeFriend();
		f.userlevel = 10;
		Assert.equals(13, f.leve.getTextFormat().size);
		Assert.equals(7, f.leve.y);

		var f2 = makeFriend();
		f2.userlevel = 100;
		Assert.equals(10, f2.leve.getTextFormat().size);
		Assert.equals(8, f2.leve.y);

		var f3 = makeFriend();
		f3.userlevel = 1000;
		Assert.equals(8, f3.leve.getTextFormat().size);
		Assert.isFalse(f3.leve.getTextFormat().bold);
		Assert.equals(9, f3.leve.y);

		var f4 = makeFriend();
		f4.userlevel = 10000;
		Assert.equals(6, f4.leve.getTextFormat().size);
		Assert.isFalse(f4.leve.getTextFormat().bold);
		Assert.equals(10, f4.leve.y);
	}

	// isMe 红字覆盖（:289-293——isMe 置真后重跑 userlevel  setter：色
	// 13369344 恒覆盖，含 ≤3 支——`if(isMe)` 在内层重置同色）
	public function test_userlevel_isMe_red_overrides() {
		// 注：userlevel 先于 isMe——set isMe 会用 _userLevel 重跑
		// userlevel setter（:370/:375），空实例初值未跑过初始化器，
		// 反序写在忠实实现下对 null.toString() 崩（时序形测试事故）
		var f = makeFriend();
		f.userlevel = 5;
		f.isMe = true;
		Assert.equals(13369344, f.leve.getTextFormat().color);

		var f2 = makeFriend();
		f2.userlevel = 2;
		f2.isMe = true;
		Assert.equals(13369344, f2.leve.getTextFormat().color);
	}
}
