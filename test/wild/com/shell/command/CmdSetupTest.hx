package wild.com.shell.command;

import sys.io.File;
import tools.FakeBeastAPI;
import utest.Assert;
import wild.com.shell.DataShell;
import wild.com.shell.model.beast.BeastBase;

/**
 * CmdSetup 纯逻辑（issue #247 write-tests，对 stub 失败）。出处逐条在
 * 用例注释：legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Shell/
 * command/CmdSetup.as（行号按 FFDec 导出文件）+ spec/modules/
 * wild-shell-ui.json note 3（common="mc" 仅为语义标记，原样照记）。
 *
 * 宿主替身：tools.FakeBeastAPI（IBeastAPI 契约全集，postRequest 只记录
 * 不进网、addPrefix 恒等透传记参——BeastAPI.as:475-477 委托
 * Utils.addPrefix，Utils.hx:121-132 在 appImgPrefix="" 下恒等即原文
 * 行为）。CmdAPI.getInstance().api 换挂替身；CmdSetup ctor 原文在构造时
 * 读快照进静态 _API（CmdSetup.as:30），必须先挂替身再构造。
 *
 * unverified（不在单测，见收尾 JSON）：_API 是静态槽、跨用例存留——
 * 各用例自行重挂替身再构造；getNick 回调写 _dataShell（私有槽，测试
 * 经 @:access 直接装一个 DataShell 实例绕开 setup 的显示装配面）。
 */
@:access(wild.com.shell.command.CmdSetup)
class CmdSetupTest {
	public function new() {}

	var savedApi:IBeastAPI;
	var savedIniData:Xml;

	public function setup() {
		savedApi = CmdAPI.getInstance().api;
		savedIniData = DataShell.InIData;
	}

	public function teardown() {
		CmdAPI.getInstance().api = savedApi;
		DataShell.InIData = savedIniData;
	}

	// 替身装配：serverTime/uId/isfarm 可配（BeastAPI.as:444-446 serverTime
	// ← CommonData.serverTime；:551-553 currentUser ← session.exportObject，
	// uId 键出处 user_run.php:276 下发 user.uId）
	function apiWith(serverTime:Float, uId:Dynamic, isfarm:Int):FakeBeastAPI {
		var api = new FakeBeastAPI();
		api.fakeServerTime = serverTime;
		api.fakeCurrentUser = {uId: uId};
		api.fakeISFARM = isfarm;
		CmdAPI.getInstance().api = api;
		return api;
	}

	// ———— checkUpdate（CmdSetup.as:90-118）时间窗真值表 ————

	// :98 returntime ≤ serverTime → 剔除出 info；:106 stealtime+3600 ≤
	// serverTime → 到点（updateServer）。serverTime 单位秒（与 returntime/
	// stealtime 裸值同轴比较，无换算——serverTime 出处 CommonData.serverTime
	// 与后端 time() 同轴，user_run.php 用 $_QFG['timestamp'] 同值比较，
	// beast_info.php:12 `$_QFG['timestamp'] < …returntime` 同单位）
	static function beastItem(returntime:Float, stealtime:Float, type:Int):Dynamic {
		return {
			app: "isfarm",
			attack: [],
			blood: 12,
			domain: "xy",
			fid: 0,
			id: 1,
			income: 0,
			raisetime: 0,
			returntime: returntime,
			src: 16,
			status: 2,
			stealtime: stealtime,
			type: type
		};
	}

	static function baseWith(items:Array<Dynamic>):BeastBase {
		var base = new BeastBase();
		for (it in items) {
			base.info.push(it);
		}
		return base;
	}

	// :98-104：returntime 未到点（> serverTime）且 stealtime+3600 未到点——
	// 留在 info，不触发回发
	public function test_checkupdate_keeps_item_before_both_deadlines() {
		var api = apiWith(1000, 42, 1);
		var cs = new CmdSetup();
		var item = beastItem(2000, 0, 1); // returntime 2000 > 1000；stealtime 0+3600=3600 > 1000
		var out = cs.checkUpdate(baseWith([item]));
		Assert.equals(1, out.info.length, "未到点留队");
		Assert.isTrue(item == out.info[0], "留的是同一条目");
		Assert.equals(0, api.calls.length, "无到点不回发");
	}

	// :98 边界：returntime == serverTime 到点（`<=` 含等号）——剔除
	public function test_checkupdate_drops_item_at_returntime_boundary() {
		var api = apiWith(2000, 42, 1);
		var cs = new CmdSetup();
		var item = beastItem(2000, 0, 1); // returntime == serverTime 2000
		var out = cs.checkUpdate(baseWith([item]));
		Assert.equals(0, out.info.length, "returntime==serverTime 剔除");
		Assert.equals(1, api.calls.length, "剔除即回发");
		Assert.equals("cgi_farm_hpage_beast", api.calls[0].cmd);
	}

