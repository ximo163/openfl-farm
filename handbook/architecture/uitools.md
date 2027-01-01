# 工具区（uitools）与通用视图

工具条/导航/档案区模块，加上支撑它的 qui 控件子集和飘字/光标/提示通用视图。
#9（farm-basic 的 uitools 片）翻译时核实。窗口 stub 链的约定在
[farmscene.md](farmscene.md) 的「qui 窗口 stub 链」节；会话/数据层见
[data.md](data.md)；NetHelper 请求见 [net.md](net.md)。

## module/uitools（`src/module/uitools/`）

legacy 出处：`decompiled main3 module/uitools/`。

- `ModuleUITools`（← ModuleUITools.as 51 行）：模块壳。load 建 UIController
  并 initialze，unload finalize，网络停摆（EVENT_NET_CLIENT_ERROR）时
  resetLoadingFlags 复位 model 的加载位。
- `UIController`（← UIController.as 652 行）：全模块装配与路由。app 级
  监听 14 条（registerListeners 13 条：MSG_STARTUP_DATA/RELOAD/HOST_CHANGED/
  CURRENT_USER_CHANGED/HEALTH_MODE/ACCEPT_NEW_GIFT/TRUNK_SYSTEM_TOOLBAR/
  CHECK_LEVELUP/LEVELUP/DELEVE_NEW_ICON/POOL_OPEN/REFRESH_POOLINFO/
  ADD_COLLECTING_ICON + ctor 的 GOLD_LAND_UPDATE_TIME_CHANGE），model
  级 2 条（EVERYDAY_GIFT_ACCEPTED/LEVELUP_GIFTS）。产出：m_toolbar、
  m_navbar、m_personInfo、m_leftSideToolBar、shortcutBar、m_poolInfo 角标
  （FISH_MAX_SIZE 分母）、飞机入口、狗粮到期提示（onGetDogValidTime 走
  CommonData.addCallBackProxy）。
- `UIToolsModel`（← UIToolsModel.as 562 行）：数据层。updateHostInfo 是
  baseinfo（用户名/头像）→account（金币/经验/fb/道德）两段 diff 派发；
  updateOfflineStatus 是 b/c/d/e 四键 diff（**比较侧裸比、赋值侧 as int 收敛
  ——缺键算变化**，详见 lessons #9 条目）；升级礼物 addLevelUp 合并去重；
  loadEveryDayGift/drawLevelUpGift/acceptGifts 走 NetHelper（theApp null
  直接 return，单测口径同 FarmLandModelTest）。
- vo/：`OfflineData`、`ProfileData` —— 纯字段 VO，默认值照抄。
- widgets/：
  - `ToolBar`（← ToolBar.as）：13 项 TOOLS 符号名表（下标即 TOOLS_TIP
    提示文案表），点击/快捷键（KEY_UP，R=收获/T=一键摘取）调 setCursor。
    setCursor 是光标状态机的**第二入口**（CursorControl 是第一入口）；
    TOOL_UPRED 红地升级按钮、Tool_Wild（activities 片）走闭包 stub。
    `MODULE_EVENT_CLICK_PACK/CLICK_TOOLBOX` 是自有派发名。**工具按钮的
    素材 tag 是 DefineButton2（按钮符号）**，同名类是 SimpleButton 垫片
    （`SymbolClass.bindButton`；规则与撞坑见 [assets.md](assets.md)）：
    TOOLS 表的 ToolHand/ToolHoe 等 + 工具箱/水池角标的 ToolHook/
    ToolPesticide/ToolWater/CameraButton/ToolZoomIn/ToolZoomOut/PoolInfoBtn
    （water_ui_v_0 的 ToolFishNet/All 同理）。
  - `NavigationBar`（← NavigationBar.as）：ButtonMaker 建按钮组，按
    Settings/Session 判点亮（未点亮提示窗 ALERT_TYPE_TEXT），跳转目标
    分流 QzoneJSAPI/navigateToURL shim。**BUTTONS 表的
    ButtonSuperMarket/ButtonMill1 与平移箭头 NavigationLeftArrow/
    NavigationRightArrow 在全部部署 swf 均不导出**——main3 的代码比
    部署包里的 farmui_full 新一个版本位；空 MovieClip 保启动（原版跑
    这份部署包同样 null 后 NPE），箭头/超市按钮不渲染是 deviations
    候选。
  - `LeftSideToolBar`（← LeftSideToolBar.as）：左侧活动图标列（VBox），
    邮件图标 openPostWindow（公告窗 common/view/window/PostWindow #45 真身
    + Reflect.hasField 门）。
  - `PersonInfo`（← PersonInfo.as）：头像/名字/金币/经验面板，数字滚动
    NumAnimation，点击档案区开 LevelAndExperience 窗（profile/ 5 类）。
    金币/经验飘字带**首动守卫**（`_goldValue == 0`/`_exp != 0`，
    PersonInfo.as:489/:516：判已显示值非差值，新账户首次变动只同步
    显示、不开 AddMoneyFloating/AddExpFloating——收获链主飘字仍照常，
    见 lessons #111）。
    **头像加载出口并 `QQOutlets.loadImage`（不发送）**：headPic 是宿主
    环境数据（mync user_run 下发，user_run.php:276 用快照 UC_API 前缀拼
    出、指向参考部署的局域网地址 legacy/snapshot/home-config.php:45），
    照发在任何部署外环境挂死并记一条资源错——#9 前两轮 web-smoke 同点
    红的根因（见 lessons）。空头像框与原版跑本部署包一致（IOError 被
    onPhotoLoadError 吞掉），deviations 候选。
  - `ShortcutBar`（← ShortcutBar.as 846 行）：600×62 顶条，含 __gift__/
    __flower__/__levelup__/__monthEnd__/__security__/__alarmClock__/__KFC__/
    _teBu_ 九分支 onClicked。月末弹窗（MonthEndWin 闭包 stub）Cookies 记
    忆位 monthend_\<uId\>；teBu 位走 PluginManager.amountPlugins(
    PLUGIN_AMOUNT_SHORTCUT=5) + mod=cgi_farm_get_bit?bit=7 的 16001 查询；
    `content.getChildByName("__post__")` 等实例名是路由键（同 farmscene 的
    地块实例名规则，一字不能改）。
  - `ToolBase`/`ToolBoxBar`/`FreeGiftIcon`：按钮基类（置灰走
    Style.getDisableFilter）、工具箱条、免费礼物图标。
