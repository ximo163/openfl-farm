package shim;

import openfl.utils.ByteArray;
import shim.IconCache.IconCachePlan;
import support.AsciiBytes;
import utest.Assert;

/**
 * shim.IconCache（// issue #384：永续静态图标缓存核）的纯逻辑契约。
 * write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：商店静态图「首取后落本地、续开秒出」的缓存判定/记账核
 * （原版靠浏览器 HTTP 缓存层兜重复取回，android/cpp 无此层——本单在仓内
 * 补等价物）。存储经注入面 IconCacheStorage（本测试喂内存假件，真机
 * files/icon-cache/ 文件实现归 implement）；网络取回不在本类——在途状态
 * 用 beginLoad/completeFetch/failFetch 三口建模，无真网络、无显示对象、
 * 不读真实时间、无随机无 sleep（纯逻辑纪律）。
 *
 * 测试即 issue 完成标准 1 的六面 + 完成标准 2 的可对比钉：
 *  命中（同会话+跨重启持久命中，内容逐字节一致）/ 未命中（首发处置+
 * 落盘懒+键面）/ 在途合并（一发网络多方交付）/ 逐出（LRU、命中刷新
 * 使用序、使用序跨重启不漂）/ 版本清（版本键换代即全清、首启不请 clear）
 * / 广告族不缓存（服务器下发旋转图恒 Bypass，误路由 completeFetch 也不
 * 落盘）。另钉两个防御面（脱钩 completeFetch 静默忽略、容量 0 退化但
 * 定义良好）。
 *
 * 夹具与期望值的出处规则：
 *  - 族表三真机族枚举自 legacy 配置面，URL 夹具逐条带行号出处（见常量
 *    注释）：vipseeds 背景族 // legacy/deploy/QFarmFlash/source/core/
 *    source/xml/mod/nc_addon.php:275/277/281（secondList 原文，getSecondUrl
 *    原样返回——Settings.hx:152-168，vipseeds 路径不含 appimg. 故
 *    replaceAppImg 不动它）；作物种子图标 // nc_data.php:2333（<asset
 *    id="2447" src="$url/module/ui/allcrops/Crop_100_Seed.swf"/>）+ GetCropID
 *    .hx:143 的 ?domain=<前缀>.appimg 后缀形态；鱼苗图标 // nc_data.php:5937
 *    （asset id="8695"）。广告/活动族（不缓存面）：AdvertisementItem.hx:43-47
 *    的 _img 由服务器下发、会轮换（view_fcg），无 legacy 固定字面量——
 *    夹具取同族 gtimg 外链活动图形态（// nc_addon.php:121 monthEnd
 *    shareImg 值）。
 *  - keyFor 的三个 sha1 期望值（裁决登记 #1：键＝URL 原文 sha1）经
 *    haxe.crypto.Sha1（eval 实测）与 Python hashlib 双方核对同值——选型
 *    与期望值标 // issue #384。
 *  - 内容字节是合成串（真图片/真 swf 内容不入库，测试只钉通道逐字节
 *    一致性），经 AsciiBytes.of 逐 writeByte 建（eval 上 writeUTFBytes
 *    写零——test/support/AsciiBytes.hx 的坑）。
 *  - 版本键 "v1"/"v2"、?domain= 前缀 "qplus"（Settings agent 值先例
 *    Settings.hx:123）、绝对形态规则夹具域名同为合成选值——标
 *    // issue #384（真机值由 wiring 运行时定）。
 *
 * 归 implement、不进单测的面：ExtLoader.load 的 android/sys 接线（#if 门
 * 排除 eval——eval 上 #if sys 为真，DiagLog.hx 同坑；html5/eval 零改动）、
 * files/icon-cache/ 文件存储实现（原子写 temp+rename）、shared 单例与族表
 * 登记调用、命中路径走 loadBytes 的原 COMPLETE 语义、真机验收（二次进店
 * 秒出/飞行模式/ls files/icon-cache/ 非空——issue 验收 3，所有者侧，本
 * 容器无真机）。选型裁决登记（sha1 键/前缀锚定/LRU/每交付一份拷贝/清单
 * 保序）见 src/shim/IconCache.hx 类头。
 */
