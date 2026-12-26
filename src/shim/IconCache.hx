package shim;

import com.adobe.serialization.json.JSON;
import haxe.crypto.Sha1;
import openfl.utils.ByteArray;

/**
 * shim.IconCache —— 永续静态图标缓存核（// issue #384 write-tests 阶段立
 * 契约，implement 原地填实）。本类是纯判定/记账核：不碰显示对象、不发
 * 网络、不读真实时间、不直接碰文件系统——存储经注入面 IconCacheStorage
 * （单测喂假件，真机喂 files/icon-cache/ 的文件实现，DiagLog files/diag/
 * 先例）。网络取回与 ExtLoader 接线归 implement。
 *
 * 为什么存在（issue #384 现象）：所有者真机反馈商店静态图标（种子/道具
 * 图标、页签背景图）每次打开商店都重新走网络——图标姗姗来迟、后端浪费
 * 流量。原版 Flash 跑在浏览器里，静态图的重复取回由浏览器 HTTP 缓存层
 * 兜着（客户端代码零参与）；android/cpp 目标（lime/curl）没有这层，等价
 * 兜底缺失——本类在仓内补这个等价物：首取后落本地，续开秒出。原版
 * ExtLoader 的内嵌 Loader+URLRequest 直连网络是十几个构造点的汇聚口
 * （ShopSeedsPage.hx:349-360 / BuySeedWindow.hx:368-381 /
 * AdvertisementItem.hx:43-47 / AlertWindow.hx:270-278 …），接线在
 * ExtLoader.load 一处收口（LocalSwfLoader.hx 同款「派生改写 load」的
 * 批准模式，翻译类其余不动）。ExtLoader 自带的 _cachePrevImage
 * （ExtLoader.hx:44/:90）只是内存里留上一张图，与本缓存无关。
 *
 * —— 缓存面判据（issue #384 边界）——
 * 只缓存「永续不变」族，族表**不硬编码在本类**：wiring 从配置面枚举后
 * 经 registerCachedFamily 逐族登记（每族带理由——为什么该族敢永续缓存，
 * issue「每个族登记理由」），本类只持表与判式。真机族表（issue 给的
 * 枚举面）：
 *  - module/ui/vipseeds/：VIP 种子页背景/页签/按钮图——
 *    // legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_addon.php:
 *    275/277/279/281（secondList：VipSeedTabBg.jpg / VipSeedBuyBg.jpg /
 *    VipSeedButtonVip.png / VipSeedButtonNonVip.png）。
 *  - module/ui/allcrops/：作物种子图标 swf（Crop_<id>_Seed.swf）——
 *    // nc_data.php:2333 <asset id="2447" src="$url/module/ui/allcrops/
 *    Crop_100_Seed.swf"/> 起；消费面 GetCropID.getSeedUrl（GetCropID.hx:
 *    123-146，:140-144 带 appImgPrefix 时缀 ?domain=<前缀>.appimg）。
 *  - module/ui/farm/fish/：鱼苗图标 swf（fish_seed_*.swf）——
 *    // nc_data.php:5937 <asset id="8695" src="$url/module/ui/farm/fish/
 *    fish_seed_01.swf"/>；消费面 GetCropID.getFishUrl。
 * 广告/活动图**不缓存**：AdvertisementItem.hx:43-47 的 _img 由服务器下发、
 * 会轮换（view_fcg），AlertWindow.hx:270-278 的 picUrl 同为服务器动态
 * URL——两者不进任何已登记族即恒 Bypass。
 *
 * —— 方法面 ——
 *  new(storage, capacity, versionKey)：行为参数面（issue「容量等行为参数
 *   可调」——容量、版本键都从构造注入，不埋常量）。构造即对账清单版本：
 *   readManifest()==null → 全新启用（不清盘，无谓 clear）；==versionKey
 *   → 按清单恢复索引（含使用序，重启不漂）；!=versionKey →
 *   storage.clear() 立即全清（版本键换代＝全清，issue 原文——换版后旧键
 *   全部失效，旧清单与新版本不可混用）。
 *  registerCachedFamily(urlPrefix, reason)：登记永续族。理由随登记保留
 *   （cachedFamilies() 回报登记序+理由——真机排障面：一族一行讲清为什么
 *   敢永续）。
 *  isCacheable(url)：族表判——任一已登记前缀 StringTools.startsWith 命中
 *   即 true（裁决登记 #4：前缀**锚定**匹配，不用 indexOf 宽面——广告
 *   URL 偶含配置段片段的假阳性会让旋转图被永续缓存住；锚定判下未命中
 *   族的 URL 退化为原版直取行为，失效方向安全）。登记前缀须与
 *   beginLoad 收到的 URL **同形**：secondList 族的 getSecondUrl 返回配置
 *   原文相对路径（Settings.hx:152-168；replaceAppImg 只动 appimg. 前缀
 *   Settings.hx:205-215，vipseeds 等路径不含它故原样返回），种子/鱼苗族
 *   带 ?domain=<前缀>.appimg 后缀（GetCropID.hx:140-144）——wiring 按
 *   同形登记目录段前缀（"module/ui/vipseeds/" 这类），勿拿相对段去匹配
 *   绝对 URL（锚定判会漏族＝静默不缓存，失效安全但功能不到）。
 *  keyFor(url)：键＝URL 原文的 sha1 十六进制（裁决登记 #1：haxe.crypto.
 *   Sha1——eval 实测与 Python hashlib 同值；不做 URL 规范化——?domain=
 *   查询串照原文入键，规范化＝持有第二份 URL 语义，违单一裁决面纪律）。
 *  beginLoad(url, onJoinResolved)：三闸序**策略 → 在途 → 存储**，返回
 *   IconCachePlan 四态处置之一：
 *   IconCacheBypass：非永续族（广告/活动图）——缓存面零参与（连 storage
 *    都不读），照原版直取，接线连 completeFetch 都不必调。
 *   IconCacheFetch：你是首发——照原版走网络，成功后 completeFetch(url,
 *    bytes)（bytes＝contentLoaderInfo.bytes 原字节），失败 failFetch(url)。
 *   IconCacheJoin：同 URL 已在途——不发网络，onJoinResolved 在结算时被
 *    调（一发网络、多方交付，issue「同 URL 并发在途合并」）。回调**只在
 *    Join 结算时**被调：completeFetch 交与存储内容逐字节一致的**独立拷贝**
 *    （登记序逐个调）；failFetch 交 null（接线自决回退——在途清空后各自
 *    重走 beginLoad：首个再取 Fetch、其余再并入，收敛不风暴）。
 *    Hit/Fetch/Bypass 永不回调。
 *   IconCacheHit(bytes)：存储已有内容——交**独立拷贝**（裁决登记 #5：每次
 *    交付一份拷贝，调用方消费/位移不污染存储内件——cpp ByteArray position
 *    敏感），同时刷新该键使用序（LRU 的 use 含命中）。
 *  completeFetch(url, bytes)：落盘结账，三重防御位——
 *   1. 非永续族拒收（接线误路由也不落盘：「广告族不缓存」钉在存储闸，
 *      不只钉在加载闸）；
 *   2. 无在途不落盘（beginLoad 是唯一入票口，脱钩 completeFetch＝接线
 *      错，静默忽略不产生半状态）；
 *   3. 落盘前按容量逐出 LRU（storage.remove 在 storage.write 前），写后
 *      清单重落（含使用序，重启可恢复）。
 *  failFetch(url)：清在途、登记序回调 null；无在途的脱钩 failFetch 静默
 *   忽略。失败不落盘——下次 beginLoad 重新 Fetch 可重试（ExtLoader
 *   _autoRetry 的原重试语义在接线层照旧独立生效，不并入本类）。
 *
 * —— 逐出（裁决登记 #2：LRU）——
 * 容量＝已落盘条目数上限（构造参数）；store 与 hit 都刷新使用序；满容先
 * 逐最久未用者再写新条目；在途条目未落盘、不占容量、不受逐出影响
 * （dispatch 是内存交付，与持久化无关——容量 0 下并入者照拿拷贝）；
 * capacity<=0＝什么都不落（退化但定义良好：lookup 永远 miss，接线行为
 * 退回原版逐次网络）。
 *
 * —— 清单（裁决登记 #6）——
 * versionKey+使用序由本类经 storage.readManifest/writeManifest 自写自读
 * （JSON 走 as3corelib 门面 com.adobe.serialization.json.JSON——
 * checks/json-facade-only.sh 纪律，src/ 禁 haxe.Json.parse）。清单格式是
 * 本类内部约定**不进契约**：测试只钉可观测面（跨重启命中、重启后逐出
 * 受害者、换代全清），不解析清单串——implement 保格式自由。
 *
 * —— 归 implement、不进单测的面 ——
 * ExtLoader.load 的 android/sys 接线（#if 门；**eval 上 #if sys 为真**——
 * DiagLog.hx 同坑，门必须排除 eval；html5/eval 零改动，浏览器 HTTP 缓存
 * 已覆盖——issue 边界原文）、files/icon-cache/ 文件存储实现（原子写
 * ＝temp+rename，issue 原文）、shared 单例与启动构造、族表枚举与登记
 * 调用（按类头「同形」原则从配置面构造前缀）、命中路径走 loadBytes 保持
 * 原 COMPLETE 语义逐字节一致（issue 完成标准 2——PROGRESS 不在命中路径
 * 重放：ExtLoader 调用点无人监听 PROGRESS（静态排查核实），瞬时加载的
 * 原生事件面即此形，裁决登记 #3）、真机验收（二次进店秒出 /
 * adb shell run-as … ls files/icon-cache/ 非空 / 飞行模式命中——issue
 * 验收 3，所有者侧，本容器无真机）。
 *
 * —— implement 补记（2026-12-26，实现落地时裁决）——
 * 上文 Fetch 态「bytes＝contentLoaderInfo.bytes 原字节」在 openfl 上**取
 * 不到**：那是 Flash 语义（网络加载完成后 LoaderInfo.bytes 给原始字节）；
 * openfl 9.5.2 的加载链从不写 LoaderInfo.bytes（Loader.hx 全文只赋
 * bytesLoaded/bytesTotal，BitmapDataLoader 内部的 URLLoader.data 不外
 * 露），COMPLETE 时手上只有已解码的 Bitmap——从位图反推不出逐字节一致的
 * 原文。接线因此改为：Fetch 态用 URLLoader(BINARY) 取字节（同一个 URL、
 * 同一条网络路），取回后先 completeFetch 落缓存、再 loadBytes 展示——
 * 展示内容与网络取回逐字节一致（issue 完成标准 2 的「内容逐字节同」由
 * 此钉住），且与命中态同走一条 COMPLETE 链（loadBytes → contentLoaderInfo
 * COMPLETE → __onLoaderCompleteHandler，ExtLoader 侧代码零分叉）。事件
 * 面差异无观察者：调用点无人监听 PROGRESS/OPEN（裁决登记 #3 的静态排查
 * 面 + 实现期复核 ShopSeedsPage/BuySeedWindow/AdvertisementItem/
 * AlertWindow 四构造点均无 addEventListener）。失败重试语义照
 * __onLoaderIOErrorHandler（_autoRetry 次内重取 URLLoader，耗尽后
 * failFetch + 派发 IOErrorEvent）。取数行接 DiagLog.netBegin/netEnd
 * （CAT_NET——issue 验收 4「首开有取图行、二开无」的佐证面），命中另
 * 打 CAT_ASSET debug 行。存储/单例/族表在 IconCacheRuntime（sys-only），
 * 接线四态处置在 ExtLoader.__iconCacheLoad——细节见两处头注。
 */