- **QQ 域外联全走 shim**：QZFL.dialog.create/黄钻包/电脑管家/签到跳转都落
  `shim/QQOutlets.hx`（available=false 早退——无宿主环境下的等价分支），
  `navigateToURL` 落 `shim/NavigateToURL.hx`；宿主头像 Loader.load 落
  `QQOutlets.loadImage`（见 PersonInfo 条目）。

## qui 子集（`src/com/qzone/qui/`）

legacy 出处：`decompiled main3 com/qzone/qui/`。#9 全量翻译：
`UIComponent`、`Label`、`Text`、containers 的 `HBox/VBox/Canvas/Container/
boxClasses.Box`、scrollClasses 全套（`ScrollBase/ScrollBar/ScrollThumb/
ScrollBarMode/ScrollPolicy`）、`HScrollBar/VScrollBar`、core 的
`Align/Direction`、`styles.Style`、`makers.ButtonMaker`、
`events.ScrollEvent`、utils 的 `EventUtil/FrameTimer`、skins 的
H/V 滚动条皮肤（ListSkin 例外，见类头）。

#18（farm-basic 收尾）把余下 qui 类全部译成真身：控件
`Button/ToolTip/TextInput/TextArea/RadioButton/TabBar/ScrollThumb`，
容器 `Panel/TitleWindow/ControlBar/ViewStack/TileList`（+
`tileClasses.TileBase/TileButton`），管理器 `PopUpManager/PopUpLayer/
ToolTipManager/ToolTipLayer`，makers `RadioGroup/TipInputMaker`，
`events.ResizeEvent`、`utils.TextFormatUtil`、12 个皮肤符号 shim 与
`ButtonDefaultSkin` 等 4 张皮肤表。原 #8/#9 的 `Panel/TitleWindow/Button`
stub 全部退役（旧调用方编译期已按同签名接上）。ScrollBar 本体仍是 #9
签名 stub（不构造 ScrollThumb，滑块装配随后续模块）。#44（qui 管理器/
工具片）把 #7/#8 留下的四类闭包 stub 换成真身：`makers.ButtonMaker`
（按钮状态机）、`managers.DragManager`（按命中区名登记的拖拽注册表）、
`managers.EffectManager`（In/Out 按 `effect` 属性路由动效，无动效直落
回调；补间经 `tweenerClass`＝TweenLite，#39 本体之上验收）、
`utils.FrameTimer`（ENTER_FRAME 驱动的 setTimeout/setInterval 替代品：
delay 存换算后的帧数，`frameCount % delay == 0` 触发、判后自增；
`init` 只认首个 `_stage`，表项/`_targets` 这类 AS3 Object 走 Dynamic +
Reflect 读写，Dictionary 迭代用 `iterator()`——它返回的是**键**，
openfl Dictionary 没有 `keys()`）。

约定（改这些类前必读）：

- **属性声明只在基类一次**：`ScrollBase.content` 在基类就是 `(get,set)`
  （基类 set 为 no-op 垫底），Container 只覆写 `get_content/set_content`
  accessor——Haxe 不允许子类扩 accessor（(get,never)→(get,set) 编译红），
  也不允许子类重声明属性。全仓照这个形态写。
- **Haxe private 子类可见**：原版子类直写父类私有字段（ShortcutBar 写
  Box.direction、ScrollBase._vScrollPolicy）照抄即可，别「补 public」。
- Box 的方向/间距字段（direction/gapH/gapV/alignH）是原版 private，
  容器排布语义别挪到子类。
- `ScrollEvent` ctor 形参序是 (type, **detail**, position, direction,
  delta, bubbles, cancelable)——param2 是 detail，照原文。
- `Math.NaN` 不是合法默认参：NaN 默认参一律 `Null<Float> = null` +
  ctor 归一（ScrollEvent 先例）。
- **按名写 openfl 对象必须 `Reflect.setProperty`**（#18 扩到全部新类）：
  js 上裸 `dyn.prop = v` 只写影子字段、typed 读回 0，set_selected 这类
  setter 根本不走（Button.selected、TabBar 加瓦片、ScrollThumb、
  RadioGroup 互斥全踩过）。读走 Reflect.getProperty 即可。
