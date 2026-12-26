package shim;

#if (sys && !eval)
import openfl.utils.ByteArray;
#end

/**
 * shim.IconCacheRuntime —— IconCache 的真机运行时（// issue #384 的「指定
 * 加载器接线」半边，与 ExtLoader.__iconCacheLoad 配对）。三件事归本类：
 * files/icon-cache/ 文件存储（IconCacheStorage 实现面）、shared 单例构造
 * 与族表登记、缓存族 URL 的解析基址。**整类 sys-only**：eval 上 #if sys
 * 为真（DiagLog.hx 同坑），类体内每个分支都带 `#if (sys && !eval)` 门；
 * html5/eval 编译进的是空壳（所有消费点都在 ExtLoader 的 sys 分支里，
 * 永不实例化）。
 *
 * —— 族表的实证收窄（implement 落地裁决，2026-12-26）——
 * write-tests 钉死的真机族表是三族（test/shim/IconCacheTest.hx
 * registerConfigFamilies：vipseeds/allcrops/farm-fish——测试登记即规格，
 * 前缀与理由同词同序照抄）；**接线落地时的到达面核实**把实际受益面收窄
 * 到 vipseeds 一族：
 *  - allcrops 种子图标与 farm-fish 鱼苗图标在本部署**不经 ExtLoader**：
 *    消费链是 MaterialProxy.setContent → RSLManager.requestClass（
 *    MaterialProxy.hx:124/:169）→ RSLLoader/LocalSwfLoader——URL 对上
 *    module 库后由 Assets.loadLibrary 本地化取根时间轴，**根本不发网络
 *    请求**（LocalSwfLoader.hx 类头；Crop_<id>_Seed.swf/fish_seed_*.swf
 *    已按 assets/legacy-assets.txt + libraries.xml 入库）。ExtLoader 的
 *    全部四个构造点（ShopSeedsPage.hx:349/359、BuySeedWindow.hx:369/380、
 *    AdvertisementItem.hx:43、AlertWindow.hx:270）消费面里没有任何
 *    getSeedUrl/getFishUrl 调用。
 *  - 三族登记**保留**（测试表即规格，宽登记无害——锚定匹配下永不命中的
 *    前缀只是死行）；真正生效的是 vipseeds 一族四图（VIP 种子页背景/
 *    页签/按钮：// legacy/deploy/QFarmFlash/source/core/source/xml/mod/
 *    nc_addon.php:275/277/279/281 secondList 原文相对路径
 *    "module/ui/vipseeds/VipSeedTabBg.jpg" 等，ShopSeedsPage.hx:352/:360
 *    与 BuySeedWindow.hx:372/:381 经 getSecondUrl 原样消费——replaceAppImg
 *    不动它们，Settings.hx:205-215）。issue 现象「每次开商店重新走网络」
 *    的网络面正是这四张图：VipSeedTabBg/VipSeedBuyBg 两张 jpg 每次进店
 *    重新 curl。
 *  - secondList 里其余非 swf 图（pengyouHead.jpg/vipReturnButton.png/
 *    landExtPic.jpg）全仓 src/ 无消费点（2026-12-26 rg 普查为零）——
 *    不入族。
 *  - 广告/活动图**不登记**：AdvertisementItem.hx:43-47 的 _img 服务器下发
 *    会轮换（view_fcg）、AlertWindow.hx:270-278 的 picUrl 同为动态——
 *    不进族即恒 Bypass（issue 完成标准 1「广告族不缓存」面）。
 *
 * —— 同形登记（锚定匹配下的形状对齐）——
 * isCacheable 是**锚定**匹配（裁决登记 #4），登记前缀必须与 beginLoad
 * 收到的 URL 同形。vipseeds 族到达形态是**相对路径**（secondList 原文，
 * 无 $url 替换——nc_addon.php 的 secondList 条目不带 $url 前缀，与
 * nc_data.php 的 assets 不同）——相对前缀 "module/ui/vipseeds/" 直接
 * 命中。绝对形态双登记（`<基址>/home/qqfarm/core/module/ui/vipseeds/`）
 * 是防御冗余：若未来某链路先把相对 URL 绝对化再进 ExtLoader，缓存仍然
 * 命中——失效方向是宽登多占几字节族表内存，无错误面。allcrops/farm-fish
 * 两族同配双形态（保留规格表原义；实际到达面为零，见上节）。
 *
 * —— URL 解析基址（resolveForFetch）——
 * 取回通道 URLLoader(BINARY) 只认**绝对 URL**（lime NativeHTTPRequest 把
 * uri 直交 curl，scheme-less 必失败）。命中族的 URL 分流：
 *  - 绝对（含 scheme://）：原样照发。
 *  - 相对（vipseeds 族形态）：补基 `<后端基址>/home/qqfarm/core/`——与
 *    CGI 的 *.php 改写同一部署事实（build.sh:40 source/core →
 *    www/home/qqfarm/core/；SwfUrlBase.CORE_BASE/AndroidBackend.CORE_PATH
 *    先例，本类 joinCore 是第四份拷贝）。**改写后缀门不同**：CGI 只认
 *    .php，图标是 .jpg/.png——本类判式只查「相对」（无 scheme/不以 /
 *    或 # 开头），族命中已在 beginLoad 闸内滤过（非族相对 URL 到不了
 *    本函数）。
 *  android 基址：AndroidBackend.resolveBase（flashvar farm_backend 覆盖
 *  优先，缺省 DEFAULT_BASE——shared() 懒构于首次图标加载，远在 boot
 *  之后，flashvar 已就位）。linux cpp（// issue #64 冒烟线）：
 *  QFARM_BASE_URL 优先（SwfUrlBase.envBaseUrl——游戏二进制没有「源」）。
 *  其余 sys 目标无基址可裁决：原样透传——取回必失败走 failFetch 不落盘，
 *  退化原版逐次网络（失效方向安全）。
 *
 * —— 存储实现（files/icon-cache/）——
 * 目录：<lime System.applicationStorageDirectory>/icon-cache/（Android 上
 * 即 /data/data/<pkg>/files/icon-cache/——issue 验收 3 的
 * `adb shell run-as … ls files/icon-cache/` 非空钉）。键＝sha1 十六进制
 * 40 字符（天然文件名安全）；清单固定文件名 manifest.json。
 *  - write：temp+rename 原子写（issue 原文）——同目录 `<key>.tmp` 写满
 *    close 后 rename 上 `<key>`；中途死进程留下半截 .tmp，内容键永不见
 *    残缺字节。rename 不覆盖的平台退化先删后挪（非原子窗仅在同键重写
 *    路径——逐出后重取，窗内死进程=键丢=下次重取，失效安全）。
 *  - read：File.exists 判无即 null；有则 getBytes 全量读入（图标 KB 级，
 *    原版图一样整载内存）。
 *  - clear：逐个删内容键与清单——目录本身保留。readManifest 无文件/读
 *    失败即 null（全新启用语义）。
 *  - **任何 I/O 异常就地吞并降级**：缓存面绝不拖死游戏（DiagLog writeLine
 *    同款纪律）——读失败按 miss 退化为原版逐次网络，写失败下次再试。
 *
 * —— 单例与参数（行为参数面，issue「容量等行为参数可调」）——
 * capacity 256 条（全族百级量级留余量；单条 KB 级，256 条 ≈ 数 MB 私有
 * 存储）；versionKey "v1"（换代=全清的逃生口——内容更新时人改这个串
 * 重出 APK）。两值是唯一调整面（issue 授权 wiring 自决，登记在 PR 说明）。
 * shared() 幂等懒构：首次调用建目录+对账清单（IconCache 构造内部），
 * 失败即 null 幂等——ExtLoader 侧 beginLoad 不可达即整体退化原版。
 */
