package common;

import common.LocalData;
import utest.Assert;

/**
 * common.LocalData useflag 位串解码与新静态位初值（issue #512 write-tests，
 * 对 stub 失败）。逻辑只有一处：`set useflag`（LocalData.as:126-139）——
 * mode=="qzone" 或 xymode=="" 时 friendListFlag 解码 useflag 第 7 位
 * （0 基，substr(7,1)=="1"），否则第 6 位（substr(6,1)）；stealFlag 恒
 * 第 5 位、loginFlag 恒第 4 位。其余新静态位是无逻辑声明，可测的只有
 * 原文行内初值（YD_FONT_COLOR/CSS_A_HOVER/CSS_A_HOVER_AD/module）。
 *
 * 期望值出处：substr 下标与三元解码见
 * legacy/decompiled/mcloader_v_53/scripts/common/LocalData.as:129-138
 * （行号标在各测试注释）；行内初值逐字抄 LocalData.as:73/:75/:77/:91；
 * 8 位串形态出自宿主 flashvar "useflag":"11111111"
 * （legacy/deploy/QFarmFlash/source/core/view/qf_default/mc.htm:67）。
 *
 * 环境稳定度：friendListFlag/stealFlag/loginFlag 与 mode/xymode 是进程级
 * 共享静态位（issue #88/#91 的消费方按「装配面解码后再读」用）。每个用例
 * teardown 把五个静态位复位回 setup 前快照，useflag 赋值只发生在用例体内
 * （解码读 mode/xymode 的**赋值时刻**值——先钉 mode/xymode 再赋 useflag）。
 */
class LocalDataTest {
	var savedMode:String;
	var savedXymode:String;
	var savedFriendListFlag:Bool;
	var savedStealFlag:Bool;
	var savedLoginFlag:Bool;

	public function new() {}

	public function setup() {
		savedMode = LocalData.mode;
		savedXymode = LocalData.xymode;
		savedFriendListFlag = LocalData.friendListFlag;
		savedStealFlag = LocalData.stealFlag;
		savedLoginFlag = LocalData.loginFlag;
	}

	public function teardown() {
		LocalData.mode = savedMode;
		LocalData.xymode = savedXymode;
		LocalData.friendListFlag = savedFriendListFlag;
		LocalData.stealFlag = savedStealFlag;
		LocalData.loginFlag = savedLoginFlag;
	}

	// useflag 解码表驱动（LocalData.as:129-138）。位串按 8 位 flashvar 形态
	// 左起第 0 位——用「全 0 串逐位单置 1」的探针钉死各标志的归属下标：
	//   位串         01234567
	//   "00000001"   位7=1  → friendListFlag（qzone/xymode=="" 支）
	//   "00000010"   位6=1  → friendListFlag（xiaoyou 支）
	//   "00000100"   位5=1  → stealFlag（与分支无关）
	//   "00001000"   位4=1  → loginFlag（与分支无关）
	function decodeCase(mode:String, xymode:String, flag:String):{friendList:Bool, steal:Bool, login:Bool} {
		LocalData.mode = mode;
		LocalData.xymode = xymode;
		LocalData.useflag = flag;
		return {
			friendList: LocalData.friendListFlag,
			steal: LocalData.stealFlag,
			login: LocalData.loginFlag
		};
	}

	function assertBits(mode:String, xymode:String, flag:String, expectFriend:Bool, expectSteal:Bool, expectLogin:Bool, label:String) {
		var r = decodeCase(mode, xymode, flag);
		Assert.equals(expectFriend, r.friendList, label + " friendListFlag");
		Assert.equals(expectSteal, r.steal, label + " stealFlag");
		Assert.equals(expectLogin, r.login, label + " loginFlag");
	}

	// qzone 支（mode=="qzone"——LocalData.as:129 || 左支）：friendListFlag
	// 只认位 7；位 6 与位 5/4 独立解码
	public function test_useflag_qzone_branch_decodes_bit7() {
		// 生产形态（mc.htm:67 useflag="11111111" 全位 1 → 三标志全真）
		assertBits("qzone", "", "11111111", true, true, true, "qzone 11111111");
		// 位 7 单置 → friendListFlag=true，位 5/4 是 0 → steal/login false
		assertBits("qzone", "", "00000001", true, false, false, "qzone bit7");
		// 位 6 单置：qzone 支不读位 6 → friendListFlag=false（与 xiaoyou 支分流点）
		assertBits("qzone", "", "00000010", false, false, false, "qzone bit6 not read");
		// 位 5/4 单置 → steal/login true（分支无关——LocalData.as:137/138 无条件行）
		assertBits("qzone", "", "00000100", false, true, false, "qzone bit5");
		assertBits("qzone", "", "00001000", false, false, true, "qzone bit4");
		assertBits("qzone", "", "00000000", false, false, false, "qzone all zero");
	}