class IconCache {
	/** 存储注入面（真机 files/icon-cache/ 文件实现 / 单测内存假件）。 */
	private var storage:IconCacheStorage;

	/** 容量＝已落盘条目数上限（构造参数面——issue「容量等行为参数可调」）。 */
	private var capacity:Int;

	/** 清单版本键（换代＝全清的内容更新逃生口，构造参数面）。 */
	private var versionKey:String;

	/** 已登记永续族（登记序——cachedFamilies 按此回报）。 */
	private var families:Array<{urlPrefix:String, reason:String}> = [];

	/** 在途票：URL → 并入回调登记序（一发网络、多方交付）。 */
	private var inFlight:Map<String, Array<Null<ByteArray>->Void>> = new Map();

	/** 已落盘键的使用序（LRU：最久未用在首，逐出受害者＝shift；经清单跨重启不漂——裁决登记 #6）。 */
	private var order:Array<String> = [];

	/** 构造即对账清单版本（readManifest 缺失→全新启用 / 同版→按清单恢复索引 / 换代→storage.clear 全清——类头「方法面」）。 */
	public function new(storage:IconCacheStorage, capacity:Int, versionKey:String):Void {
		this.storage = storage;
		this.capacity = capacity;
		this.versionKey = versionKey;
		var raw:Null<String> = storage.readManifest();
		if (raw == null) {
			// 全新启用：盘上没有旧账，无谓 clear
			return;
		}
		var restored:Null<Array<String>> = restoreOrder(raw);
		if (restored == null) {
			// 换代（或清单不可解析）→ 立即全清（内容键与清单一并清）
			storage.clear();
			return;
		}
		this.order = restored;
	}