class IconCacheRuntime {
	#if (sys && !eval)
	/** applicationStorageDirectory 下的缓存子目录名（adb 验收路径段——issue 原文 files/icon-cache/）。 */
	public static final CACHE_DIR_NAME:String = "icon-cache";

	/** 清单文件名（sha1 键 40 字符十六进制永不与之撞名）。 */
	public static inline final MANIFEST_FILE:String = "manifest.json";

	/** 容量（已落盘条目数上限——类头「单例与参数」裁决；调整只改这行）。 */
	static inline final DEFAULT_CAPACITY:Int = 256;

	/** 清单版本键（换代＝全清——内容更新逃生口；调整只改这行）。 */
	static inline final DEFAULT_VERSION_KEY:String = "v1";

	/** 单例（懒构幂等；目录不可写等失败形态缓存 null——整体退化原版逐次网络）。 */
	static var instance:Null<IconCache> = null;

	/** 单例解析标记（null 结果也幂等，避免每次 load 重试 I/O）。 */
	static var resolved:Bool = false;

	/**
	 * 单例出口（ExtLoader.__iconCacheLoad 唯一取用处）：首次调用建
	 * files/icon-cache/ 存储 + 对账清单 + 登记族表（与
	 * test/shim/IconCacheTest.hx registerConfigFamilies 同词同序的三族
	 * + 绝对形态双登记——类头「同形登记」节）；不可写/异常即 null 幂等。
	 */
	public static function shared():Null<IconCache> {
		if (resolved) {
			return instance;
		}
		resolved = true;
		try {
			var dir:String = cacheDir();
			if (dir == null) {
				return null;
			}
			sys.FileSystem.createDirectory(dir);
			var fileStore:IconCacheFileStorage = new IconCacheFileStorage(dir);
			var cache:IconCache = new IconCache(fileStore, DEFAULT_CAPACITY, DEFAULT_VERSION_KEY);
			// 相对形态三族（write-tests 规格表原文——nc_addon.php:275/277/279/281 /
			// nc_data.php:2333/:5937 出处逐字见测试登记）
			cache.registerCachedFamily("module/ui/vipseeds/",
				"VIP 种子页背景/页签/按钮静态图（nc_addon.php:275/277/279/281 secondList）——永续判定 issue #384");
			cache.registerCachedFamily("module/ui/allcrops/",
				"作物种子图标 swf（nc_data.php:2333 起 assets，GetCropID.hx:123-146 消费面）——永续判定 issue #384");
			cache.registerCachedFamily("module/ui/farm/fish/",
				"鱼苗图标 swf（nc_data.php:5937 起 assets，GetCropID.getFishUrl 消费面）——永续判定 issue #384");
			// 绝对形态双登记（类头「同形登记」节）：部署基址按 android/linux 冒烟
			// 两路裁决，同一拼接语义（joinCore——build.sh:40 部署事实）
			for (prefix in absolutePrefixesOf()) {
				cache.registerCachedFamily(prefix + "module/ui/vipseeds/",
					"VIP 种子图绝对形态（防御登记：相对改写后若经它路绝对化到达仍命中）——同族双形态登记 issue #384");
				cache.registerCachedFamily(prefix + "module/ui/allcrops/",
					"作物种子图标 swf 绝对形态（后端 $url 替换下发形态，common.php:15-17）——同族双形态登记 issue #384");
				cache.registerCachedFamily(prefix + "module/ui/farm/fish/",
					"鱼苗图标 swf 绝对形态（同上）——同族双形态登记 issue #384");
			}
			instance = cache;
		} catch (e:Dynamic) {
			instance = null;
		}
		return instance;
	}