class IconCacheTest {
	public function new() {}

	// —— 夹具（URL 出处逐条见注释；内容/版本键合成值标 // issue #384）——

	// // legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_addon.php:275
	// {"id":"VipSeedTabBg", "src":"module/ui/vipseeds/VipSeedTabBg.jpg"}（secondList 原文）
	static inline var VIP_TAB_BG:String = "module/ui/vipseeds/VipSeedTabBg.jpg";

	// // nc_addon.php:277 {"id":"VipSeedBuyBg", "src":"module/ui/vipseeds/VipSeedBuyBg.jpg"}
	static inline var VIP_BUY_BG:String = "module/ui/vipseeds/VipSeedBuyBg.jpg";

	// // nc_data.php:2333 <asset id="2447" src="$url/module/ui/allcrops/Crop_100_Seed.swf"/>
	// 的路径段 + // GetCropID.hx:140-144 的 ?domain=<前缀>.appimg 后缀形态
	//（前缀具体值运行时 flashvars 下发；测试取 "qplus"——Settings.hx:123
	// agent 值先例，合成选值 // issue #384）
	static inline var CROP_SEED:String = "module/ui/allcrops/Crop_100_Seed.swf?domain=qplus.appimg";

	// // nc_data.php:5937 <asset id="8695" src="$url/module/ui/farm/fish/fish_seed_01.swf"/>
	static inline var FISH_SEED:String = "module/ui/farm/fish/fish_seed_01.swf";

	// 广告/活动族（不缓存面）：// src/module/shop/widgets/AdvertisementItem.hx:43-47
	// _loc3_.load(_loc2_._img)——URL 服务器下发、会轮换（view_fcg），无 legacy
	// 固定字面量；取同族 gtimg 外链活动图形态 // nc_addon.php:121 monthEnd shareImg
	static inline var ROTATING_AD:String = "http://qzonestyle.gtimg.cn/qzone/sns/pics/2012/2012040631.jpg";

	// 合成内容串（真图片内容不入库——通道逐字节一致性钉得住即可）：A/B/C 各对应
	// VIP_TAB_BG/VIP_BUY_BG/FISH_SEED // issue #384
	static inline var CONTENT_A:String = "jpg-bytes-VipSeedTabBg";
	static inline var CONTENT_B:String = "jpg-bytes-VipSeedBuyBg";
	static inline var CONTENT_C:String = "swf-bytes-fish_seed_01";

	/** 真机族表（wiring 同款枚举面——每族带「为什么敢永续」理由，issue #384 原文）。 */
	static function registerConfigFamilies(c:IconCache):Void {
		c.registerCachedFamily("module/ui/vipseeds/",
			"VIP 种子页背景/页签/按钮静态图（nc_addon.php:275/277/279/281 secondList）——永续判定 issue #384");
		c.registerCachedFamily("module/ui/allcrops/",
			"作物种子图标 swf（nc_data.php:2333 起 assets，GetCropID.hx:123-146 消费面）——永续判定 issue #384");
		c.registerCachedFamily("module/ui/farm/fish/",
			"鱼苗图标 swf（nc_data.php:5937 起 assets，GetCropID.getFishUrl 消费面）——永续判定 issue #384");
	}

	/** 新核+登记三族（族表不持久化——每次构造重登记，wiring 同款）。 */
	static function makeCache(rec:RecordingStorage, capacity:Int, versionKey:String):IconCache {
		var c = new IconCache(rec, capacity, versionKey);
		registerConfigFamilies(c);
		return c;
	}

	static function noopJoin():Null<ByteArray>->Void {
		return function(b:Null<ByteArray>):Void {};
	}