	/** 登记永续缓存族：urlPrefix 锚定匹配（StringTools.startsWith，裁决登记 #4）；reason＝该族敢永续的理由（cachedFamilies 回报）。 */
	public function registerCachedFamily(urlPrefix:String, reason:String):Void {
		this.families.push({urlPrefix: urlPrefix, reason: reason});
	}

	/** 族表判：任一已登记前缀锚定命中即 true；广告/活动图不属任何族即 false。 */
	public function isCacheable(url:String):Bool {
		for (family in this.families) {
			if (StringTools.startsWith(url, family.urlPrefix)) {
				return true;
			}
		}
		return false;
	}

	/** 键＝URL 原文 sha1 十六进制（裁决登记 #1：不规范化，?domain= 查询串照原文入键）。 */
	public function keyFor(url:String):String {
		return Sha1.encode(url);
	}

	/** 三闸序（策略→在途→存储）取四态处置；onJoinResolved 只在 Join 结算时被调（completeFetch 交拷贝/failFetch 交 null），其余三态永不回调。 */
	public function beginLoad(url:String, onJoinResolved:Null<ByteArray>->Void):IconCachePlan {
		// 闸 1（策略）：非永续族缓存面零参与——连 storage 都不读
		if (!this.isCacheable(url)) {
			return IconCacheBypass;
		}
		// 闸 2（在途）：同 URL 已在飞——不发第二张网络票，登记序并入
		var waiters:Null<Array<Null<ByteArray>->Void>> = this.inFlight.get(url);
		if (waiters != null) {
			waiters.push(onJoinResolved);
			return IconCacheJoin;
		}
		// 闸 3（存储）：命中即拷贝交付（含使用序刷新）；miss＝首发处置
		var key:String = this.keyFor(url);
		var stored:Null<ByteArray> = this.storage.read(key);
		if (stored != null) {
			touchOrder(key);
			return IconCacheHit(copyOf(stored));
		}
		this.inFlight.set(url, []);
		return IconCacheFetch;
	}