	/**
	 * 取回用的最终 URL（ExtLoader Fetch 态唯一调用点）：已是绝对的照原样；
	 * 相对的按部署事实补基（android 默认/flashvar 基址，linux 冒烟
	 * QFARM_BASE_URL 优先——类头「URL 解析基址」节）。url 为 null 原样
	 * 透传（上游族闸已滤，防御而已）。
	 */
	public static function resolveForFetch(url:String):String {
		if (url == null) {
			return url;
		}
		if (!isRelative(url)) {
			return url;
		}
		#if linux
		var envBase:String = SwfUrlBase.envBaseUrl();
		if (envBase != null) {
			return joinCore(envBase) + url;
		}
		#end
		#if android
		return joinCore(AndroidBackend.resolveBase(common.Settings.getInstance().allCfgData)) + url;
		#end
		// sys 其余目标（本地 cpp 调试）：无后端基址可裁决——原样透传，
		// 取回失败走 failFetch 不落盘（退化原版，失效方向安全）
		return url;
	}

	/** 相对 URL 判（与 SwfUrlBase.resolve/AndroidBackend.rebase 的「相对」半逐字同款：无 scheme、不以 / 开头、非锚点）。 */
	static function isRelative(url:String):Bool {
		if (url == null || url == "") {
			return false;
		}
		var scheme:EReg = new EReg("^[a-zA-Z][a-zA-Z0-9+.-]*:", "");
		if (scheme.match(url) || url.charAt(0) == "/" || url.charAt(0) == "#") {
			return false;
		}
		return true;
	}

	/** 绝对形态前缀的基址串集合（android/linux 冒烟两路裁决；无基址目标空表——双登记自然缺位）。 */
	static function absolutePrefixesOf():Array<String> {
		var bases:Array<String> = [];
		#if android
		bases.push(joinCore(AndroidBackend.resolveBase(common.Settings.getInstance().allCfgData)));
		#elseif linux
		var envBase:String = SwfUrlBase.envBaseUrl();
		if (envBase != null) {
			bases.push(joinCore(envBase));
		}
		#end
		return bases;
	}

