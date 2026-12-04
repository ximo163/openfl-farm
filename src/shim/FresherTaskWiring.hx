package shim;

import openfl.display.DisplayObject;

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
 *
 * 接线点（issue #136 查证）：SymbolClass.attach 按 libraryId=="task_v_2" 调本
 * attach——bind 成功的同步点，先于 WelcomeTaskWindow.setData/rslCallBack 的
 * 首个量测（WelcomeTaskWindow.hx:144 的 this._res.height 读；实例构造后的任何
 * 回调都晚于它）。walk 遍历实例显示树含 SimpleButton 四态子树（#77 盲区一
 * 先例；task_v_2 实际无 DefineButton2，纯防御）；taskAwokeButton/taskingButton
 * 无 DefineEditText，天然跳过。
 */
class FresherTaskWiring {
	// issue #136 write-tests 阶段 stub：签名即契约（test/shim/
	// FresherTaskWiringTest.hx 以本入口驱动整树），实现阶段按类头注 1/2 填补
	public static function attach(target:DisplayObject):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
