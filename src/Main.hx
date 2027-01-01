package;

import openfl.Lib;
import shim.DeviceFontLink;
import shim.DeviceFonts;
import shim.DiagLog;
import shim.FlashVars;
import shim.FrameRateGlue;
import shim.HtmlTextFirstLine;
import shim.PlayerBox;
import shim.SwfUrlBase;

/**
 * 预加载器文档类宿主——原 Flash 播放器对 happyfarm3_v_149.swf 做的事。
 *
 * 原版：nc.htm 用 swfobject 嵌 module/happyfarm3_v_149.swf，播放器实例化
 * SymbolClass id 0 绑定的文档类 FarmLite（legacy/decompiled/
 * happyfarm3_v_149/symbolclass/symbols.csv），宿主页 FlashVars（nc.htm:18-91）
 * 挂在 root 的 loaderInfo 上。
 *
 * openfl：入口类由 Project.xml <app main="Main"/> 固定（受保护），Main 直接
 * 继承移植的 FarmLite 充当文档类——openfl 生成的 DocumentClass 先 addChild
 * 再跑构造器，FarmLite 构造器里 this.stage 可用，与 Flash 文档类语义一致，
 * FarmLite 原文一行不动。flashvar openfl 页面没有，构造前按 nc.htm 渲染注入
 * root 的 loaderInfo（shim.FlashVars，宿主页差异胶水）；构造前还装上
 * shim.SwfUrlBase——播放器「相对 URL 按 swf 所在 URL 解析」的浏览器等价物，
 * 否则相对的 mync.php/xml.php 会落到站点根（旧后端在 /home/qqfarm/core/ 下）。
 *
 * 探针页接口 __openflFarmAdvance/__openflFarmState 随探针页退役（issue #3）；
 * __openflFarmReady 移到主程序第一帧置位（shim.Harness）。
 *
 * 播放器还有第三件事：把盒子钉死、向 OS 要设备字体。FarmLite.as:406 的
 * NO_SCALE 只在固定盒子里是 no-op，Android 全屏 surface 上会拆掉盒子
 * （舞台读数变全屏、UI 散架，#10 真机实证）——super() 之后
 * shim.PlayerBox 重映射视口（铺满全屏，见该文件头）；设备字体由
 * shim.DeviceFonts 以系统 CJK 字体补齐（Android 上 openfl 无逐字形回退，
 * 汉字全空，见该文件头）。第四件事：帧率——Flash 播放器实例的帧率由根
 * swf 文件头（happyfarm3_v_149，24fps）从播放器第 0 帧起管全程，openfl
 * 不消费 swf 头也不消费 Project.xml 的 fps（#111：此前整条链按浏览器
 * 60Hz 跑、帧驱动动画快 2.5 倍）——shim.FrameRateGlue 在根的第一个
 * ENTER_FRAME 把 stage.frameRate 钉回 24，预加载器整段（lite 引导界面
 * 的帧驱动时间轴与它自己的「+N」收获飘字）与 main3 都在 24fps 下走，
 * 见该文件头的注入点论证。
 */