	static function isHit(p:IconCachePlan):Bool {
		return switch (p) { case IconCacheHit(_): true; default: false; };
	}

	static function isFetch(p:IconCachePlan):Bool {
		return switch (p) { case IconCacheFetch: true; default: false; };
	}

	static function isJoin(p:IconCachePlan):Bool {
		return switch (p) { case IconCacheJoin: true; default: false; };
	}

	static function isBypass(p:IconCachePlan):Bool {
		return switch (p) { case IconCacheBypass: true; default: false; };
	}

	/** Hit 态的 bytes 载荷；非 Hit 态回 null。 */
	static function hitBytes(p:IconCachePlan):Null<ByteArray> {
		return switch (p) { case IconCacheHit(b): b; default: null; };
	}

	/** Hit 态内容 hex；非 Hit 态回 ""（对期望 hex 的 equals 即红）。 */
	static function hitHex(p:IconCachePlan):String {
		return switch (p) { case IconCacheHit(b): hexOf(b); default: ""; };
	}

	/** 逐字节十六进制串（JPGEncoderTest.hexOf 同款——StringTools.hex 逐字节、与 position 无关）。 */
	static function hexOf(ba:ByteArray):String {
		var buf = new StringBuf();
		for (i in 0...ba.length) {
			buf.add(StringTools.hex(ba[i], 2).toLowerCase());
		}
		return buf.toString();
	}

	// —— 键面（裁决登记 #1）——

	public function test_keyFor_isSha1OfUrlAsGiven() {
		var c = new IconCache(new RecordingStorage(), 4, "v1");
		// 期望值＝URL 原文的 sha1，haxe.crypto.Sha1（eval 实测）与 Python
		// hashlib 双方核对同值（// issue #384）。CROP_SEED 行连查询串入键
		// 一并钉死：键不是「去 ?domain= 形态」的 sha1（不做 URL 规范化）。
		var cases:Array<{url:String, key:String}> = [
			{url: VIP_TAB_BG, key: "5dcc290f352d3c959d440c46b94586b4e7ff7060"},
			{url: CROP_SEED, key: "6d6394a26fc4ca8fea71bfba31bd4e4013d74132"},
			{url: FISH_SEED, key: "eace0ff96d5cce40907d67045185f2ed6c85dc7c"},
		];
		for (row in cases) {
			Assert.equals(row.key, c.keyFor(row.url));
		}
	}

	// —— 族表/策略面（裁决登记 #4：前缀锚定）——

	public function test_policyTable_prefixAnchoredAndFamiliesReported() {
		var c = makeCache(new RecordingStorage(), 4, "v1");
		// 已登记族命中（nc_addon.php:281 的第四张 vipseeds 图也归族）
		Assert.isTrue(c.isCacheable(VIP_TAB_BG));
		Assert.isTrue(c.isCacheable("module/ui/vipseeds/VipSeedButtonNonVip.png"));
		Assert.isTrue(c.isCacheable(CROP_SEED));
		Assert.isTrue(c.isCacheable(FISH_SEED));
		// 未登记 URL 不进面：广告/活动图（服务器下发旋转族）
		Assert.isFalse(c.isCacheable(ROTATING_AD));
		// 前缀锚定：片段落在中段不算命中（indexOf 宽面会让旋转图被误永续）
		Assert.isFalse(c.isCacheable("http://evil.example/p/module/ui/vipseeds/x.jpg"));
		// 同形登记可用：wiring 喂绝对 URL 形态时按同形登记前缀（// issue #384
		// 规则夹具——合成域名）
		c.registerCachedFamily("http://qplus.appimg.cn/module/ui/vipseeds/",
			"同形绝对前缀登记面（issue #384 规则钉夹具）");
		Assert.isTrue(c.isCacheable("http://qplus.appimg.cn/module/ui/vipseeds/VipSeedTabBg.jpg"));
		// 族表回报：登记序+理由保留（真机排障面——一族一行讲清为什么敢永续）
		var fams = c.cachedFamilies();
		Assert.equals(4, fams.length);
		Assert.equals("module/ui/vipseeds/", fams[0].urlPrefix);
		Assert.equals("module/ui/allcrops/", fams[1].urlPrefix);
		Assert.equals("module/ui/farm/fish/", fams[2].urlPrefix);
		Assert.equals("http://qplus.appimg.cn/module/ui/vipseeds/", fams[3].urlPrefix);
		for (f in fams) {
			Assert.isTrue(f.reason != null && f.reason.length > 0);
		}
	}

