package wild.com.shell;

import com.adobe.serialization.json.JSON;
import sys.io.File;
import utest.Assert;

/**
 * DataShell 纯逻辑（issue #247 write-tests，对 stub 失败）。出处逐条在
 * 用例注释：legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Shell/
 * DataShell.as（行号按 FFDec 导出文件）+ test/fixtures/wild-v37.xml
 * （逐字拷贝 legacy/deploy/QFarmFlash/source/core/module/mc/farm/wild/
 * wild_v_37.xml——spec/modules/wild-shell-ui.json sources:13 的配置权威）。
 *
 * E4X 消费面的测试口径：InIData 装根元素（WildShell.as:117 `XML(data)`
 * 是 E4X 根元素语义，haxe 等价 Xml.parse(str).firstElement()——
 * Utils.loadXMLData 头注同口径）。静态查询（getAnimalInfo/getAnimalName/
 * getWeaponInfo/getDropInfo/getShowYellow/getYellowTip）是 `路径.(@attr==x)
 * [0]` 过滤——E4X 空 XMLList 取 @attr 落空串、取 [0] 落空（Haxe 侧 null）。
 *
 * dy/dy1 站立位与 weapon rect 的 JSON 数组链：文本链的 XML 侧读取在
 * FarmStage/WildAnimal 的显示耦合代码里（不进单测），本测试钉的是同一份
 * 数据的解码端——JSON.decode 即两侧共同的解码门面（FarmStage.as:42/46
 * 直接调、WildAnimal.as:344 经 _API.jsonDecode 一行透传，
 * BeastAPI.as:558-561）。
 */
class DataShellTest {
	public function new() {}

	var savedIniData:Xml;

	public function setup() {
		savedIniData = DataShell.InIData;
		DataShell.InIData = Xml.parse(File.getContent("test/fixtures/wild-v37.xml")).firstElement();
	}

	public function teardown() {
		DataShell.InIData = savedIniData;
	}

	// XML 侧 fixture 读取辅助（测试自身的遍历，不是产品逻辑——产品逻辑
	// 是 DataShell 的查询函数；dy/weapon 链说明见类头）
	static function childNamed(e:Xml, name:String):Xml {
		if (e == null) {
			return null;
		}
		for (c in e.elementsNamed(name)) {
			return c;
		}
		return null;
	}

	// ———— E4X 静态查询（wild_v_37.xml 实配驱动）————

	// DataShell.as:72-76 `InIData.beast.info.(@id == type)[0]`：
	// wild_v_37.xml beast/info id="1" name="野牛"
	public function test_getanimalinfo_finds_by_id() {
		var info = DataShell.getAnimalInfo("1");
		Assert.notNull(info);
		Assert.equals("野牛", info.get("name"), "wild_v_37.xml beast/info id=1");
		Assert.equals("50", info.get("blood"), "id=1 blood=50");
		// id="19" 恐爪龙（blood 230，droprate 双行——配置只此一条双掉落）
		var boss = DataShell.getAnimalInfo("19");
		Assert.equals("恐爪龙", boss.get("name"));
		Assert.equals("230", boss.get("blood"));
	}

	// DataShell.as:75：`[0]` 取首——未命中id 的 XMLList 取 [0] 落空
	// （E4X undefined，Haxe 侧 null）
	public function test_getanimalinfo_missing_id_returns_null() {
		Assert.isNull(DataShell.getAnimalInfo("99"), "无 id=99 野兽");
	}

	// DataShell.as:87-91 `.@name`：命中取 name 属性
	public function test_getanimalname_returns_config_name() {
		Assert.equals("野牛", DataShell.getAnimalName("1"));
		Assert.equals("狐狸", DataShell.getAnimalName("3"));
		Assert.equals("野猪", DataShell.getAnimalName("4"));
	}

	// DataShell.as:90：未命中时空 XMLList 的 @name 取值——E4X 语义空串
	// （XMLList.@attr 在空列表上结果是空 XMLList，String 化 ""）
	public function test_getanimalname_missing_id_returns_empty_string() {
		Assert.equals("", DataShell.getAnimalName("99"));
	}

