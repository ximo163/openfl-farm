package wild.com.shell.business.analyzer.setup;

import utest.Assert;
import wild.com.shell.model.beast.BeastBase;
import wild.com.shell.model.beast.BeastInfo;
import wild.com.shell.model.beast.BeastReturn;
import wild.com.shell.model.crystal.CrystalDrop;

/**
 * ParserBeast/BeastBase/BeastInfo/BeastReturn/CrystalDrop 纯逻辑
 * （issue #247 write-tests，对 stub 失败）。出处逐条在用例注释：
 * legacy/decompiled/WildShellNc_v_5/scripts/wild/com/Shell/business/
 * analyzer/setup/ParserBeast.as + model/beast|model/crystal 三个
 * dynamic Array 子类 + BeastBase.as（行号按 FFDec 导出文件）。
 *
 * 输入形状出处：legacy/deploy/QFarmFlash/source/core/source/nc/mod/
 * user_run.php:276（`"beast":{"drop":…,"info":…,"return":…}`——info 行
 * 出处 source/nc/plus/beast_info.php:20、return 行 beasts_return.php:13、
 * drop 行 beast_info.php:90），即 issue「wild_v_37.xml beast 节做
 * fixture」note 4 口径里的 beastBase 组装段。
 *
 * unverified（不在单测，见收尾 JSON）：Array 子类的翻译形态（组合
 * 背衬/abstract）不钉——测试只过 parse/push/length/下标读的数组契约；
 * `dynamic` 动态字段写面（本子系统消费方只读不写，stub 类头注）。
 */
class ParserBeastTest {
	public function new() {}

	// —— fixture：user_run.php:276 beast 段形状（行内出处注释）——
	// info 行：beast_info.php:20（app/attack/blood/domain/fid/id/income/
	// raisetime/returntime/src/status/stealtime/type 键序照录）
	static function infoEntry(id:Int, type:Int):Dynamic {
		return {
			app: "isfarm",
			attack: [],
			blood: 12,
			domain: "xy",
			fid: 0,
			id: id,
			income: 0,
			raisetime: 1000,
			returntime: 2000,
			src: 16,
			status: 2,
			stealtime: 1000,
			type: type
		};
	}

	// return 行：beasts_return.php:13（curblood/income/isfarm/isqz/
	// leftraise/restleft/price/status/totalblood/type）
	static function returnEntry(status:Int, type:Int):Dynamic {
		return {
			curblood: 50,
			income: 0,
			isfarm: 1,
			isqz: 0,
			leftraise: 0,
			restleft: 300,
			price: 10000,
			status: status,
			totalblood: 50,
			type: type
		};
	}

	// drop 行：beast_info.php:90（id/num/time/type，type 恒 9）
	static function dropEntry(id:Int, num:Int):Dynamic {
		return {id: id, num: num, time: 1500, type: 9};
	}

	static function payload():Dynamic {
		return {
			info: [infoEntry(1, 1), infoEntry(2, 3)],
			// `return` 是 Haxe 关键字——Reflect 通道写字段（ParserBeast.as:18
			// 原文 param1["return"] 的消费键就是它）
			"return": [returnEntry(3, 1)],
			drop: [dropEntry(1, 2)]
		};
	}

	// ParserBeast.as:14-21：parse 三段分派——param1["info"]→info.parse、
	// param1["return"]→bReturn.parse、param1["drop"]→drop.parse；返回
	// BeastBase，三段各是原文类型
	public function test_parse_assembles_beastbase_three_segments() {
		var parser = new ParserBeast();
		var p = payload();
		var base:BeastBase = cast parser.parse(p);
		Assert.notNull(base, "parse 返回 BeastBase");
		// 三段各自是原文子类类型——abstract 无运行时身份（BeastInfo.hx
		// 类头 PORT-NOTE），编译期类型断言即类型钉板，行为契约在下面钉
		var info:BeastInfo = base.info;
		var bret:BeastReturn = base.bReturn;
		var drop:CrystalDrop = base.drop;
		// parse 逐项入列（BeastInfo.as:11-18 for-each push）
		Assert.equals(2, info.length, "info 两行");
		Assert.equals(1, bret.length, "return 一行");
		Assert.equals(1, drop.length, "drop 一行");
	}

	// ParserBeast.as:17-19 + BeastInfo.as:11-18：逐项 push 保序——读回的
	// 条目与输入是同一对象（AS3 Object 按引用入列）
	public function test_parse_preserves_order_and_identity() {
		var parser = new ParserBeast();
		var p = payload();
		var infoArr:Array<Dynamic> = Reflect.field(p, "info");
		var retArr:Array<Dynamic> = Reflect.field(p, "return");
		var dropArr:Array<Dynamic> = Reflect.field(p, "drop");
		var base:BeastBase = cast parser.parse(p);
		Assert.isTrue(infoArr[0] == base.info[0], "info[0] 同对象保序");
		Assert.isTrue(infoArr[1] == base.info[1], "info[1] 同对象保序");
		Assert.isTrue(retArr[0] == base.bReturn[0], "return[0] 同对象");
		Assert.isTrue(dropArr[0] == base.drop[0], "drop[0] 同对象");
	}

	// ParserBeast.as:17-19：三段空数组入参——parse 后各段为空列
	// （for-each 零次循环，BeastBase.as:17-19 ctor 的空模型原样）
	public function test_parse_empty_segments_yield_empty_lists() {
		var parser = new ParserBeast();
		var p:Dynamic = {};
		Reflect.setField(p, "info", []);
		Reflect.setField(p, "return", []);
		Reflect.setField(p, "drop", []);
		var base:BeastBase = cast parser.parse(p);
		Assert.equals(0, base.info.length);
		Assert.equals(0, base.bReturn.length);
		Assert.equals(0, base.drop.length);
	}

	// BeastInfo.as:11-18：parse 逐项 push——重复调 parse 在同一实例上
	// 追加（AS3 Array.push 语义，无清空）
	public function test_beastinfo_parse_appends_without_clearing() {
		var info = new BeastInfo();
		info.parse([infoEntry(1, 1)]);
		info.parse([infoEntry(2, 3), infoEntry(3, 4)]);
		Assert.equals(3, info.length, "两次 parse 追加不清空");
	}

	// BeastReturn.as:11-18 / CrystalDrop.as:11-18：同款逐项入列契约
	// （三子类逐字同构——出处行号各自文件同位）
	public function test_beastreturn_and_crystaldrop_parse_itemwise() {
		var ret = new BeastReturn();
		ret.parse([returnEntry(1, 1), returnEntry(3, 2)]);
		Assert.equals(2, ret.length);
		var drop = new CrystalDrop();
		drop.parse([dropEntry(5, 1)]);
		Assert.equals(1, drop.length);
	}

	// ParserBeast.as:23-26：msgName 恒 "ParserBeast"
	public function test_msgname_is_parserbeast() {
		Assert.equals("ParserBeast", new ParserBeast().msgName);
	}

	// BeastBase.as:14-20：ctor 三段各 new 一个空模型（本条对 stub 即绿——
	// 声明形状钉板：三段非空且类型正确、长度 0）
	public function test_beastbase_ctor_news_three_empty_segments() {
		var base = new BeastBase();
		// 三段各 new 空模型——abstract 无运行时身份，编译期类型即类型钉板
		var info:BeastInfo = base.info;
		var bret:BeastReturn = base.bReturn;
		var drop:CrystalDrop = base.drop;
		Assert.equals(0, info.length);
		Assert.equals(0, bret.length);
		Assert.equals(0, drop.length);
	}
}