	// —— 未命中面（miss：首发处置+落盘懒+键面）——

	public function test_miss_firstFetchIsLazyStore_keyIsSha1() {
		var rec = new RecordingStorage();
		var c = new IconCache(rec, 4, "v1");
		// 首启对账（readManifest=null）：不清盘——无谓 clear
		Assert.equals(0, rec.clears);
		registerConfigFamilies(c);
		// 未命中＝首发处置；落盘懒（取回完成前零写）
		Assert.isTrue(isFetch(c.beginLoad(VIP_TAB_BG, noopJoin())));
		Assert.equals(0, rec.writes.length);
		var content = AsciiBytes.of(CONTENT_A);
		c.completeFetch(VIP_TAB_BG, content);
		// 落盘键＝URL 的 sha1（键面钉在 storage 调用上）、内容逐字节一致
		Assert.equals(1, rec.writes.length);
		Assert.equals("5dcc290f352d3c959d440c46b94586b4e7ff7060", rec.writes[0].key);
		Assert.equals(hexOf(content), hexOf(rec.writes[0].bytes));
		// 落盘后同会话命中
		Assert.equals(hexOf(content), hitHex(c.beginLoad(VIP_TAB_BG, noopJoin())));
	}

	// —— 命中面（hit：同会话逐字节一致+每交付独立拷贝；Hit 永不回调）——

	public function test_hit_sameSession_byteIdentical_perDeliveryCopy() {
		var rec = new RecordingStorage();
		var c = makeCache(rec, 4, "v1");
		var content = AsciiBytes.of(CONTENT_A);
		var contentHex = hexOf(content);
		c.beginLoad(VIP_TAB_BG, noopJoin());
		c.completeFetch(VIP_TAB_BG, content);
		var fired = new DeliveryLog();
		var got:Null<ByteArray> = hitBytes(c.beginLoad(VIP_TAB_BG, fired.cb));
		if (got == null) {
			Assert.fail("expected IconCacheHit, got non-hit plan");
			return;
		}
		// Hit 态永不回调（回调只在 Join 结算时——类头契约）
		Assert.equals(0, fired.delivered.length + fired.nulls);
		Assert.equals(content.length, got.length);
		// issue 完成标准 2 的可对比测试钉：命中内容与网络取回逐字节一致
		Assert.equals(contentHex, hexOf(got));
		// 每次交付独立拷贝（裁决登记 #5）：在交付上消费不污染存储内件
		//（期望 hex 先取后写——若实现把存储内件本体交出，这写会连带改掉
		// content 本身，下一行即红）
		got.writeByte(0);
		Assert.equals(contentHex, hitHex(c.beginLoad(VIP_TAB_BG, noopJoin())));
	}

	// —— 命中面·持久（issue 现象的修复面：二次启动秒出）——

	public function test_hit_acrossRestart_persistentAndNoClear() {
		var rec = new RecordingStorage();
		var c1 = makeCache(rec, 4, "v1");
		var content = AsciiBytes.of("swf-bytes-Crop_100_Seed");
		c1.beginLoad(CROP_SEED, noopJoin());
		c1.completeFetch(CROP_SEED, content);
		// 重启：同存储同版本的新实例（族表每次构造重登记——表不持久化）
		var c2 = makeCache(rec, 4, "v1");
		Assert.equals(0, rec.clears);
		Assert.equals(hexOf(content), hitHex(c2.beginLoad(CROP_SEED, noopJoin())));
		Assert.equals(0, rec.clears);
	}