	/** 首发取回成功结账：族内+在途才落盘；满容先逐 LRU（remove 在 write 前）再写，写后清单重落。脱钩调用静默忽略（防御位，类头）。 */
	public function completeFetch(url:String, bytes:ByteArray):Void {
		// 防御位 1：非永续族拒收（「广告族不缓存」钉在存储闸，不只钉在加载闸）
		if (!this.isCacheable(url)) {
			return;
		}
		// 防御位 2：无在途不落盘（beginLoad 是唯一入票口，脱钩 completeFetch＝接线错，静默忽略）
		var waiters:Null<Array<Null<ByteArray>->Void>> = this.inFlight.get(url);
		if (waiters == null) {
			return;
		}
		this.inFlight.remove(url);
		var key:String = this.keyFor(url);
		// 防御位 3（容量闸）：满容先逐最久未用者再写新条目（remove 在 write 前）；
		// capacity<=0＝什么都不落（退化但定义良好，类头「逐出」节）
		if (this.capacity > 0) {
			this.order.remove(key);
			while (this.order.length >= this.capacity) {
				var victim:String = this.order.shift();
				this.storage.remove(victim);
			}
			this.order.push(key);
			this.storage.write(key, copyOf(bytes));
		}
		this.storage.writeManifest(serializeOrder());
		// 交付：登记序逐个调、每份独立拷贝（裁决登记 #5）
		for (callback in waiters) {
			callback(copyOf(bytes));
		}
	}