- **AS3 dynamic class 的实例动态属性走 `shim/ClipProps` 侧表**（#18 实现返
  工）：原版在 swf 符号类上随手挂属性（`closeButton["toolTip"]="关闭"`，
  TitleWindow.as:68——PanelCloseButton 是 `public dynamic class`），Haxe 壳
  类密封，`Reflect.setProperty` 写不存在字段在 cpp/Android 直接抛
  "Invalid field"（main #10 真机 Invalid field:tipText 同型坑，CLAUDE.md
  硬规则三选一之一）。写 `ClipProps.set`、读侧配对先查
  `ClipProps.has/get`（ToolTipLayer.setToolTip：实例动态属性先于存取器，
  对齐 AS3 取值序）。main 已有同款 ClipProps 机制（ToolBar/NavigationBar
  的 tipText），本仓与 main 同文件名同内容，合并零冲突。
- **AS3 密封类 hasOwnProperty ≠ Reflect.hasField**（#18）：js/eval 上
  hasField 只看实例物理字段，原型方法（TitleWindow.keyEnter）和 get/set
  存取器属性（UIComponent.toolTip）都查不到——译成 `As3.hasProp`
  （存取器半边 #138 用 get_/set_ 闭包关、#144 再补 `__properties__`
  登记表关才补齐：物理字段 || 原型链非空 || get_/set_ 闭包 ||
  `__properties__["get_"/"set_"+name]` 在册，表必须经 Reflect.field 通道
  取——js bundle 实证表挂原型层，hasField 查不到；见 shim/As3.hx 头注）。
  **`obj["name"]` 读值译成 `As3.propOf`**
  （#138 新助手，不能裸 Reflect.field——存取器没有名为 name 的物理字段，
  读值恒 null；PopUpLayer 的 disableAnimation 双失守即此，lessons
  「Haxe 存取器对 Reflect 不可见」条）。探测不触发 getter、读值才求值，
  与 AS3 hasOwnProperty/方括号的分工一致。
- **for-in 键在 AVM2 保持写入时的形态（#228，教训改写的出处）**：
  TileList.as:92 按 **int** 写 `groupChild` 槽位 → layout（:134
  `_data[_loc2_ + _loc3_ * maxGrop]`）for-in 拿回的就是 int 键，`+` 是
  **数值加**（行主序平铺绑定）——原版 PC 商店/仓库完整有序画面即行为
  证据，「for-in 键恒 String、String+Number 是拼接」是曾被 lessons 记成
  事实的推演（#228 已废：真机全格沙漏恰是该误译形态）。Haxe 侧
  `Reflect.fields` 键落数字串，译文用 `As3.intOf` 转回 int（AS3 int()
  强制语义）再相加、越界读走 `As3.arrAt`（undefined→null）——cpp 上
  Int+Int 无 Null 隐患；`As3.arrayIndex` 只留给真字符串键调用点
  （FarmCommand/Profile*/FriendsModel）。相关：TileBase 重建/视口语义
  见类头 PORT-NOTE，回归门见 warehouse.md 场景对拍节。
- **`delayCall` 的同帧去重在入口做，靠 `Reflect.compareMethods`（#239）**：
  renderCalls 以方法闭包为键，AS3 两次提取的闭包相等、Dictionary 同键
  覆盖即按方法去重；cpp/eval 每次提取都是新闭包对象（身份各异）——所以
  `delayCall` 在 `renderCalls.set` 前先扫现有键、同方法复用旧键（rest 后
  写覆盖）。别把「同帧同方法重放两次」当等价写进新 PORT-NOTE：被延迟的
  方法依赖执行顺序时不幂等（ConfirmWindow.setSize 先按图标 y 旧值算
  正文 y 后才放图标 y=40，真机重放两次正文整块下移压按钮）。js 的
  `$bind` 缓存闭包、html5 本就去重——CI 画面比对看不到此类分叉。

### 设备字体度量补偿（`src/shim/DeviceFontMetrics.hx`，issue #137）

qui 控件文本全部用设备字体 Verdana（`Style.fontFace`），原版 Flash 按
字体自身度量排版；openfl TextEngine 的 ascent 解析三分支（显式
`format.__ascent` > 字体实例 ascender/upem > 兜底 ascent=size）在两条
平台上都偏离原版：Android 上 `DeviceFonts` 别名实例经 lime `__copyFrom`
把系统 CJK 字体（NotoSansSC，1.16em 量级）的 ascender/descender 原样带
给「Verdana」请求，基线低约 1.85px@12px（用户报告的按钮文字「靠下」）；
eval/html5 未注册字体走兜底（偏差 0.07px 量级，肉眼不可辨）。修复通道
两条，同一张度量表（仓内 swf 的 DefineFont3 fontAscent/fontDescent 按
swf 库换算 (x/20)/1024，逐名出处与交叉验证见
`test/shim/DeviceFontMetricsTest.hx` 类头注，表外名字返回 null——不发明
度量）：

1. **别名通道**（Android 生产接线，`DeviceFonts.aliasOf`）：注册别名时
   按请求名覆盖 ascender/descender = Math.round(em 比 × src upem)，
   sfnt 惯例 descender 取负。`#if android` 内不可单测（eval 编译期裁剪），
   换算纯逻辑（`aliasAscender/aliasDescender`）进 eval 测试。
