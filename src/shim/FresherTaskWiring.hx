package shim;

import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.SimpleButton;
import openfl.text.TextField;
import openfl.text._internal.TextEngine;

/**
 * task_v_2 库（fresherTask，nc_data.php:39 → module/ui/main/task_v_2.swf）任务
 * 插图符号的文字接线胶水（issue #136；为什么在 shim：Flash 的 HTML 文本解析器
 * 支持 <sbr/> 软换行标签，openfl 9.5.2 的 HTMLParser 不支持——原版行为在
 * openfl 侧没有发生点，属平台差异薄胶水，非新架构）：
 *
 * 1. sbr 软换行重写（根因）：task1..task11 的说明字段（DefineEditText cid
 *    12/16/21/26/31/36/41/45/49/53/56，11 张全带 <sbr />，全库 16 处、仅
 *    task_v_2.swf 命中）的 htmlText 里，Flash 把 <sbr /> 当软换行折行（char#12
 *    的 45 字排成 3 行）；openfl 9.5.2 HTMLParser 只认 <br>（:18 正则
 *    /<br\s*\/?>/gi），:165-277 的 switch 无 sbr 分支——<sbr /> 作为不认识的
 *    开标签仍被 push 进 tagStack（:279-280），其后所有闭合标签因栈顶失配被
 *    :118-124 continue 忽略，openfl 把全文排成一行（14px×45 字 ≈ 630px 溢出
 *    362px 字段宽），视觉上只剩片段。修法：htmlText 里的 <sbr />/<sbr/>（swf
 *    实际形态是小写带空格的 <sbr />）重写为 <br/> 后重设 htmlText——<br/> 在
 *    HTMLParser :39 折成 "\n"，正是 Flash 的 sbr 语义；重写必须发生在首次布局
 *    前（重设 htmlText 会重新解析），且不动文字内容与格式的其余部分（无
 *    deviations 项）。
 * 2. range 簿记补洞（次生坑，#65 同法）：sbr 重写后 </font></p> 闭合恢复生效，
 *    HTMLParser :131-136 在关闭 </p> 时向文本追 "\n" 但不 push 覆盖该段的
 *    TextFormatRange——段尾换行落入 range 空洞，TextEngine 布局循环 range 耗尽
 *    即 "You found a bug in OpenFL's text code!" 告警 + 中断（TextEngine.hx
 *    :1184-1188/:1272-1275），文字尾部丢失。所以补洞必须和重写同包落地：末
 *    range 的 end 补到 text.length（src/shim/HelpGuideWiring.hx repairTextRanges
 *    同法，修复语义见其头注 2 与 lessons #65/#77）。任务名字段（无 sbr）的段尾
 *    洞今天就存在（</p> 闭合未被 sbr 打断，换行已追、range 未盖），同一遍历
 *    一并补。
 * 3. caret 归零（次生坑二，#97/HelpGuideWiring.repairChild 同法）：重设
 *    htmlText 把 caret 放到文末（TextField.hx:2603-2604 的 __isHTML 分支），
 *    此后每次 __updateLayout 收尾都 setSelection(__selectionIndex, __caretIndex)
 *    （TextField.hx:2388）→ __updateScrollV 把 scrollV 滚到 caret 行
 *    （:2509-2557）。折行后文本溢出字段高（3 行字段 textHeight 67 > 69.75-4，
 *    2 行字段 42 > 45-4——真实几何走 defaultTextFormat 的 leading=8，swf.xml
 *    leading="160"/20），caret 在末行 → scrollV=2，Canvas/DOM/Cairo 三后端
 *    的 `group.lineIndex < scrollV - 1` 跳过条件（CanvasTextField.hx:216 等）
 *    把首行整行跳过——「只显示一段」变成「缺首行」，验收目标照样达不到。
 *    这个坑同样是随重写出生的：未接线时单行 textHeight 25 ≤ height-4，
 *    __updateScrollV 早退 scrollV 恒 1。Flash 不随 htmlText 赋值自动滚动；
 *    caret 归 0 后每次布局 scrollV 维持 1（getLineIndexOfChar(0)==0 不越过
 *    bottomScrollV），且此时 bottomScrollV==numLines（3 行字段 25+25+25-8=67
 *    ≤ 69.75-4 的末行 leading 补偿分支，TextEngine.hx:1941 起），全部行落
 *    在渲染可见带内。字段是 readOnly/noSelect 的静态插图文字，caret 不会
 *    被任何后续代码复位，归零必须在这里做。次序固定在补洞之后：setSelection
 *    经 __updateScrollV→__updateLayout 可能是本字段首次真实布局，落点必须
 *    已按补过的 range 排（HelpGuideWiring #128 度量同款时点序）。
 *
 * 接线点（issue #136 查证）：SymbolClass.attach 按 libraryId=="task_v_2" 调本
 * attach——bind 成功的同步点，先于 WelcomeTaskWindow.setData/rslCallBack 的
 * 首个量测（WelcomeTaskWindow.hx:144 的 this._res.height 读；实例构造后的任何
 * 回调都晚于它）。walk 遍历实例显示树含 SimpleButton 四态子树（#77 盲区一
 * 先例；task_v_2 实际无 DefineButton2，纯防御）；taskAwokeButton/taskingButton
 * 无 DefineEditText，天然跳过。
 */