	/** base 尾部 / 容忍拼接（AndroidBackend.joinCore/SwfUrlBase.joinCore 同一部署事实的拷贝——build.sh:40 source/core → www/home/qqfarm/core/）；空基址回空串（调用方据此跳过登记/透传）。 */
	static function joinCore(base:String):String {
		if (base == null || base == "") {
			return "";
		}
		var joined:String = base.charAt(base.length - 1) == "/" ? base : base + "/";
		return joined + "home/qqfarm/core/";
	}

	/** 缓存目录全路径（尾带 /）；applicationStorageDirectory 不可得即 null。 */
	static function cacheDir():String {
		var baseDir:String = null;
		try {
			baseDir = lime.system.System.applicationStorageDirectory;
		} catch (e:Dynamic) {
			return null;
		}
		if (baseDir == null) {
			return null;
		}
		if (!StringTools.endsWith(baseDir, "/")) {
			baseDir += "/";
		}
		return baseDir + CACHE_DIR_NAME + "/";
	}
	#end
}

#if (sys && !eval)
/**
 * files/icon-cache/ 文件存储（IconCacheStorage 注入面的真机实现——单测喂
 * 内存假件不碰它，故不入 test 线）。typedef 是结构类型，本类按字段同名
 * 提供即满足（Haxe 结构子类型——无需 implements，typedef 非接口）。
 * 原子写＝temp+rename（issue 原文）；一切 I/O 异常就地吞并降级（类头
 * 「存储实现」节——缓存面绝不拖死游戏）。
 */
private class IconCacheFileStorage {
	var dir:String;

	public function new(dir:String) {
		this.dir = dir;
	}

	public function read(key:String):Null<ByteArray> {
		try {
			var path:String = this.dir + key;
			if (!sys.FileSystem.exists(path)) {
				return null;
			}
			var bytes:haxe.io.Bytes = sys.io.File.getBytes(path);
			// haxe.io.Bytes → openfl ByteArray：writeBytes 的类型形参在 cpp 上
			// 吃 ByteArray 而非 Bytes——经 ByteArray.fromBytes 显式转（eval
			// 不进本类：sys-only 壳）
			var out:ByteArray = ByteArray.fromBytes(bytes);
			out.position = 0;
			return out;
		} catch (e:Dynamic) {
			return null;
		}
	}

	public function write(key:String, bytes:ByteArray):Void {
		try {
			var tmp:String = this.dir + key + ".tmp";
			var out:sys.io.FileOutput = sys.io.File.write(tmp);
			// FileOutput.writeBytes 吃 haxe.io.Bytes——openfl ByteArray 是
			// Bytes 子类（ByteArrayData extends Bytes），直传即类型兼容
			out.writeBytes(bytes, 0, bytes.length);
			out.flush();
			out.close();
			renameOver(tmp, this.dir + key);
		} catch (e:Dynamic) {}
	}

	public function remove(key:String):Void {
		try {
			var path:String = this.dir + key;
			if (sys.FileSystem.exists(path)) {
				sys.FileSystem.deleteFile(path);
			}
		} catch (e:Dynamic) {}
	}

	public function clear():Void {
		try {
			if (!sys.FileSystem.exists(this.dir)) {
				return;
			}
			for (name in sys.FileSystem.readDirectory(this.dir)) {
				try {
					sys.FileSystem.deleteFile(this.dir + name);
				} catch (e2:Dynamic) {}
			}
		} catch (e:Dynamic) {}
	}

	public function readManifest():Null<String> {
		try {
			var path:String = this.dir + IconCacheRuntime.MANIFEST_FILE;
			if (!sys.FileSystem.exists(path)) {
				return null;
			}
			return sys.io.File.getContent(path);
		} catch (e:Dynamic) {
			return null;
		}
	}

	public function writeManifest(manifest:String):Void {
		try {
			var tmp:String = this.dir + IconCacheRuntime.MANIFEST_FILE + ".tmp";
			var out:sys.io.FileOutput = sys.io.File.write(tmp);
			out.writeString(manifest);
			out.flush();
			out.close();
			renameOver(tmp, this.dir + IconCacheRuntime.MANIFEST_FILE);
		} catch (e:Dynamic) {}
	}

	/** 覆盖式 rename：POSIX rename 原子覆盖（android/linux 基座）；不覆盖的平台退化先删后挪（类头「存储实现」节——非原子窗仅在重写路径，失效安全）。 */
	static function renameOver(tmp:String, target:String):Void {
		try {
			sys.FileSystem.rename(tmp, target);
		} catch (renameErr:Dynamic) {
			try {
				if (sys.FileSystem.exists(target)) {
					sys.FileSystem.deleteFile(target);
				}
				sys.FileSystem.rename(tmp, target);
			} catch (e2:Dynamic) {}
		}
	}
}
#end