2. **格式通道**（`applyToTextField`，#128 writeFontMetrics 的按名泛化，
   #290 改为**按内容选行**）：写进每个 textFormatRange 的 format 后标
   `__layoutDirty`；逐 range 按**该 range 覆盖的文本内容**经
   `DeviceFontLink.lineMetricsForFace` 选行（规则见下「字体链接层」），
   表外名/空 range 不动。裸文本字段 ranges[0].format 与 `__textFormat`
   同引用（set_text/set_htmlText 直赋路径）——#137 版的「单独写
   defaultTextFormat 真身」已随内容化撤掉（布局消费链只读 range format，
   它从无独立消费方；按内容模型下「default 的内容」无定义）。幂等跳过：
   目标值==现值不重写不标脏——帧扫描每帧重入的稳态零成本前提。
   #115 的 HelpGuideWiring 仍持自己的写死常量，本表是它的泛化参照、
   不替它接线（issue 边界）。

**「黑体」增补与设备字体名普查（#327）**：商店种子名称文本框
（ShopSeedForm 的 cropName 子件，farmui_full_v_40 char#569 DefineEditText
fontId=20）字号 28px、框高 32px，用「黑体」——而表只登记拉丁名
`"SimHei"`，运行时 `format.font` 是中文族名「黑体」（haxelib swf 3.4.0
TagDefineFont2.hx:57-66 尾部 NUL 剥离后读出，无尾空字符），表外 null →
行度量回落替代字体自身、行高超框，名称下半截被裁（issue 现象 1）。
增补与 SimSun/「宋体」同型：`case "SimHei" | "黑体"` 同值（ascentEm
0.859375/descentEm 0.140625）。**出处机制**（为什么这个名没有自有度量
档却能按 SimHei 值登记）：fontID 20「黑体」`fontFlagsHasLayout="false"`
——swf 导出器 `DynamicTextSymbol`/`AnimateDynamicTextSymbol`（haxelib swf
3.4.0 :92-95）在 `#if !flash` 下把 `(font.ascent/20)/1024` 写进
`format.__ascent`，无 layout 的字体 ascent=0 → `__ascent=0`、行高算错；
fontID 149「SimHei」`hasLayout="true"` 有 17600/2880 度量档，「黑体」是
SimHei 的本地化中文族名（同谱系，与 SimSun/「宋体」、Microsoft YaHei/
「微软雅黑」同型别名），故按 SimHei 行值登记。fontID 20 字形档只 5 个
glyph（占位/空格，非真嵌入——对照真嵌入 embedFontA 653 glyph）、cropName
`useOutlines="false"` 即设备渲染路径，属设备字体度量补偿的正当对象。
coversCjkNatively 名单同步加「黑体」（fontID 20 有 glyphShapeTable 即嵌
汉字字形档，主字体自身覆盖 CJK 不适用回退）。

**普查结论（issue 第 2 条「普查各 swf 用到的设备字体名，看还有没有别的
漏登记」）**：对全仓 57 个 decompiled swf 的 swf.xml 逐 fontName 扫描
（ DefineFont2/3 fontName + DefineEditText fontId 引用），判别是否入表
的标准是「**运行时按设备字体消费且有仓内 fontAscent 出处可推**」：
- **嵌入轮廓字体不收**：FZCuYuan-M03S/方正粗圆简体/微软雅黑嵌入档/
  SimSun_12pt_st/Arial Black/FZZhunYuan-M02S/DFPHaiBaoW12-GB 等 DefineFont
  带几十~几百真字形（glyphShapeTable 大 glyph 集）且消费端多为
  `useOutlines="true"`——字形随 swf 走，Flash/openfl 两平台同按内嵌轮廓
  渲染，**不走设备字体系统**，不需要设备度量。有 fontAscent 出处也不收：
  它们的度量经导出器 `format.__ascent=(font.ascent/20)/1024` 已直接写进
  文本格式（`hasLayout="true"` 的嵌入档），设备度量表对它们是死字母。
- **纯设备引用但无 fontAscent 出处的不收**：Times New Roman/宋体(裸)/
  Tahoma/_sans/Arial Bold/微软雅黑 Bold/隶书/方正准圆/方正祥隶/MS P 系等
  DefineFont 无 glyphShapeTable 或只个位数占位 glyph、`hasLayout="false"`
  无 ascent 档——仓内无权威出处，按「不发明度量」表纪律保持表外
  （Times New Roman 已被 DeviceFontHeiTest 锚定 null）。这些名运行时回落
  到替代字体是原版自身的平台差异，shim 不补偿。
- **唯一漏登记即「黑体」**：是仅有的「按设备字体消费（useOutlines=false、
  占位 glyph 档）+ 有同谱系 fontAscent 出处（SimHei 17600/2880）+ 产生
  实际可见裁切」的名字。其余设备引用名（Verdana/SimSun/宋体/微软雅黑/
  Microsoft YaHei/Arial/SimHei/embedFontA）此前已登记。「黑体」同族引用
  在 commonui_v_12/farmui1_v_42/farmui2_v_44/MailPromotionPlugin_v_3（issue
  点名），这些界面的「黑体」文本随本增补一起恢复正确行高。

### 字体链接层：纯中文按宋体行度量（`src/shim/DeviceFontLink.hx`，issue #290）