	// —— 在途合并面（issue「同 URL 并发在途合并：一发网络、多方交付」）——

	public function test_inflightJoin_oneFetchMultiDispatch() {
		var rec = new RecordingStorage();
		var c = makeCache(rec, 4, "v1");
		var content = AsciiBytes.of(CONTENT_C);
		var contentHex = hexOf(content);
		var fetcher = new DeliveryLog();
		var joiner1 = new DeliveryLog();
		var joiner2 = new DeliveryLog();
		var order:Array<String> = [];
		Assert.isTrue(isFetch(c.beginLoad(FISH_SEED, fetcher.cb)));
		// 同 URL 再来两张票：不发第二张网络票（Join），登记序 j1→j2
		Assert.isTrue(isJoin(c.beginLoad(FISH_SEED, function(b:Null<ByteArray>) {
			order.push("j1");
			joiner1.cb(b);
		})));
		Assert.isTrue(isJoin(c.beginLoad(FISH_SEED, function(b:Null<ByteArray>) {
			order.push("j2");
			joiner2.cb(b);
		})));
		Assert.equals(0, rec.writes.length);
		c.completeFetch(FISH_SEED, content);
		// 一发交付多方：两并入者各拿到逐字节一致内容，登记序回调
		Assert.equals(0, fetcher.delivered.length + fetcher.nulls);
		Assert.equals(1, joiner1.delivered.length);
		Assert.equals(1, joiner2.delivered.length);
		Assert.equals("j1,j2", order.join(","));
		Assert.equals(contentHex, hexOf(joiner1.delivered[0]));
		Assert.equals(contentHex, hexOf(joiner2.delivered[0]));
		// 每次交付独立拷贝：在一个交付上消费不影响另一交付
		//（期望 hex 先取后写——若实现把同一份实例交多方，这写会连带改掉
		// content 与另一交付，下一行即红）
		joiner1.delivered[0].writeByte(0);
		Assert.equals(contentHex, hexOf(joiner2.delivered[0]));
		// 结算后新来者不再并入：走存储命中
		Assert.equals(contentHex, hitHex(c.beginLoad(FISH_SEED, noopJoin())));
	}

	// —— 在途失败面（failFetch：交 null、清在途、可重试；脱钩静默）——

	public function test_inflightFail_dispatchesNullAndAllowsRetry() {
		var rec = new RecordingStorage();
		var c = makeCache(rec, 4, "v1");
		c.beginLoad(VIP_BUY_BG, noopJoin());
		var log = new DeliveryLog();
		Assert.isTrue(isJoin(c.beginLoad(VIP_BUY_BG, log.cb)));
		c.failFetch(VIP_BUY_BG);
		// 失败交 null（防御面：不炸）、不落盘
		Assert.equals(1, log.nulls);
		Assert.equals(0, log.delivered.length);
		Assert.equals(0, rec.writes.length);
		// 在途清空＝可重试：下一次 beginLoad 重新首发
		Assert.isTrue(isFetch(c.beginLoad(VIP_BUY_BG, noopJoin())));
		// 新一轮照常并入+交付
		var log2 = new DeliveryLog();
		Assert.isTrue(isJoin(c.beginLoad(VIP_BUY_BG, log2.cb)));
		var content = AsciiBytes.of(CONTENT_B);
		c.completeFetch(VIP_BUY_BG, content);
		Assert.equals(1, log2.delivered.length);
		Assert.equals(hexOf(content), hexOf(log2.delivered[0]));
		// 脱钩 failFetch（已结账、无在途）静默忽略：不炸、不再回调、不吞状态
		var log3 = new DeliveryLog();
		Assert.isTrue(isHit(c.beginLoad(VIP_BUY_BG, log3.cb)));
		c.failFetch(VIP_BUY_BG);
		Assert.equals(0, log3.delivered.length + log3.nulls);
		Assert.isTrue(isHit(c.beginLoad(VIP_BUY_BG, noopJoin())));
	}