	// DataShell.as:93-97 `InIData.weapon.info.(@id == type)[0]`：
	// wild_v_37.xml weapon/info id="1" name="青铜箭矢" blood="12"
	public function test_getweaponinfo_finds_by_id() {
		var w = DataShell.getWeaponInfo("1");
		Assert.notNull(w);
		Assert.equals("青铜箭矢", w.get("name"));
		Assert.equals("12", w.get("blood"));
		Assert.equals("黄金飞刀", DataShell.getWeaponInfo("7").get("name"));
		Assert.isNull(DataShell.getWeaponInfo("99"));
	}

	// DataShell.as:126-130 `InIData.crystal.info.(@id == type)[0]`：
	// wild_v_37.xml crystal/info id="3" name="紫水晶" sale="10"
	public function test_getdropinfo_finds_crystal_by_id() {
		var c = DataShell.getDropInfo("3");
		Assert.notNull(c);
		Assert.equals("紫水晶", c.get("name"));
		Assert.equals("10", c.get("sale"));
		Assert.isNull(DataShell.getDropInfo("99"));
	}

	// DataShell.as:66-70 `InIData.weapon.info.(@name == type)[0]`——注意
	// 过滤轴是 @name 不是 @id（与 getWeaponInfo 不对称，原文如此）
	public function test_getshowyellow_filters_by_name_not_id() {
		var y = DataShell.getShowYellow("青铜箭矢");
		Assert.notNull(y, "@name 轴命中");
		Assert.isNull(DataShell.getShowYellow("1"), "@id 串在 @name 轴不命中");
	}

	// DataShell.as:78-85：weapon[0] 存在即返回该元素本身（vip_tip 属性出处
	// wild_v_37.xml weapon 节）
	public function test_getyellowtip_returns_weapon_element() {
		var tip = DataShell.getYellowTip();
		Assert.notNull(tip);
		Assert.equals("weapon", tip.nodeName);
	}

	// DataShell.as:80-82：`InIData.weapon[0] == null` 判空 → 返回 null
	// （无 weapon 子节的配置形态）
	public function test_getyellowtip_null_when_no_weapon_section() {
		DataShell.InIData = Xml.parse("<wild/>").firstElement();
		Assert.isNull(DataShell.getYellowTip());
	}

	// ———— dy/dy1 站立位 JSON 数组链（spec note 4 / issue 测试口径）————
	// wild_v_37.xml beast 节 `dy="[430,510,590]" dy1="[400,460,520]"`
	// （FarmStage.as:42/46 的 decode 对象：ISFARM==1 用 dy1 农场、否则 dy
	// 牧场——CmdSetup.as 同款 ISFARM 极性 FarmStage.as:40-47）
	public function test_beast_dy_dy1_decode_to_position_arrays() {
		var beast = childNamed(DataShell.InIData, "beast");
		var dy:Array<Dynamic> = cast JSON.decode(beast.get("dy"));
		var dy1:Array<Dynamic> = cast JSON.decode(beast.get("dy1"));
		Assert.equals(3, dy.length, "牧场站立位三档");
		Assert.equals(430, dy[0]);
		Assert.equals(510, dy[1]);
		Assert.equals(590, dy[2]);
		Assert.equals(3, dy1.length, "农场站立位三档");
		Assert.equals(400, dy1[0]);
		Assert.equals(460, dy1[1]);
		Assert.equals(520, dy1[2]);
	}

	// ———— weapon rect JSON 数组链（WildAnimal.as:344-345 消费）————
	// wild_v_37.xml beast/info/p/weapon 文本：id=1 是 "[-30,-70,30,40]"，
	// decode 后四元组进 Rectangle(x,y,w,h)（WildAnimal.as:345）
	public function test_weapon_rect_text_decodes_to_four_tuples() {
		var info1 = DataShell.getAnimalInfo("1");
		var rect1:Array<Dynamic> = cast JSON.decode(childNamed(childNamed(info1, "p"), "weapon").firstChild().nodeValue);
		Assert.equals(4, rect1.length);
		Assert.equals(-30, rect1[0]);
		Assert.equals(-70, rect1[1]);
		Assert.equals(30, rect1[2]);
		Assert.equals(40, rect1[3]);
		// id=19 恐爪龙 "[35,-130,10,40]"
		var info19 = DataShell.getAnimalInfo("19");
		var rect19:Array<Dynamic> = cast JSON.decode(childNamed(childNamed(info19, "p"), "weapon").firstChild().nodeValue);
		Assert.equals(35, rect19[0]);
		Assert.equals(-130, rect19[1]);
		Assert.equals(10, rect19[2]);
		Assert.equals(40, rect19[3]);
	}