**模型**：中文 Windows 的 Flash Player 渲染设备字体 Verdana 的文本时，
Verdana 未覆盖的字形（CJK 汉字/全角/CJK 标点）经 GDI 字体链接回退宋体
（SimSun），**行度量也用回退字体自己的**（ascent 0.859375em）而非
Verdana 的 1.005859375em。#137 把别名度量修到 Verdana 只修对了拉丁文本；
纯中文文本移植版仍低 (1.005859375−0.859375)em=0.146484em——16px 窗口
标题低 2.34375px（真机截图「靠下 2~3 逻辑像素」量级吻合），12px 按钮
低 1.7578125px。后者**恰好消解 #137 遗留矛盾**「按 Verdana 度量算原版
按钮文字偏上 1.78px」（差 0.02px）——原版的行盒中心算术从来就不该用
Verdana 度量做，按钮文字「接受」是纯中文、原版用宋体行度量排版；#137
留在下方证据链节的「CJK 回退字形视觉重心不在行盒中心」残差解释随本单
作废（不是字形重心问题，是行度量用错了字体——#290 的定量核验结论）。

**判定规则**（`DeviceFontLink` 判定核，表驱动测试在
`test/shim/DeviceFontLinkTest.hx`，期望值出处与裁决登记见该类头）：
- 回退字符集＝CJK 符号与标点 U+3000-303F、扩展 A U+3400-4DBF、统一表意
  U+4E00-9FFF、兼容表意 U+F900-FAFF、全角/半角 U+FF00-FFEF。中文弯引号
  “”/—/…/· **不回退**（Verdana WGL4 字符集自带，字体链接只对缺字形
  发生）；假名/谚文/astral 不在模型内（2009 中文游戏文本不出现），保守
  落主字体侧。
- 除换行符外全是回退码位 → 宋体度量；无回退码位 → 主字体度量原样；
  混排 → ascent/descent 按分量取大（与 Flash 行盒语义一致）。换行 \n/\r
  中性不计入证据（多行纯中文不被拖进混排侧）；空格/制表符是 Verdana
  真实字形计入拉丁侧。
- 主字体自身覆盖 CJK 的族（SimSun/宋体/微软雅黑/Microsoft YaHei/SimHei）
  不适用回退：纯中文也按主字体自己的度量。

**运行时接线（#290 的挂钩点选型裁决）**：qui Label/Button 无 shim 挂钩
点（翻译类一行不改是硬约束，TextField 的构造与文本置位都在翻译类内部），
openfl/hxcpp 层无换装口（haxelib 不可改、cpp 静态方法不可运行期换装），
别名通道按字体名全局做不到按内容分派——选定**帧相位显示树扫描**
（`DeviceFontLink.install()`，`#if android`）：openfl 帧序是
broadcastEvent(ENTER_FRAME→FRAME_CONSTRUCTED→EXIT_FRAME) 后才 __render，
挂 ENTER_FRAME 最高优先级（先于游戏帧处理器，帧外突变——网络/定时器
回调——的文本此时已修正，帧内量测读数拿到修正后布局）+ EXIT_FRAME
最低优先级（末扫，帧处理器突变的文本在渲染前补齐，**像素渲染永不出现
未修正形态**）。稳态零重排靠 applyToTextField 幂等跳过。已知残差：
突变与量测读同调用序列的边例（set_text 后同步 textChanged→setSize 读
textHeight）读未修正布局——只影响多行 height=max(25,textHeight) 的钉高
一个分支差，单行恒走 25px 钳位无影响（登记不修，修它要改 openfl 本体
或翻译类）。html5/eval 不接线（#137 实测两目标走兜底 ascent=size 偏差
肉眼不可辨，issue 明示只修 Android）——**度量侧**因此 T1 场景基线不
漂移（场景跑 html5/node 链，本扫描不生效）。#467 起本扫描在 android
多携带一件事：`HtmlTextFirstLine.applyToTextField`（见下节）——它自带
html5 侧帧扫描，T1 基线漂移面以那一节为准。

**影响面**：真机上所有走格式通道的文本——纯中文行基线上移 0.146484em
（窗口标题族 BaseWindow→Panel Label Verdana 16 粗体、qui 按钮文字
12px、Verdana 正文/提示）；拉丁行与混排不变（Verdana 双侧皆大，取大
即 Verdana 自身）；雅黑/SimSun/SimHei 等 CJK 原生族不受影响（豁免）。
真机验收归所有者（「完成任务」等窗口标题竖直居中、按钮文字不变差）；
字形光栅化残差（NotoSansCJK 的 CJK 字形笔画重心≠宋体）容器内不可验证。

### HTML 说明文字框光标归零（`src/shim/HtmlTextFirstLine.hx`，issue #467）

**坑**：openfl 给字段设置 `htmlText` 时把光标放到文末（TextField.hx
:2602-2604 的 `__isHTML` 分支；`set_text` 的 else 分支则归 0——陷阱只在
HTML 字段），此后每次排版收尾都重放 `setSelection`（:2388）→
`__updateScrollV` 把 `scrollV` 滚到光标行（:2509 起）；文字总高超过
字段高时首行被滚出可见带，三后端的 `lineIndex < scrollV - 1` 跳过条件
把它整行跳过。Flash 不随 htmlText 自动滚动——症状即「购买窗详情少了
第一行」（牧草：多一行特殊用途超框；白萝卜 7 行放得下所以「正常」）。

**统一收口（不要再逐个窗口补）**：`HtmlTextFirstLine.applyToTextField`
按五条判据归零——不可选中（`selectable == false`：swf 侧说明字段
noSelect；代码建的滚动字段裸 `new TextField()` 默认 true——这是「被动
伪滚动」与「代码主动滚动」的判别面，控制台/日志/滚动条文本区全靠它
豁免）、不可输入、无焦点、内容是 HTML、空选区，且光标不在 0 才动——
`setSelection(0, 0)` 一行，`scrollV` 同步回 1。判据按光标位、不按
「是否超高」（查超高会强制布局，帧扫描稳态每帧置脏）；幂等：光标已 0
什么都不做。契约钉在 `test/shim/HtmlTextFirstLineTest.hx`（write-tests
阶段）。#97 HelpGuideWiring、#136 FresherTaskWiring 的既有归零保留不动
（本函数到那里幂等跳过）；**新窗口不用再单独归零**。