	// —— 逐出面（裁决登记 #2：LRU，满容先逐再写）——

	public function test_eviction_lruAtCapacity_removesVictimBeforeWrite() {
		var rec = new RecordingStorage();
		var c = makeCache(rec, 2, "v1");
		// A、B 先落盘（A 是最久未用）
		Assert.isTrue(isFetch(c.beginLoad(VIP_TAB_BG, noopJoin())));
		c.completeFetch(VIP_TAB_BG, AsciiBytes.of(CONTENT_A));
		Assert.isTrue(isFetch(c.beginLoad(VIP_BUY_BG, noopJoin())));
		c.completeFetch(VIP_BUY_BG, AsciiBytes.of(CONTENT_B));
		Assert.equals(2, rec.writes.length);
		Assert.equals(0, rec.removes.length);
		// C 入场：满容 → LRU=A 被逐，且 remove 在新 write 之前（ops 序钉）
		c.beginLoad(FISH_SEED, noopJoin());
		c.completeFetch(FISH_SEED, AsciiBytes.of(CONTENT_C));
		Assert.equals(1, rec.removes.length);
		Assert.equals(c.keyFor(VIP_TAB_BG), rec.removes[0]);
		Assert.isTrue(rec.ops.indexOf("remove:" + c.keyFor(VIP_TAB_BG)) < rec.ops.indexOf("write:" + c.keyFor(FISH_SEED)));
		// 逐出者再查＝miss，幸存者＝hit
		Assert.isTrue(isFetch(c.beginLoad(VIP_TAB_BG, noopJoin())));
		Assert.isTrue(isHit(c.beginLoad(VIP_BUY_BG, noopJoin())));
		Assert.isTrue(isHit(c.beginLoad(FISH_SEED, noopJoin())));
	}

	public function test_eviction_hitRefreshesRecency() {
		var rec = new RecordingStorage();
		var c = makeCache(rec, 2, "v1");
		c.beginLoad(VIP_TAB_BG, noopJoin());
		c.completeFetch(VIP_TAB_BG, AsciiBytes.of(CONTENT_A));
		c.beginLoad(VIP_BUY_BG, noopJoin());
		c.completeFetch(VIP_BUY_BG, AsciiBytes.of(CONTENT_B));
		// 命中也是一次使用：A 刚被用过，LRU 变成 B
		Assert.isTrue(isHit(c.beginLoad(VIP_TAB_BG, noopJoin())));
		c.beginLoad(FISH_SEED, noopJoin());
		c.completeFetch(FISH_SEED, AsciiBytes.of(CONTENT_C));
		Assert.equals(1, rec.removes.length);
		Assert.equals(c.keyFor(VIP_BUY_BG), rec.removes[0]);
		Assert.isTrue(isHit(c.beginLoad(VIP_TAB_BG, noopJoin())));
		Assert.isTrue(isFetch(c.beginLoad(VIP_BUY_BG, noopJoin())));
	}

	// —— 逐出面·持久（裁决登记 #6：使用序进清单，跨重启不漂）——

	public function test_eviction_orderSurvivesRestart() {
		var rec = new RecordingStorage();
		var c1 = makeCache(rec, 2, "v1");
		c1.beginLoad(VIP_TAB_BG, noopJoin());
		c1.completeFetch(VIP_TAB_BG, AsciiBytes.of(CONTENT_A));
		c1.beginLoad(VIP_BUY_BG, noopJoin());
		c1.completeFetch(VIP_BUY_BG, AsciiBytes.of(CONTENT_B));
		Assert.isTrue(isHit(c1.beginLoad(VIP_TAB_BG, noopJoin())));
		// 重启后逐的还是 B（A 的命中被清单记住）：使用序不漂
		var c2 = makeCache(rec, 2, "v1");
		c2.beginLoad(FISH_SEED, noopJoin());
		c2.completeFetch(FISH_SEED, AsciiBytes.of(CONTENT_C));
		Assert.equals(1, rec.removes.length);
		Assert.equals(c2.keyFor(VIP_BUY_BG), rec.removes[0]);
		Assert.isTrue(isHit(c2.beginLoad(VIP_TAB_BG, noopJoin())));
	}

