package support;

import sys.io.File;

/**
 * libraries.xml 的进程内缓存解析（issue #526）。
 *
 * 【为什么存在】11 个 *MaterialLibrariesTest 系门类 14 处调用点各自
 * `Xml.parse(File.getContent("libraries.xml")).firstElement()`——libraries.xml
 * 540KB，eval 上 Xml.parse 一次实测 0.64 秒（2026-12-31），全套件重解
 * 14 遍约 9 秒纯浪费。库声明读取形状全仓统一（firstElement().elementsNamed
 * ("library") 迭代），解析结果进程内缓存一份。
 *
 * 【缓存的只读契约】返回的 Xml 根元素是同一实例，调用方只读（迭代/
 * get 属性）——不得 insertChild/remove/set（当前消费方全是只读遍历）。
 * libraries.xml 在测试进程内是只读输入，缓存不失效；文件读不到/解析
 * 失败时与直读直解析同样抛异常（各调用点 try/catch 转失败断言的行为
 * 不变）。
 */
class LibrariesXml {
	static var rootCache:Xml = null;

	/** libraries.xml 的根元素（进程内解析一次，之后零成本）。 */
	public static function root():Xml {
		if (rootCache == null) {
			rootCache = Xml.parse(File.getContent("libraries.xml")).firstElement();
		}
		return rootCache;
	}
}