**接线（implement 裁决）**：android 挂在 `DeviceFontLink.scanTree`
（上面那趟帧扫描本就遍历全部 TextField，归零接在度量写入之后——
`setSelection` 可能是该字段首次真实布局，落点必须已按修正过的度量排）；
html5 本类自带 `install()` 同款双相位扫描（`#if html5`，Main 构造链在
`DeviceFontLink.install` 之后调；html5 没有度量扫描，这趟扫描只服务归零）；
eval 不接线。**T1 基线注意**：与度量侧不同，归零在 html5 生效——记录
场景里若有文字比框高的 HTML 说明字段，旧基线存的正是「缺首行」的坏形态，
视觉自回归会在这些窗口红——那是修复生效不是回归，用 scenario 的
`--update-record` 重录，别改回代码迁就旧基线（裁决面见 render-gate 页）。

**嵌入字体桩的第三路（#140，`src/module/Main_EMBED_FONT_A.hx`）**：
设备字体走别名/格式通道，嵌入字体 embedFontA 不用本表——它是注册进
`Font.__fontByName` 的 Font 子类实例，html5 上 TextEngine 分支 b 直接按
**字体实例自身**的 ascender/descender/unitsPerEM 排版；桩字体这些字段
是 lime ctor 的 0 值，分支 b 不可达、12px 文本落兜底 ascent=size（背包
数量角标「贴瓦片底边」的根因）。修复即补实例度量（DefineFont3
fontAscent=18540/fontDescent=4340 → unitsPerEM=1024/ascender=927/
descender=-217，出处与消费链见该文件 PORT-NOTE；同族牧场
`Master2_EMBED_FONT_A` 未动——#140 范围限背包）。判定契约在
`test/module/EmbedFontAMetricsTest.hx`（钉 em 比不钉 upem 具体值）。
注意修嵌入字体度量是**全局渲染面变化**：embedFonts=true 的全部消费点
（head Level 18px/PropertyText 14px/FriendItemRender、背包/仓库瓦片角标）
基线一起上移 size×0.0947265625，T1 场景基线要按 #111/#113 流程重录。

**定量归因证据链（#137 implement visit 2 完成，供 PR 与后续复查引用）**：
- 字体二进制实测：`tools/parse_font_hhea.php` 解析 NotoSansSC（DeviceFonts
  首选候选 NotoSansSC-Regular.otf 同族，google/fonts 仓
  `NotoSansSC[wght].ttf` 实测）upem=1000/hheaAscender=1160/descender=-288
  → ascentEm=**1.16 逐位证实**（issue 首选假设的「未验证数值归因」落定），
  12px 基线 15.92 vs 原版公式 14.0703125 → **低 1.8497px**；对照
  DejaVuSans ascentEm=0.928（基线反方向偏高）证 1.16 是 CJK 字面特征、
  不是字体普遍值。Android 修复后残差：round(1.005859375×1000)=1006
  → 基线 14.072，偏差 +0.002px（量化不可辨）。
- 皮肤几何排除（#107 域确认）：`tools/Scale9RenderProbe.hx` node 重跑
  （#107 已合修复后）ButtonOrange @ 64×25 实链渲染 extent 恰好铺满
  64×25（maxX=63/maxY=24，顶行满 alpha、无垂直偏置）——皮肤视觉中心
  即几何中心，残余文字偏移不归皮肤、归因坐实为字体度量。
- 标题栏几何实量（#290 implement，`tools/FontLinkTitleProbe.hx` node 跑
  farmui_full_v_40 库 zip，单行 JSON 契约）：WindowBg @ 360×240（
  TaskOverWindow 实写尺寸）与 @ 320×240 逐行**完全同数**（360/320 对照组
  逐行逐值相等）——标题带在九宫格固定区（swf.xml DefineScalingGrid
  char#552 顶 27px）垂直不缩的实锤。带本身：y=0 深蓝边 #28AEDD、y=1
  白高光、y=2..25 蓝青渐变填充（#38C8F6→#3AC0FB，**是蓝青不是金**——
  issue 措辞「金色渐变带」按实测更正）、y=26 白线，带+边恰占 0..26 行
  与九宫格顶 27px 固定区逐行吻合，带填充中线 ≈13.5、含边中线 13。
  标题几何（BaseWindow.hx:62 panelTitle.y=3 + Label tf.y=paddingV=0 +
  GUTTER 2）：行盒顶 y=5、行盒中心 y=13——**行盒中心本就压在带中线**，
  位移全部来自基线：Verdana 度量基线 3+2+16×1.005859375=21.09 vs 宋体
  度量 3+2+16×0.859375=18.75，CJK 墨字随基线**低 2.34375px**（真机
  截图「靠下 2~3 逻辑像素」量级吻合）；行盒高度恰同为 16px（宋体
  ascent+descent=1em → size）→ 居中与否纯是基线位置问题，坐实行度量
  模型。ButtonOrange @ 64×25 对照：边框 y=0/24 #D55F0D，金色填充
  y=1..23、填充中线恰 12（=25/2 几何中线，皮肤不引入偏移的再证）。