	/** 取回失败：清在途、登记序回调 null、不落盘；下次 beginLoad 可重试。脱钩调用静默忽略。 */
	public function failFetch(url:String):Void {
		var waiters:Null<Array<Null<ByteArray>->Void>> = this.inFlight.get(url);
		if (waiters == null) {
			return;
		}
		this.inFlight.remove(url);
		for (callback in waiters) {
			callback(null);
		}
	}

	/** 族表回报（登记序）：真机排障面——一族一行讲清为什么敢永续缓存。 */
	public function cachedFamilies():Array<{urlPrefix:String, reason:String}> {
		return this.families.copy();
	}

	// —— 内部：使用序与清单 ——

	/** 刷新使用序（命中也是一次使用）：键挪到最新端 + 清单重落（重启不漂——裁决登记 #6）。 */
	private function touchOrder(key:String):Void {
		this.order.remove(key);
		this.order.push(key);
		this.storage.writeManifest(this.serializeOrder());
	}

	/** 清单序列化（内部格式，不进契约——类头「清单」节）：版本键 + 使用序数组。 */
	private function serializeOrder():String {
		return JSON.encode({v: this.versionKey, u: this.order});
	}

	/** 清单对账：同版→按清单恢复使用序；换代/不可解析→null（调用方据此全清）。 */
	private function restoreOrder(raw:String):Null<Array<String>> {
		var restored:Array<String> = [];
		try {
			var parsed:Dynamic = JSON.decode(raw);
			var version:Dynamic = Reflect.field(parsed, "v");
			if (!Std.isOfType(version, String) || version != this.versionKey) {
				return null;
			}
			var keys:Dynamic = Reflect.field(parsed, "u");
			if (!Std.isOfType(keys, Array)) {
				return null;
			}
			for (entry in cast(keys, Array<Dynamic>)) {
				if (Std.isOfType(entry, String)) {
					restored.push(cast(entry, String));
				}
			}
		} catch (err:Dynamic) {
			// JSON.decode 对坏清单抛异常：与换代同路（不可信即全清）
			return null;
		}
		return restored;
	}

	/** 独立拷贝（裁决登记 #5）：交付/落盘各持一份，调用方消费/位移不污染原体；position 归零（cpp ByteArray position 敏感）。 */
	private static function copyOf(src:ByteArray):ByteArray {
		var out:ByteArray = new ByteArray();
		out.writeBytes(src, 0, src.length);
		out.position = 0;
		return out;
	}
}

/** beginLoad 的四态处置（类头「方法面」）。 */
enum IconCachePlan {
	/** 存储命中：bytes＝与存储内容逐字节一致的独立拷贝（裁决登记 #5）。 */
	IconCacheHit(bytes:ByteArray);
	/** 首发取回：照原版走网络，成功 completeFetch、失败 failFetch。 */
	IconCacheFetch;
	/** 同 URL 在途并入：不发网络，等 onJoinResolved 结算。 */
	IconCacheJoin;
	/** 非永续族（广告/活动图）：缓存面零参与，照原版直取。 */
	IconCacheBypass;
}

/**
 * 存储注入面（issue「存储接口注入，测试用假件」）：真实设备＝
 * files/icon-cache/ 的文件实现（implement 阶段，原子写 temp+rename 由
 * 实现负责）；单测＝内存假件。结构固定、字段式接口（typedef）——
 * 假件以结构子类型直接喂。
 */
typedef IconCacheStorage = {
	/** 键→内容字节；无此键回报 null。 */
	function read(key:String):Null<ByteArray>;
	/** 原子写（temp+rename 由实现负责），同步完成。 */
	function write(key:String, bytes:ByteArray):Void;
	/** 单键删除（逐出面）。 */
	function remove(key:String):Void;
	/** 全清：内容键与清单一并清（此后 readManifest 回报 null 直到 writeManifest）。 */
	function clear():Void;
	/** 清单原文（本类自写自读的内部格式，携带版本键与使用序——类头「清单」节）；无清单（首启）回报 null。 */
	function readManifest():Null<String>;
	/** 清单原子写。 */
	function writeManifest(manifest:String):Void;
}