	// :98：returntime 已过点剔除、同列另一条未到点保留——逐条独立判定
	public function test_checkupdate_filters_items_independently() {
		var api = apiWith(1500, 42, 1);
		var cs = new CmdSetup();
		var oldItem = beastItem(1400, 0, 1); // returntime 1400 ≤ 1500 → 剔
		var liveItem = beastItem(9000, 9000, 2); // 全未到点 → 留
		var out = cs.checkUpdate(baseWith([oldItem, liveItem]));
		Assert.equals(1, out.info.length);
		Assert.isTrue(liveItem == out.info[0], "留队的是未到点条目");
		Assert.equals(1, api.calls.length, "有一条到点就回发一次");
	}

	// :106 stealtime+3600 到点但 returntime 未到——条目留队、仍回发：
	// else 分支 push 先于 stealtime 判定（:101-108 两 if 独立），剔除只由
	// returntime 决定
	public function test_checkupdate_steal_deadline_alone_flags_but_keeps_item() {
		var api = apiWith(5000, 42, 1);
		var cs = new CmdSetup();
		// returntime 9000 > 5000 留队；stealtime 1000+3600=4600 ≤ 5000 到点
		var item = beastItem(9000, 1000, 1);
		var out = cs.checkUpdate(baseWith([item]));
		Assert.equals(1, out.info.length, "returntime 未到点不剔除");
		Assert.equals(1, api.calls.length, "stealtime 到点也回发");
	}

	// :106 边界：stealtime+3600 == serverTime 到点（`<=` 含等号）
	public function test_checkupdate_steal_boundary_is_expired() {
		var api = apiWith(4600, 42, 1);
		var cs = new CmdSetup();
		var item = beastItem(9000, 1000, 1); // 1000+3600 == 4600
		cs.checkUpdate(baseWith([item]));
		Assert.equals(1, api.calls.length, "stealtime+3600==serverTime 到点回发");
	}

	// :98/:106 双未到点——零回发（对照钉板：拦截伪「恒回发」实现）
	public function test_checkupdate_no_expiry_no_post() {
		var api = apiWith(100, 42, 1);
		var cs = new CmdSetup();
		var item = beastItem(9000, 9000, 1);
		cs.checkUpdate(baseWith([item]));
		Assert.equals(0, api.calls.length);
	}

	// :113-115：param2=false 抑制回发——剔除照常（if(param5&&param2) 门）
	public function test_checkupdate_param2_false_suppresses_post() {
		var api = apiWith(2000, 42, 1);
		var cs = new CmdSetup();
		var item = beastItem(2000, 0, 1); // 到点剔除
		var out = cs.checkUpdate(baseWith([item]), false);
		Assert.equals(0, out.info.length, "剔除不受 param2 影响");
		Assert.equals(0, api.calls.length, "param2=false 不回发");
	}

	// :112：写回的是同一个 BeastBase（param1.info = _loc4_ 就地替换，
	// 返回值即入参）
	public function test_checkupdate_returns_same_beastbase() {
		var api = apiWith(100, 42, 1);
		var cs = new CmdSetup();
		var base = baseWith([beastItem(9000, 9000, 1)]);
		var out = cs.checkUpdate(base);
		Assert.isTrue(out == base, "返回即入参对象");
	}

	// ———— updateServer/getNick 请求参数面（spec note 3）————

	// CmdSetup.as:82-88：postRequest("cgi_farm_hpage_beast",
	// {isfarm:_API.ISFARM, ownerId:_API.currentUser["uId"]}, upFn, null, "mc")
	// ——common="mc" 语义标记原样照记（spec note 3：URL 选择不因 param5
	// 分流，CmdBeastDefs 两 CMD 都走 _ncCommUrl 农场网关，mync.php:113,124-125
	// 白名单收录）
	public function test_updateserver_posts_hpage_beast_with_mc_marker() {
		var api = apiWith(0, 42, 1);
		var cs = new CmdSetup();
		cs.updateServer();
		Assert.equals(1, api.calls.length);
		Assert.equals("cgi_farm_hpage_beast", api.calls[0].cmd, ":84 cgi 名");
		Assert.equals(1, api.calls[0].params.isfarm, ":85 isfarm←_API.ISFARM");
		Assert.equals(42, api.calls[0].params.ownerId, ":86 ownerId←currentUser.uId");
		Assert.isNull(api.calls[0].act, ":87 第四参 null");
		Assert.equals("mc", api.calls[0].common, ":87 第五参 \"mc\" 语义标记原样");
	}