- qui 行盒垂直定位核对（#137 的纯算术残差，**#290 已闭环——作废重述**）：
  #137 当时算「按 Verdana 度量，原版按钮行盒中心 y≈10.72 vs 按钮中心
  12.5，原版偏上 1.78px」，解释成「CJK 回退字形视觉重心不在行盒中心」。
  #290 证明真相是**行度量用错了字体**：按钮文字「接受」是纯中文，原版
  经 GDI 字体链接用宋体行度量（0.859375em）而非 Verdana（1.005859375em），
  基线差 (1.005859375−0.859375)×12=1.7578125px ≈ 1.78px（差 0.02px）
  ——矛盾消解为模型证据。见上「字体链接层」节。真机字形光栅化残差
  （NotoSansCJK 笔画重心≠宋体）仍属容器不可验证。

**qui Style 单例毒化（测试与全量套件隔离的天坑，#137 implement 实证）**：
`Style.getButtonFormat()` 返回**共享懒建单例**（原版 Style.as 同款），
而原版 `winButton` 构造器（AddButtonWindow.as 内部类，翻译
`src/common/view/window/AddButtonWindow.hx`）逐字段改写
`textDefaultFormat`——`textDefaultFormat.font = param10` 在 param10
缺省（null）时把单例 font 写成 null，**全游戏共享**。之后任何
`new Button()` 拿到的 textDefaultFormat 都是毒化单例：openfl 的
`defaultTextFormat` setter 是 `__merge`（跳过 null 字段），合并后字体
名落 openfl 平台默认 "Times New Roman" 而不是 Verdana——按名查度量表
一律 miss。真实游戏流程里任务窗（WelcomeTaskWindow/ConfirmWindow 用
裸 `new Button()`）先于任何 winButton 出现，毒化是测试套件顺序
（AddButtonWindowTest 先于 DeviceFontMetricsTest）独有 artifact；Flash
侧毒化后 null font 落系统默认字体度量同样是原版行为，本 shim 不修。
**凡是「建裸 Button 验字体/排版」的测试，先重置毒化现场**
（`@:access` 置 `Style.buttonTextFormat = null` 强制懒建重建，或对
`getButtonFormat().font` 重播种 "Verdana"），否则断言的不是被测单元
而是套件执行顺序。教训见 lessons #137 条。

## 通用视图（`src/common/view/`）

- floating/（← common/view/floating/）：`FloatControl` 注册表 + 11 个飘字
  类。收获/加钱/加经验/操作/健康/文字提示逐句翻译；基类 `FloatingBase`
  走 fid 计数 + msgCenter（IMsgCenter）派发。动画全帧驱动
  （ENTER_FRAME/Timer），数字逐字照抄。**帧率前提**：这些动画的墙钟
  时长依赖舞台帧率 = 原版根 swf 头值 24（#111 起 shim.FrameRateGlue 在
  **根文档类** src/Main.hx（FarmLite 宿主，happyfarm3_v_149 的头——
  Flash 语义是根头从播放器第 0 帧管全程）的第一帧钉死；main3 是被 load
  的 swf，等它上舞台预加载器整段已按错误帧率跑完；此前运行时实测 60、
  全部飘字快 2.5 倍——easingY 缓升在原版 ≈1 秒，60Hz 下 0.4 秒就飞出屏
  ）。宿主层 `FloatingLayer`
  （framework/layers，#7 闭包 stub → #9 按其头注接入真身：FLOATING_OPEN/
  CLOSE 监听 + `FloatControl.getClass` 反射实例化 start/addChild）；
  收获链 FarmLandsView.onHarvestData → openFloat(FLOAT_TYPE_HA) →
  HarvestAnimation，苗图库 Crop_2_Seed（nc_data.php:6021 asset_id.s，
  assets 清单 V3c 组）。
- cursor/（← common/view/cursor/）：`CursorControl` 类注册表
  （m_cusrsorLib——**原版拼写如此，别修**）+ setCursor/useSystem 经
  msgCenter 派发 CursorEvent；`CursorTool`/`CursorCropSeed` 携带工具态。
  光标视觉类是 farmui_full_v_40 的 SymbolClass 符号（符号 shim 规则见
  [assets.md](assets.md)）。宿主层 `CursorLayer`（framework/layers，
  #7 闭包 stub → #43 真身）：SET_CURSOR 按注册表反射构造光标剪辑（带参
  写 `cursorArgument` 走 Reflect.setProperty——光标类的 (never,set) 属性；
  name/mouse* cast MovieClip 后写真属性）、SWITCH_CURSOR 系统鼠标
  （Mouse.show/hide）与剪辑对偶、stage 鼠标四事件驱动 ARROW 按下/弹起帧
  与跟随（CROPSEED 按自身宽高居中）。触屏下该层可见性归 shim 适配层按
  spec/interaction-map.json 决定，不进翻译类。
