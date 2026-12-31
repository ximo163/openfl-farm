package shim;

/**
 * shim.ImgUrlBase —— 图片相对地址的后端补全（// issue #460：鱼塘开通弹窗
 * 教程图与花束图等直拉图在 android 上取不到的根修）。规则单源：
 * IconCacheRuntime.resolveForFetch 的补全判式收进本类，IconCacheRuntime 侧
 * 改为委托（原私有拷贝 isRelative/joinCore 即本类下半部）。
 *
 * —— 为什么存在 ——
 * 原版相对 URL 由 Flash 播放器「按 swf 所在 URL 解析」（legacy/manifest.json
 * 对 source/core 的注：swf 里的相对 URL 对应站点 URL /home/qqfarm/core/ 下的
 * 路径，部署关系 build.sh:40 `rsync -a source/core/ www/home/qqfarm/core/`）。
 * html5 上 openfl 由浏览器按页面基址解析，同原版语义——**html5 不变**（issue
 * 原文）。android/cpp 的网络栈是 lime/curl，没有「源」（NativeHTTPRequest 直
 * 把 uri 交 curl，scheme-less 必失败——IconCacheRuntime.hx 类头同款根因）：
 * 相对图址交给裸 `new Loader()` 就永远取不到。本单现象：鱼塘开通弹窗的教程图
 * 配置给的是相对地址 module/ui/fish_tutorial.jpg（nc_addon.php:98），经
 * WaterGrayOpen.onWaterOpened（WaterGrayOpen.hx:65-72，replaceAppImg 不含
 * appimg. 前缀故原样透传——Settings.hx:205-215）交 PostWindow.imgUrl 直拉
 * （PostWindow.as:213 的 new Loader 与 :222 的 load），android 上图不来、
 * 窗口空白且 onEffectEnd 按图幅 0×0 居中导致偏位。
 *
 * —— 规则（单源，不要再写一份）——
 * 补全规则自 shim.IconCacheRuntime.resolveForFetch 提出（原
 * IconCacheRuntime.hx:167-186 + isRelative :189-198 + joinCore :215-221
 * 收进本类）。resolve(base, url) 纯补全（与 AndroidBackend.rebase /
 * SwfUrlBase.resolveCpp 同族但**无 .php 后缀门**——CGI 只认相对 *.php，
 * 图片是 .jpg/.png，判式只查「相对」，IconCacheRuntime.hx:63-66 同款裁决）：
 *  - url 为 null / 空串 / 带 scheme（^[a-zA-Z][a-zA-Z0-9+.-]*:）/ 以 / 或 #
 *    开头 → 原样返回；
 *  - base 为 null / 空串 → 原样透传（不发明地址——IconCacheRuntime.hx:71-72
 *    「其余 sys 目标」同款失效方向）；
 *  - 相对 → <base>/home/qqfarm/core/<url>，base 尾部 / 容忍不产生双斜杠，url
 *    整串照拼（不拆 ? 查询段）。
 *
 * resolveForFetch(url) 平台入口（取回用最终 URL——PostWindow 等图片加载点的
 * 唯一入口；html5 原样返回，绝对地址任何目标都原样）：
 *  - html5：原样（浏览器按页面基址——原版语义等价，issue「html5 不变」）；
 *  - android / **eval**：基址走 AndroidBackend.resolveBase（Settings flashvar
 *    表 farm_backend 覆盖优先、DEFAULT_BASE 兜底——AndroidBackend.hx:46-54）。
 *    eval 镜像 android 生产路径是本单的可观测面：单测经
 *    Settings.loadLocalSettings 注入 farm_backend 即可钉死生产链（
 *    AndroidBackendTest.testRebaseFromSettingsReadsFlashvarStore 先例）；
 *  - linux：QFARM_BASE_URL 优先（SwfUrlBase.envBaseUrl），未设原样透传；
 *  - 其余 sys 目标：原样透传（无基址可裁决——失效方向安全）。
 *
 * —— 消费面（issue「要做什么」节；加载 swf 的不在本单，牧场 src/mc/ 不动）——
 * PostWindow.set_imgUrl 的取址步骤提成 PostWindow.resolveImgUrl 薄委托本类
 * （// PORT-NOTE 落在改动处）；花束图三窗（FlowerCard/FlowerRenderItem/
 * SendFlowerWindow 的 `_ld.load`——flowerPath 是后端原文相对串
 * "module/ui/flower"，cgi_farm_getusercrop.php:38）与验证码图
 * （ValidateCodeWindow——原版 imgrequest.url 本身即相对串，行为等价、不修复
 * 验证码功能）同样经本类。已走 ExtLoader 的不动：ExtLoader.__iconCacheLoad
 * 的取回通道本就是这条规则的消费点（ExtLoader.hx:262）。逐处普查结论写进
 * PR 说明与 handbook/architecture/net.md「基址改写」节。
 */
class ImgUrlBase {
	// 纯补全（判式与拼接语义见类头「规则」节；build.sh:40 部署事实）
	public static function resolve(base:String, url:String):String {
		if (!isRelative(url)) {
			return url;
		}
		if (base == null || base == "") {
			return url;
		}
		return joinCore(base) + url;
	}

	// 平台入口（基址分派见类头；html5 / 绝对地址 / 无基址目标一律原样）
	public static function resolveForFetch(url:String):String {
		if (!isRelative(url)) {
			return url;
		}
		#if html5
		// 浏览器按页面基址解析相对 URL——与原版 Flash 播放器语义等价，不补
		return url;
		#elseif (android || eval)
		// eval 镜像 android 生产路径是本单的可观测面（类头「规则」节；eval 上
		// linux 不定义，haxe 4 eval/interp 实测只有 eval+sys 两个标）
		return joinCore(AndroidBackend.resolveBase(common.Settings.getInstance().allCfgData)) + url;
		#elseif linux
		var envBase:String = SwfUrlBase.envBaseUrl();
		if (envBase != null) {
			return joinCore(envBase) + url;
		}
		return url;
		#else
		// 其余 sys 目标（本地 cpp 调试）：无后端基址可裁决——原样透传，
		// 取回失败按各加载点的失败路径退化（失效方向安全）
		return url;
		#end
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

	/** base 尾部 / 容忍拼接（AndroidBackend.joinCore/SwfUrlBase.joinCore 同一部署事实——build.sh:40 source/core → www/home/qqfarm/core/）；空基址回空串（调用方据此跳过/透传）。public 供同包 sibling IconCacheRuntime 的族表登记复用（Haxe private 是类作用域不是包作用域）；规则单源仍在本类。 */
	public static function joinCore(base:String):String {
		if (base == null || base == "") {
			return "";
		}
		var joined:String = base.charAt(base.length - 1) == "/" ? base : base + "/";
		return joined + "home/qqfarm/core/";
	}
}