	// CmdSetup.as:144-157：postRequest("cgi_farm_beast_getnick",
	// {ownerId:_API.currentUser["uId"], isfarm:_API.ISFARM}, fn, null, "mc")
	// ——键序 ownerId 在前（:147-148）
	public function test_getnick_posts_beast_getnick_with_mc_marker() {
		var api = apiWith(0, 77, 0);
		var cs = new CmdSetup();
		cs.getNick();
		Assert.equals(1, api.calls.length);
		Assert.equals("cgi_farm_beast_getnick", api.calls[0].cmd, ":150 cgi 名");
		Assert.equals(77, api.calls[0].params.ownerId, ":147 ownerId←currentUser.uId");
		Assert.equals(0, api.calls[0].params.isfarm, ":148 isfarm←_API.ISFARM");
		Assert.isNull(api.calls[0].act);
		Assert.equals("mc", api.calls[0].common, ":156 第五参 \"mc\" 语义标记原样");
	}

	// :150-156 回调：ecode==0 → _dataShell.addNickList(currentUser.uId,
	// param1["info"])——info 形状出处 cgi_farm_beast_getnick.php:23
	// （{attack,fid,nick} 行集）
	public function test_getnick_callback_ecode_zero_adds_nicklist() {
		var api = apiWith(0, 42, 1);
		var cs = new CmdSetup();
		cs._dataShell = new DataShell();
		cs.getNick();
		var cb:Dynamic = api.calls[0].callback;
		var info:Array<Dynamic> = [{attack: null, fid: 1001, nick: "好友甲"}];
		cb({ecode: 0, info: info});
		var got:Dynamic = cs._dataShell.getNickData("42", "1001");
		Assert.notNull(got, "ecode==0 时按 ownerId/fid 存昵称");
		Assert.equals("好友甲", got.nick);
	}

	// :152 ecode 非 0 → 不写昵称表（if(param1["ecode"] == 0) 门）
	public function test_getnick_callback_nonzero_ecode_writes_nothing() {
		var api = apiWith(0, 42, 1);
		var cs = new CmdSetup();
		cs._dataShell = new DataShell();
		cs.getNick();
		var cb:Dynamic = api.calls[0].callback;
		cb({ecode: 1, info: [{attack: null, fid: 1001, nick: "好友甲"}]});
		Assert.isNull(cs._dataShell.getNickData("42", "1001"), "ecode!=0 不落表");
	}

	// ———— getWildIcon/getWildAnimalIcon URL 前缀拼装（表驱动）————
	// :38-40 `folder.@url` + "farm/wild/pic/" + p1 + "_" + p3 + "_" + p2 +
	// ".jpg"；:54-57 同款无 p3 段。folder url 出处 test/fixtures/
	// wild-v37.xml:2 `<folder url="module/mc/"/>`（逐字拷贝自 deploy
	// wild_v_37.xml）；addPrefix 恒等透传即原文行为（类头）
	function loadFixtureXml():Xml {
		return Xml.parse(File.getContent("test/fixtures/wild-v37.xml")).firstElement();
	}

	function constructWithIni():FakeBeastAPI {
		var api = apiWith(0, 42, 1);
		api.fakeIniData = loadFixtureXml();
		new CmdSetup(); // ctor 快照 _API（CmdSetup.as:30）——静态槽装配
		return api;
	}

	public function test_getwildicon_assembles_pic_url_table() {
		constructWithIni();
		// :40 串形 module/mc/ + farm/wild/pic/<p1>_<p3>_<p2>.jpg
		Assert.equals("module/mc/farm/wild/pic/dog_shop_3.jpg", CmdSetup.getWildIcon("dog", 3, "shop"));
		Assert.equals("module/mc/farm/wild/pic/dog_shop_19.jpg", CmdSetup.getWildIcon("dog", 19, "shop"));
		Assert.equals("module/mc/farm/wild/pic/beast_big_1.jpg", CmdSetup.getWildIcon("beast", 1, "big"));
	}

	public function test_getwildanimalicon_assembles_pic_url_table() {
		constructWithIni();
		// :57 串形 module/mc/ + farm/wild/pic/<p1>_<p2>.jpg
		Assert.equals("module/mc/farm/wild/pic/animal_1.jpg", CmdSetup.getWildAnimalIcon("animal", 1));
		Assert.equals("module/mc/farm/wild/pic/animal_19.jpg", CmdSetup.getWildAnimalIcon("animal", 19));
	}

	// :39/:56：拼装经 addPrefix 一道（folder url 与返回值都过它）
	public function test_icon_urls_pass_through_addprefix() {
		var api = constructWithIni();
		CmdSetup.getWildAnimalIcon("animal", 1);
		Assert.isTrue(api.addPrefixCalls.length > 0, "folder url 经 addPrefix（:39/:56）");
		Assert.equals("module/mc/", api.addPrefixCalls[0], "首个 addPrefix 入参是 folder.@url");
	}
}