class Main extends FarmLite {
	public function new() {
		// PORT-NOTE: 诊断打点，不改行为（// issue #184）——装在构造最前：
		// FarmLite 构造链（setup/boot 的 CGI 与素材加载）的 trace 与网络行
		// 都要进会话日志，晚了就漏启动现场
		DiagLog.install();
		SwfUrlBase.install();
		DeviceFonts.install();
		// issue #290：纯中文 Verdana 文本按原版宋体行度量排版的帧扫描接线
		//（#if android 内生效，html5/eval 无操作——挂钩点选型见该 shim 头注）
		DeviceFontLink.install();
		// issue #467：HTML 说明文字框光标归零（openfl 给 htmlText 落光标到
		// 文末、排版收尾把 scrollV 滚到光标行——Flash 无此行为；牧草购买窗
		// 少首行即它）。html5 在这里接自带帧扫描（#if html5 内生效）；android
		// 由上面 DeviceFontLink 的同一帧扫描携带调用；eval 空体——接线裁决
		// 见 shim.HtmlTextFirstLine 类头「运行时接线」节
		HtmlTextFirstLine.install();
		FlashVars.inject(@:privateAccess Lib.current.__loaderInfo);
		super();
		PlayerBox.install();
		// issue #461/#533：软键盘 episode 结束后按当前窗口尺寸重算一次视口的
		// 接线（#if android 内生效，html5/桌面空转——判定核/日志行/恢复动作见
		// shim.KeyboardRestoreRuntime 类头；#533 起恢复不碰 window.fullscreen
		// ——曾加的全屏翻转每次都让状态栏露出闪一下，已删，不要加回来）。
		// 必须在 PlayerBox.install 之后：重算（remapToWindow）与 install 同
		// 公式，启动重映射先有基准值。
		shim.KeyboardRestoreRuntime.install(Lib.current.stage);
		// issue #483：视口重算后的 UI 跟随接线（#if android 内生效，html5/
		// 桌面空转）——监听 stage Event.RESIZE（__setLogicalSize 逻辑尺寸真变
		// 了才派发），把没监听 RESIZE 的跟随者（工具栏/背包栏/右上角图标/
		// 弹窗居中/场景拖动范围）各自**现成的**定位公式重跑一遍，公式本体
		// 零改动；已在听的（FriendsView/RefreshButton）自动跟。必须在
		// PlayerBox.install 之后：install 那次 RESIZE 派发时树上还没有任何
		// 跟随者（接线裁决见 shim.ViewportFollowRuntime 类头）。
		shim.ViewportFollowRuntime.install(Lib.current.stage);
		// issue #329：时间轴白光滤镜强度补偿 + 弹窗阴影垫底（均 k=1/无目标
		// 对象时恒等零干预，html5/桌面逐像素不变——接线裁决见两 shim 类头）。
		// #438 起 TimelineGlowRuntime 的展开只服务软件渲染目标：android
		//（定义 openfl_force_gl_cacheasbitmap 的构建）install 是空转——#436
		// 已把带滤镜对象的缓存位图改走 GPU 着色器路，strength 真生效，再
		// 展开 N 遍会叠粗（见 TimelineGlowRuntime 类头「#436/#438 增补」节）。
		// 接线顺序是正确性契约：TimelineGlowRuntime 必须在 CacheHiResRuntime
		// 之前 install——两者 install 时各跑一趟即时 tick，且帧相位上
		// TimelineGlow 用 priority -999 先于 CacheHiRes 的 -1000 派发；
		// 族签名按 census 原值（blur 3）匹配，CacheHiRes 在 android 把 blur
		// 缩放 ×k 后签名永不命中（TimelineGlowRuntime.installGated 注释实锤
		// 链；android 上 glow 侧不启用后，两侧同时活跃的只剩 k=1 的
		// html5/桌面零干预面，序契约由 TimelineGlowRuntimeTest 顺序两用例守）
		shim.TimelineGlowRuntime.install(Lib.current.stage);
		shim.PopUpShadowPadRuntime.install(Lib.current.stage);
		// issue #328：位图缓存按设备分辨率生成（k=1 密度门恒等零干预，
		// html5/桌面行为逐字节不变——接线裁决见 shim.CacheHiRes 类头）
		shim.CacheHiResRuntime.install(Lib.current.stage);
		// issue #442：GPU 路弹窗开关动画改移动已缓存真窗（ADDED 捕获在
		// 窗口进 PopUpLayer 一瞬把 effect 字段从 Move 换成 PopUpRealMove，
		// EffectManager 的派发一字不改；软件路 install 零监听、原版 Move
		// 照走——接线裁决见 shim.PopUpRealMoveRuntime 类头）
		shim.PopUpRealMoveRuntime.install(Lib.current.stage);
		FrameRateGlue.applyAtFirstFrame(this);
	}
}