	// xymode=="" 支（LocalData.as:129 || 右支——mode 非 qzone 而 xymode 空串
	// 时同走位 7：两条件是或关系不是并列分支）
	public function test_useflag_empty_xymode_also_decodes_bit7() {
		assertBits("", "", "00000001", true, false, false, "xymode-empty bit7");
		assertBits("", "", "00000010", false, false, false, "xymode-empty bit6 not read");
		// mode=="qzone" 且 xymode 非空：|| 左支已真 → 仍走位 7（xymode 不参与）
		assertBits("qzone", "qq.com", "00000001", true, false, false, "qzone+qq.com bit7");
		assertBits("qzone", "qq.com", "00000010", false, false, false, "qzone+qq.com bit6 not read");
	}

	// xiaoyou 支（mode!="qzone" 且 xymode!=""——LocalData.as:133-134 else）：
	// friendListFlag 改读位 6、位 7 不再参与。xymode 实战形态 "qq.com"
	// （Master2 GetCropID.as:328/:350 同款条件的比较值）
	public function test_useflag_xiaoyou_branch_decodes_bit6() {
		assertBits("", "qq.com", "00000010", true, false, false, "xiaoyou bit6");
		assertBits("", "qq.com", "00000001", false, false, false, "xiaoyou bit7 not read");
		assertBits("", "qq.com", "11111111", true, true, true, "xiaoyou 11111111");
		assertBits("", "qq.com", "00000110", true, true, false, "xiaoyou bit6+5");
		assertBits("", "qq.com", "00000000", false, false, false, "xiaoyou all zero");
	}

	// 短串边界：AS3 substr(i,1) 越界回 ""（`== "1"` 判 false）；串长 n 的合法
	// 下标 0..n-1（LocalData.as:131/135/137/138 四个解码位同此语义）。长度 4
	// 连位 4 都越界 → 三标志全 false；长度 5 位 4 恰在串内（读到 "1" →
	// loginFlag=true），只有位 5/6/7 越界；长度 6 位 5 也进界
	public function test_useflag_short_string_out_of_bounds() {
		// 长度 4：位 4/5/6/7 全越界 → 三标志全 false（两支同形）
		assertBits("qzone", "", "1111", false, false, false, "qzone len4");
		assertBits("", "qq.com", "1111", false, false, false, "xiaoyou len4");
		// 长度 5：位 4 在串内且为 "1" → loginFlag=true；位 5/6/7 越界 → 其余 false
		assertBits("qzone", "", "11111", false, false, true, "qzone len5 bit4 in range");
		assertBits("", "qq.com", "11111", false, false, true, "xiaoyou len5 bit4 in range");
		// 长度 6：位 5 也进界 → steal=true；位 6/7 仍越界 → friendList=false
		assertBits("qzone", "", "111111", false, true, true, "qzone len6 bit5/4 in range");
		assertBits("", "qq.com", "111111", false, true, true, "xiaoyou len6 bit6 not in range");
	}

	// 非 "1" 字符不是开：三元是 `== "1"` 严格比较（LocalData.as:131/135/137/138），
	// "0" 与任意其他字符同归 false
	public function test_useflag_only_literal_one_is_true() {
		assertBits("qzone", "", "0000000x", false, false, false, "qzone bit7=x");
		assertBits("", "qq.com", "000000x0", false, false, false, "xiaoyou bit6=x");
	}

	// ===== 新静态位的原文行内初值（无逻辑声明，可测的只有初值）=====

	// LocalData.as:73 行内初值逐字：YD_FONT_COLOR:int = 3355443（0x333333）
	public function test_yd_font_color_initial_value() {
		Assert.equals(3355443, LocalData.YD_FONT_COLOR);
	}

	// LocalData.as:75 行内初值逐字（含串内转义引号与空格——逐字比对，
	// 一个空格都不能差）
	public function test_css_a_hover_initial_value() {
		Assert.equals("a:link {color: #333333;font-family:\"Arial Black\";} a:hover{text-decoration:underline; color:#FF6600;}",
			LocalData.CSS_A_HOVER);
	}

	// LocalData.as:77 行内初值逐字
	public function test_css_a_hover_ad_initial_value() {
		Assert.equals("a:link {color:#FF0000;font-family:\"Arial Black\";} a:hover{text-decoration:underline;color:#FF0000;}",
			LocalData.CSS_A_HOVER_AD);
	}

	// LocalData.as:91 行内初值：module:String = ""
	public function test_module_initial_value() {
		Assert.equals("", LocalData.module);
	}
}