	// —— 版本清面（issue「bump 版本键＝全清」）——

	public function test_versionBump_clearsStorage() {
		var rec = new RecordingStorage();
		var c1 = makeCache(rec, 4, "v1");
		c1.beginLoad(CROP_SEED, noopJoin());
		c1.completeFetch(CROP_SEED, AsciiBytes.of("swf-bytes-Crop_100_Seed"));
		Assert.notNull(rec.files.get(c1.keyFor(CROP_SEED)));
		Assert.equals(0, rec.clears);
		// 版本键换代：构造即对账 → 全清（清旧内容也清旧清单）
		var c2 = new IconCache(rec, 4, "v2");
		Assert.equals(1, rec.clears);
		Assert.isNull(rec.files.get(c1.keyFor(CROP_SEED)));
		// 清后同 URL＝miss（旧内容不再命中），且全清本身零新写
		registerConfigFamilies(c2);
		Assert.isTrue(isFetch(c2.beginLoad(CROP_SEED, noopJoin())));
		Assert.equals(1, rec.writes.length);
	}

	// —— 广告族不缓存面（issue「广告/活动图排除」）——

	public function test_adFamily_bypass_neverCached() {
		var rec = new RecordingStorage();
		var c = makeCache(rec, 4, "v1");
		// 旋转族恒 Bypass：缓存面零参与（连存储都不读）
		Assert.isTrue(isBypass(c.beginLoad(ROTATING_AD, noopJoin())));
		Assert.equals(0, rec.reads.length);
		Assert.equals(0, rec.writes.length);
		Assert.isFalse(c.isCacheable(ROTATING_AD));
		// 防御位：接线误路由 completeFetch 也不落盘（「不缓存」钉在存储闸，
		// 不只钉在加载闸）
		c.completeFetch(ROTATING_AD, AsciiBytes.of("ad-bytes-rotating"));
		Assert.equals(0, rec.writes.length);
		Assert.equals(0, rec.removes.length);
		Assert.equals(0, rec.clears);
		// 恒不缓存：第二次照旧 Bypass
		Assert.isTrue(isBypass(c.beginLoad(ROTATING_AD, noopJoin())));
	}

	// —— 防御面：脱钩 completeFetch（无在途）静默忽略 ——

	public function test_strayCompleteFetch_ignored() {
		var rec = new RecordingStorage();
		var c = makeCache(rec, 4, "v1");
		// 未 beginLoad 直结账（族内 URL 也拒——beginLoad 是唯一入票口）
		c.completeFetch(VIP_TAB_BG, AsciiBytes.of(CONTENT_A));
		Assert.equals(0, rec.writes.length);
		Assert.equals(0, rec.removes.length);
		Assert.isTrue(isFetch(c.beginLoad(VIP_TAB_BG, noopJoin())));
	}

	// —— 防御面：容量 0 退化但定义良好 ——

	public function test_capacityZero_storesNothingButInflightStillDispatches() {
		var rec = new RecordingStorage();
		var c = makeCache(rec, 0, "v1");
		Assert.isTrue(isFetch(c.beginLoad(VIP_TAB_BG, noopJoin())));
		var log = new DeliveryLog();
		Assert.isTrue(isJoin(c.beginLoad(VIP_TAB_BG, log.cb)));
		c.completeFetch(VIP_TAB_BG, AsciiBytes.of(CONTENT_A));
		// 容量 0＝不落盘（退回原版逐次网络），但并入者照拿交付
		//（dispatch 是内存交付，与持久化无关）
		Assert.equals(0, rec.writes.length);
		Assert.equals(1, log.delivered.length);
		Assert.equals(hexOf(AsciiBytes.of(CONTENT_A)), hexOf(log.delivered[0]));
		Assert.isTrue(isFetch(c.beginLoad(VIP_TAB_BG, noopJoin())));
	}
}