- tip/（← common/view/tip/）：#42 提示片全量翻译（基类 `Tip` #19 已译，
  `HistoryItemTip` #19）。`TipControl` 是注册表（m_lib **null 起手**，
  register 才建——getClass 的 null 门）+ show/update/hide 派发 TipEvent
  （"tipShow"/"update"/"tipHide"）；FarmStage 建层时 register 五个 tip 名。
  宿主 `TipLayer`（framework/layers，#7 闭包 stub → #42 真身）：TIP_SHOW
  暂存 (名/载荷/tX/tY) + `Timer(300,1)` 延时，getTip 反射建类 +
  m_libs 按名缓存实例，MOUSE_MOVE 跟随（mX/mY 写进当前 tip），TIP_UPDATE
  只刷同屏同型，TIP_HIDE remove + timer.stop。四个 tip：`MouseTip`
  （TipBg 底板 + (5,5) autoSize 文本，mX/mY 舞台钳位）、`CropInfoTip`
  （MouseTip 换 htmlText + GlowFilter(16777215,1,3,3) + leading 10；
  data **直写 _data 不走 super**）、`DiyMouseTip`（装饰名/到期时间两行，
  `+"11"` 尾串是原文笔误照抄）、`LandInfoTip`（地块详情窗，最重的一类）。
  LandInfoTip：`FarmInfoPlus` 版面 + countHealth 健康值推进（AS3 int
  复合赋值整式截断、`[[]].concat(标量)` 包裹语义——lessons #42 write-tests
  条）+ onFarmTimer 按 `_step==7`/remain 分流 setStep7（枯死）/setOutput
  （成熟，含已摘取与健康模式文案分岔）/setInfo（生长，含 countHealth 状态
  文案与精灵加成）+ ENTER_FRAME 按 `_frequence`（剩余 <1h 走 1s 否则 5s）
  自刷新；mX/mY 锚点 -60/-120。支撑成员同 commit 补：`GetCropID.remainTime`
  （:375-459，红地 *0.8 提速同 idState）、`Consts.FAIRY_LAND`（:584）、
  `Session.healthModeTimeOut`（:26）。
  **TipBg/FarmInfoPlus 的类体长在 farmui_full_v_40 的 DoABC2 里**（该 swf
  不在 CI 反编译的五代码 swf 内，legacy/decompiled 无产物）：按
  `tools/DumpAbcMethod.hx` retarget 导出的 ABC 字节码复原（字段表 + 方法体
  + 构造器只 super()/addFrameScript——帧脚本由 AnimateLibrary 承担不走
  Haxe），见 lessons #42 implement 条；LandInfoTip 侧对 `_farmInfo`
  （MovieClip 类型，保持原样）的 set* 调用走 Reflect.callMethod 动态派发
  （ModuleWater 先例），`["stepText"]["defaultTextFormat"]` 走 As3.childOf
  取出后 cast TextField 写真属性。
- `MaterialProxy`：素材代理，executeCommand(2102) 经
  PluginManager.getPluginByID → IPluginProxy 接口（#9 新翻，src/com/qzone/
  farm/api/interfaces/，IFarmAPI 仍属插件接口片未翻，PluginManager.api
  恒 null 走 Dynamic）。
- window/`GiftItem`（← common/view/window/GiftItem.as，#124）：新手礼包/
  免费礼物的条目瓦件。big/small 两态 label 布局（big 定宽 120×30@0,115、
  small autoSize CENTER@-15,65）+ `MaterialProxy`(BIG/SMALL，y=-3)；
  `set data` 走 update() 两支：有 eType 键走 eType/eParam/eNum（feast_
  getpackagelist.php 新手礼包形态），无则走 type/id/num 同形支——标签
  `名 + "×" + (eType==ITEM_TYPE_DECORATE ? "1" : eNum)`，名查
  `GetCropID.getNameByIDType`；WEAPON 缩放门只读 `data["eType"]`（type
  支缺该键不缩）。**条目数据是 PHP 应答的 JSON 数字面**（eType/eNum 落
  Int）：原版靠 AS3 隐式强转进 String/Int 形参、靠 `==` 数字↔串互比判
  ITEM_TYPE_* 常量，翻译面是显式 `Std.string`/`As3.intOf`/`As3.eqString`
  三件套（MyBagModel/ShopModel 先例）。素材侧四枚 shim 同 commit 入库：
  `Renewal`（DefineButton2 → bindButton）、`VipIcon`（位图 → bindBitmap，
  ctor 宽高缺省 13/10 按原版签名）、`Fertilizer`（Fertilizer_v_7 化肥
  道具图，MaterialProxy TOOL 路由）、`Crop_7_Seed`（番茄苗图，SEED 路
  由，assets 清单 V3c 同族新行）。窗体真身 GiftWindow（大写类、含续费/
  黄钻位）是后续 issue——Renewal/VipIcon 的消费点在它。
- ROLL_OVER/MOUSE_OVER 监听**照译**；悬停→长按 500ms 合成已落 shim 输入
  适配层（spec/interaction-map.json hover-tip/hover-detect approved，
  [touch-input.md](touch-input.md)），翻译类的监听不动。

## 测试口径

`test/module/uitools/`：UIToolsModelTest（diff 派发/礼物合批/加载位，
Session 单例每用例自钉 host）、UIToolsModel 派生的 widgets 测试
（ToolBarTest 用 Type.createEmptyInstance 驱动纯状态机——忠实 ctor 在
eval 无素材会抛 #2007）。光标状态机在 ToolBarTest 的 onKeyUp 映射断言。
显示装配（皮肤/排布）不进单测，CI web-smoke 兜底。**种收全链的本地
证据**：`node tools/nodeboot/nodeboot.mjs --drive tools/nodeboot/
drive-chain9.mjs`（收→锄→种→浇：真实 mync 请求体/应答落地/飘字挂树
断言，应答 fixture 按 legacy PHP echo 模板；点击派发语义的坑见
lessons——别改回直点 LandItemRender）。