	// ———— formatString（DataShell.as:99-114）————

	// :104 无尖角直通——哪怕含 &（`&&` 已转义文本落在替换门之外，
	// 原文顺序即如此）
	public function test_formatstring_passes_through_without_angle_brackets() {
		Assert.equals("plain", DataShell.formatString("plain"));
		Assert.equals("a&lt;b", DataShell.formatString("a&lt;b"), "无裸尖角不进门");
	}

	// :106-111 顺序三替：& 先行（/&/g），再 < 再 >
	public function test_formatstring_escapes_in_amp_lt_gt_order() {
		Assert.equals("&lt;a&gt;", DataShell.formatString("<a>"));
		Assert.equals("&amp;&lt;&amp;", DataShell.formatString("&<&"));
		// 顺序敏感钉板：&lt; 进门前若先有裸 < 触发门，& 先替会双重转义
		Assert.equals("&lt;&amp;lt;", DataShell.formatString("<&lt;"), "& 先于 < 替换——已转义片段被再转义");
	}

	// ———— 昵称字典三键面（:132-155/:167-173）————
	// info 行形状出处 cgi_farm_beast_getnick.php:23（{attack,fid,nick}，
	// fid 是数字）

	// :132-136 addNickList 按键存 + 派发 NICK_CHANGE；:148 `fid == param2`
	// 是 AS3 松等（数字 fid 对字符串 param2 命中）
	public function test_nicklist_store_lookup_and_dispatch() {
		var ds = new DataShell();
		var dispatchCount = 0;
		ds.addEventListener(DataShell.NICK_CHANGE, function(_) dispatchCount++);
		var rows:Array<Dynamic> = [
			{attack: null, fid: 1001, nick: "好友甲"},
			{attack: null, fid: 1002, nick: "好友乙"}
		];
		ds.addNickList("42", rows);
		Assert.equals(1, dispatchCount, ":135 addNickList 派发 nick_change");
		var hit:Dynamic = ds.getNickData("42", "1001");
		Assert.notNull(hit, "数字 fid 1001 对字符串 \"1001\" 松等命中（:148 AS3 ==）");
		Assert.equals("好友甲", hit.nick);
		Assert.equals("好友乙", ds.getNickData("42", "1002").nick);
	}

	// :140-143 ownerId 未登记 → null；:153 遍历未命中 → null
	public function test_getnickdata_miss_paths_return_null() {
		var ds = new DataShell();
		Assert.isNull(ds.getNickData("42", "1001"), "ownerId 未登记");
		ds.addNickList("42", [{attack: null, fid: 1001, nick: "好友甲"}]);
		Assert.isNull(ds.getNickData("42", "9999"), "fid 未命中");
		Assert.isNull(ds.getNickData("7", "1001"), "ownerId 换键未命中");
	}

	// :167-173 deleteNick 删键——删后 getNickData 落 null；未登记键删除
	// 不炸（:169 的 if 守卫）
	public function test_deletenick_removes_owner_entry() {
		var ds = new DataShell();
		ds.addNickList("42", [{attack: null, fid: 1001, nick: "好友甲"}]);
		ds.deleteNick("42");
		Assert.isNull(ds.getNickData("42", "1001"), "删键后落空");
		ds.deleteNick("42"); // 再删未登记键——:169 守卫护住
		Assert.isNull(ds.getNickData("42", "1001"));
	}

	// :22-34 常量与静态声明表（本条对 stub 即绿——声明形状钉板）
	public function test_constants_and_static_declarations() {
		Assert.equals("animal_change", DataShell.ANIMAL_CHANGE); // :22
		Assert.equals("animal_update", DataShell.ANIMAL_UPDATE); // :24
		Assert.equals("nick_change", DataShell.NICK_CHANGE); // :26
		Assert.equals("reward_change", DataShell.REWARD_CHANGE); // :28
		// :34 STATUS 七态表（"已返回"=3/"昏迷"=6 是 CmdSetup.setup 的判定键）
		Assert.equals(7, DataShell.STATUS.length);
		Assert.equals("无动物", DataShell.STATUS[0]);
		Assert.equals("已返回", DataShell.STATUS[3]);
		Assert.equals("昏迷", DataShell.STATUS[6]);
		Assert.equals(0, DataShell.sceneLoaded); // :30
		Assert.equals(0, DataShell.toolLoaded); // :32
	}
}