/** 结算接收账：成功收 ByteArray（delivered）、失败收 null（nulls 计数）——回调观测面。 */
private class DeliveryLog {
	public var delivered:Array<ByteArray>;
	public var nulls:Int;

	public function new() {
		this.delivered = [];
		this.nulls = 0;
	}

	/** 直喂 beginLoad 的回调形态（Null<ByteArray>->Void，null 经判流收窄）。 */
	public function cb(b:Null<ByteArray>):Void {
		if (b != null) {
			this.delivered.push(b);
		} else {
			this.nulls++;
		}
	}
}

/**
 * 存储注入假件（LandPickAuditModel「存储经注入面」纪律：被测契约只经
 * IconCacheStorage 结构面，不碰真文件系统——真机 files/icon-cache/ 实现
 * 归 implement）。内存账 + 调用序记录：files/reads/writes/removes/clears
 * 是各面的观测值，ops 是跨通道调用序（「remove 在 write 前」的钉），
 * manifest 是 readManifest 的回货源（首启 null；clear 连清单一起清——
 * typedef 契约）。清单串只记账不解析——格式是 IconCache 内部约定非契约。
 */
private class RecordingStorage {
	/** 内容账：key → bytes（read 的回货源）。 */
	public var files:Map<String, ByteArray>;
	/** read 调用键序（「Bypass 连存储都不读」的观测面）。 */
	public var reads:Array<String>;
	/** write 调用序（落盘懒/键面/内容面观测）。 */
	public var writes:Array<{key:String, bytes:ByteArray}>;
	/** remove 调用键序（逐出受害者观测——LRU 判据本体）。 */
	public var removes:Array<String>;
	/** clear 调用数（版本对账观测）。 */
	public var clears:Int;
	/** 跨通道调用序（"read:<key>"/"write:<key>"/"remove:<key>"/"clear"…——remove-before-write 的观测面）。 */
	public var ops:Array<String>;
	/** writeManifest 调用串序（只记账——清单格式非契约，不进断言）。 */
	public var manifestWrites:Array<String>;
	/** readManifest 的回货源（可经 writeManifest 预置换代夹具）。 */
	public var manifest:Null<String>;

	public function new() {
		this.files = new Map<String, ByteArray>();
		this.reads = [];
		this.writes = [];
		this.removes = [];
		this.clears = 0;
		this.ops = [];
		this.manifestWrites = [];
		this.manifest = null;
	}

	public function read(key:String):Null<ByteArray> {
		this.reads.push(key);
		this.ops.push("read:" + key);
		return this.files.get(key);
	}

	public function write(key:String, bytes:ByteArray):Void {
		this.writes.push({key: key, bytes: bytes});
		this.ops.push("write:" + key);
		this.files.set(key, bytes);
	}

	public function remove(key:String):Void {
		this.removes.push(key);
		this.ops.push("remove:" + key);
		this.files.remove(key);
	}

	public function clear():Void {
		this.clears++;
		this.ops.push("clear");
		// typedef 契约：全清连清单（此后 readManifest 回 null 直到 writeManifest）
		this.files = new Map<String, ByteArray>();
		this.manifest = null;
	}

	public function readManifest():Null<String> {
		this.ops.push("readManifest");
		return this.manifest;
	}

	public function writeManifest(manifest:String):Void {
		this.manifestWrites.push(manifest);
		this.ops.push("writeManifest");
		this.manifest = manifest;
	}
}