@:access(openfl.text.TextField)
class FresherTaskWiring {
	// sbr 的全部拼写形态（带空格 <sbr />、无空格 <sbr/>、裸 <sbr>；swf 实际
	// 只有第一种，fixture 账已钉）→ <br/>。HTMLParser :39 把 <br/> 折成
	// "\n" 正是 Flash 的 sbr 软换行语义；大小写不敏感是容错面
	private static final SBR:EReg = ~/<sbr\s*\/?>/gi;

	// SymbolClass.attach 按 libraryId=="task_v_2" 调本入口（见类头注接线点）
	public static function attach(target:DisplayObject):Void {
		walk(target);
	}

	// 实例显示树遍历（#77 盲区一同款）：容器递归；SimpleButton 不是
	// DisplayObjectContainer，只在容器上递归的 walk 到按钮就停——特判
	// 下钻四态；TextField 到件修复。null（默认 SimpleButton 的 over/down
	// 态）与裸 DisplayObject（其 upState）无操作通过
	private static function walk(obj:DisplayObject):Void {
		if (obj == null) {
			return;
		}
		if (Std.isOfType(obj, TextField)) {
			fixTextField(cast obj);
		} else if (Std.isOfType(obj, SimpleButton)) {
			var btn:SimpleButton = cast obj;
			walk(btn.upState);
			walk(btn.overState);
			walk(btn.downState);
			walk(btn.hitTestState);
		} else if (Std.isOfType(obj, DisplayObjectContainer)) {
			var container:DisplayObjectContainer = cast obj;
			for (i in 0...container.numChildren) {
				walk(container.getChildAt(i));
			}
		}
	}

	// 类头注 1/2 的落点。次序固定：先重写再补洞——重设 htmlText 会整体重建
	// range 表（HTMLParser 开头 splice(0, length)），补洞必须在重写后的
	// range 上做，先补后重写等于没补
	private static function fixTextField(tf:TextField):Void {
		// 1. sbr 重写：读当前 htmlText（openfl 存 __htmlText 原文，sbr 在），
		//    换写后不一致才重设（重设会重新走 HTMLParser：折行生效、range
		//    重建、字段标脏）；不命中 sbr 的字段（任务名等）零改动。
		//    幂等：重写后源串里已无 sbr，第二遍 rewritten == html 不重设
		var html:String = tf.htmlText;
		if (html != null) {
			var rewritten:String = SBR.replace(html, "<br/>");
			if (rewritten != html) {
				tf.htmlText = rewritten;
			}
		}
		// 2. range 簿记补洞（#65 同法，HelpGuideWiring.repairChild 同款）：
		//    末 range 的 end 补到 text.length，追加的段尾换行沿用前段格式
		//    （Flash 对文末空段的语义）。重复跑幂等（end 已到位不命中）
		var engine:TextEngine = tf.__textEngine;
		var ranges = engine.textFormatRanges;
		if (ranges != null && ranges.length > 0 && engine.text != null) {
			var last = ranges[ranges.length - 1];
			if (last.end < engine.text.length) {
				last.end = engine.text.length;
				// 布局还没首跑（htmlText 置位后本就是脏的），这里再置一次
				// 兜「附着前已有测量」的极端序（HelpGuideWiring 同款）
				tf.__layoutDirty = true;
			}
		}
		// 3. caret 归零（次生坑二，#97/HelpGuideWiring.repairChild 同款——why
		//    与算术出处见类头注 3）：必须在补洞之后——setSelection 经
		//    __updateScrollV→__updateLayout 可能是本字段首次真实布局，落点
		//    必须已按补过的 range 排。重复跑幂等（归 0 后再归 0 无叠加）
		tf.setSelection(0, 0);
	}
}
