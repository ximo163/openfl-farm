package;

import utest.Runner;
import utest.ui.Report;

class TestMain {
	/** Report.create 在 eval 目标上跑完会以退出码收尾：全绿 0、有失败 1。
	 * orchestrator 的 expect:fail / verify 历史上按退出码判定（无 junit）；
	 * // changed for #356: junit 报告器接线进本文件（install 行见尾段注释），
	 * yaml 侧 suite junit: 路径接线由所有者手工 PR 落地后，expect:fail 升级为
	 * 逐测试红形态判定——退出码语义不变（红仍非零），junit 是叠加的机器面。 */
	static function main() {
		var runner = new Runner();
		// issue #264：QQOutletCapture 安装器必须最前注册——构造器在注册段
		// 求值时完成 openWindow/QQOutlets.call 的持久换装（eval 的类首次
		// 使用即整类 JIT 编译固化静态引用，换装必须先于一切测试执行，
		// 机制见 test/support/QQOutletCapture.hx 类头）
		runner.addCase(new support.QQOutletCaptureInstallTest());
		// issue #274：AttachCapture 安装器同位最前——构造器在注册段求值时完成
		// SymbolClass.afterAttach 的持久换装（eval 类首用即整类编译固化静态
		// 引用，换装必须先于一切 afterAttach 调用点的首次执行，机制与实证见
		// test/support/AttachCapture.hx 类头）
		runner.addCase(new support.AttachCaptureInstallTest());
		// issue #275：DiagLogCapture 安装器同位最前——构造器在注册段求值时完成
		// DiagLog.log 的持久换装（eval 类内静态调用点首次执行即固化，换装必须
		// 先于一切 log 调用点的首次执行，机制与实证见 test/support/
		// DiagLogCapture.hx 类头）
		runner.addCase(new support.DiagLogCaptureInstallTest());
		// issue #526（attempt 2）：扫描门记忆化换装同位最前——构造器在注册段
		// 求值时完成 scanAllLiterals/nativeMap/enumerateDogFamily/enumerateDogKeys
		// 的持久换装（eval 方法首次调用即固化静态引用，换装必须先于一切测试
		// 执行，机制见 test/support/ScanPerfMemoizer.hx 类头）
		runner.addCase(new support.ScanPerfMemoizerInstallTest());
		runner.addCase(new SanityTest()); // 保底用例：utest 把零用例运行当失败，main 必须绿
		// issue #526：stripComments 共享单份的直接单元钉（行/块注释、串内 //、
		// 转义引号、单引号串、未闭合块注释——合并前只有端到端间接覆盖）
		runner.addCase(new support.SrcScanTest());
		// issue #3：V2 预加载器（flashvar 解析、config URL、资源类型、
		// useflag 开关/双条件门/加载队列状态机与进度公式）
		runner.addCase(new common.SettingsTest());
		runner.addCase(new com.qzone.qfa.data.ResourceTypeTest());
		runner.addCase(new FarmLiteTest());
		runner.addCase(new com.qzone.qfa.managers.LoadManagerTest());
		// issue #7：V3a 启动与数据层（FarmLand/Seed 实体映射、ServerServices
		// cmdMap/decodeResult；write-tests 阶段对 stub 失败）
		runner.addCase(new entities.FarmLandTest());
		runner.addCase(new entities.SeedTest());
		runner.addCase(new framework.net.ServerServicesTest());
		// issue #7 补齐（round 2）：FarmLandModel 数值/状态公式、qfa HttpOperation
		// 状态机、StartupDataParser 对 uid=1 真实下发的解析、Protocol 请求侧拼装
		runner.addCase(new module.mainScene.farmLand.FarmLandModelTest());
		runner.addCase(new com.qzone.qfa.managers.operation.HttpOperationTest());
		runner.addCase(new framework.net.core.HttpOperationExTest());
		// issue #463（write-tests 阶段，对现行实现失败）：超时的逐请求有效性
		// （共享计时器不被单个请求的收尾停掉、send 确保计时已启动）、
		// HttpConnectionPool 复用时旧收尾不误伤新请求（RESULT/ioerror/超时/
		// httpStatus 四收尾路径表驱动）、「扩建」超时全链路恢复再点重发
		runner.addCase(new framework.net.core.HttpOperationExTimeoutTest());
		runner.addCase(new framework.net.core.HttpConnectionPoolTest());
		runner.addCase(new module.mainScene.farmLand.ReclaimTimeoutChainTest());
		runner.addCase(new framework.net.parsers.StartupDataParserTest());
		runner.addCase(new framework.net.protocol.ProtocolTest());
		// issue #7（回到 write-tests）：启动窗口 module swf ↔ libraries.xml
		// 一致性（WildShellNc_v_5 未入库 → web-smoke 404，见该测试类头注释）
		runner.addCase(new StartupModuleLibrariesTest());
		// issue #8：V3b 农场场景渲染（write-tests 阶段，对 stub 失败）——
		// OperationQueue 合批/派发、FarmLandsView 布局与地块→控件形态分派、
		// LandItemRender 状态映射、BackgroundModel 装饰槽位、NPCModel 狗数据、
		// Player 实体解析/等级/克隆
		runner.addCase(new module.mainScene.farmLand.OperationQueueTest());
		runner.addCase(new module.mainScene.farmLand.FarmLandsViewTest());
		runner.addCase(new module.mainScene.farmLand.widgets.LandItemRenderTest());
		runner.addCase(new module.mainScene.background.BackgroundModelTest());
		runner.addCase(new module.mainScene.npc.NPCModelTest());
		runner.addCase(new entities.PlayerTest());
		// issue #8（review 要求补的注册行，lessons append-only 条目：implement
		// 阶段新增测试文件只能由本阶段注册）——GetCropID.idState/timeToMature
		// 生长档推导、Crop 生命周期/看板 swf ↔ libraries.xml 一致性门、启动
		// 窗口装饰 swf ↔ libraries.xml 一致性门
		runner.addCase(new common.GetCropIDTest());
		runner.addCase(new CropLifecycleLibrariesTest());
		runner.addCase(new SceneDecorLibrariesTest());
		// issue #9：V3c 种收交互（write-tests 阶段，对 stub 失败）——
		// UIToolsModel 账户/离线/升级礼物 diff 派发、ToolBar 工具选择开关
		// 与快捷键映射、飘字段基类/收获飘字数值文本/数值滚动补间、
		// FloatControl/CursorControl 派发、MaterialProxy 尺寸档与 loaded 语义
		runner.addCase(new module.uitools.UIToolsModelTest());
		runner.addCase(new module.uitools.widgets.ToolBarTest());
		runner.addCase(new common.view.floating.FloatingBaseTest());
		runner.addCase(new common.view.floating.NumAnimationTest());
		runner.addCase(new common.view.floating.HarvestAnimationTest());
		runner.addCase(new common.view.floating.HarvestAnimationPlusTest());
		runner.addCase(new common.view.floating.FloatControlTest());
		runner.addCase(new common.view.cursor.CursorControlTest());
		runner.addCase(new common.view.MaterialProxyTest());
		// issue #10：V4 预览准备——android 真机侧接线（局域网后端基址的
		// flashvar 默认/覆盖解析、相对 *.php 改写契约）
		runner.addCase(new shim.AndroidBackendTest());
		// issue #17：T1 场景运行器（tools/scenario.mjs 种植场景对拍）——
		// 交付物的数据契约门（场景声明四步进农场→种→浇→收、mod/参数对
		// mync.php 白名单 + spec/protocol.json + snapshot uid=1、自录基线的
		// 请求序列/全绿判定/检查点状态）。执行器与 diff 算法演示按 issue
		// 走 PR 说明 + CI 人工配套，utest 只钉纯数据契约（见测试类头）
		runner.addCase(new ScenarioRunnerContractTest());
		// issue #10：素材剪辑动态属性侧表（cpp 上裸写抛 Invalid field，真机闪退修复）
		runner.addCase(new shim.ClipPropsTest());
		// issue #478：ClipProps 弱键存法迁移的行为不变门——读写/覆盖/删除/
		// 存在性/对象隔离语义钉死（全绿门：迁移前后必须同值，红了即回归）
		runner.addCase(new shim.ClipPropsSemanticsTest());
		// issue #477：水面命中桥 shim.HitAreaBridge 的引擎层契约（write-tests
		// 阶段，对 stub 失败）——复现件（父容器 CLICK 监听 + 子 MovieClip
		// mouseEnabled=false 内嵌图形 Shape）：接线后水面图形上命中以容器为
		// 目标（栈顶=容器）、命中域=形状源图形区域（不外溢到容器整幅/石框、
		// 跟随形状源变换）、交互子件（木牌）照常为命中目标、单次点击监听
		// 恰好触发一次；未接线对照（穿透前提，len=0）修复前后皆绿
		runner.addCase(new shim.HitAreaBridgeTest());
		// issue #18：farm-basic 收尾（write-tests 阶段，对 stub 失败）——
		// DateTimeUtils 时间格式化/同日/闰年、HtmlUtil 转义与双字节长度、
		// ImageSizeUtil 适配矩形数学（含 param4→height 原版笔误）、Payment
		// 序号/对账参数/回调、PropTween 链表节点、LevelUpModel 土地档位表
		// 与种子过滤/加载门位/URL 拼装
		runner.addCase(new com.qzone.utils.DateTimeUtilsTest());
		runner.addCase(new com.qzone.utils.HtmlUtilTest());
		runner.addCase(new com.qzone.utils.ImageSizeUtilTest());
		runner.addCase(new com.qzone.sns.entities.PaymentTest());
		runner.addCase(new com.greensock.core.PropTweenTest());
		runner.addCase(new module.levelup.LevelUpModelTest());
		// issue #18（review-impl 要求补的注册行，lessons 条目同 #8 先例：
		// implement 阶段新增测试文件只能由本阶段注册）——As3.arrayIndex
		// 字符串键取 AS3 Array 语义：多位数字串下标表、正则下标边界表、
		// ViewStack Dictionary 混键种死门
		// changed for #228: 原描述列的「TileList 拼接键绑定」已失实——#228 证明
		// TileList.as:134 是数值加（for-in 键保持写入时的 int 形态），TileList.hx:151
		// 改走 As3.intOf + As3.arrAt 不经 arrayIndex；对应测试已重命名/重注出处
		// （test/shim/As3ArrayIndexTest.hx 类头）
		runner.addCase(new shim.As3ArrayIndexTest());
		// issue #19：messages 模块（write-tests 阶段，对 stub 失败）——
		// MessageModel 纯逻辑：getAllInfo 旗标表与已读门（loadData 各页签
		// 缓存早退/双源位复位）、应答解析分派（user/chat/log/repertory/
		// cost 双源合并降序/systemMsg ret 门/fish 映射）、留言列表收发
		// 清空、feeds ecode 门、网络失败文案、reset 重开已读门
		runner.addCase(new module.messages.MessageModelTest());
		// issue #20：friends 模块（write-tests 阶段，对 stub 失败）——
		// FriendsModel 纯逻辑：排序/过滤/分页/搜索（filterOut 保留极性已按
		// 字节码核对，tools/DumpAbcMethod.hx）、cgi_farm_getstatus_filter
		// 状态表（"1"-"7"）装载与本地推进、门位（serverDown/forbidden/
		// useflag）、应答分派（列表补自己/过滤增删/状态装载）
		runner.addCase(new module.friend.FriendsModelTest());
		// issue #20：implement 阶段 NEEDS-TESTS 回流的修正钉板（FriendsModel
		// :379/:845/:1149 三处期望与部署 swf 字节码相悖，本轮回 write-tests
		// 已把原断言改对，本文件按裁决链记录钉死）：回卷后页 1 无参回退
		// no-op、同步只写 me 行别人保持创建值、复用路径 processFriendList
		// 就地 exp 降序
		runner.addCase(new module.friend.FriendsModelFollowupTest());
		// issue #21：tasks 模块（write-tests 阶段，对 stub 失败）——
		// WelcomeModel 纯逻辑：11 项任务表与新旧 id 映射（newIDToOldID
		// 反查/防御性拷贝）、currentTask 装载派发（TaskChanged +
		// isNewGuideTask 极性）、taskComp 完成判定三门（flag==1/名字+me
		// 对表/code==1 → updateTask 门位）、task_accept/task_update 应答
		// 推进（flag 固定 1/update 回显旧 id/末任务归零 0,0/奖励载荷
		// 原样转发）、onNetError 门位复位
		runner.addCase(new module.task.welcome.WelcomeModelTest());
		// issue #29：农场模块桩清尾（write-tests 阶段，对 stub 失败）——
		// PoolFish 鱼塘格位实体（导入/等级/喂食标记/产量/剩余时间/刷新，
		// serverTime=0 纯分支 + 负 plantTime 合成鱼龄）、四模块壳语义
		// （reportID/空 load 覆写/unload 不调 super/反射失败分支 ctrl 保持
		// null，openfl 不执行外部 swf AS3）、ModuleWater.onZoom 三空防护、
		// DogFoodWindow addFood 9002 礼包载荷 + saleOut 真值极性 +
		// setData 天/小时 html 拼装（dog_feedmoney 载荷形状）
		runner.addCase(new entities.PoolFishTest());
		runner.addCase(new module.shop.ModuleShopTest());
		runner.addCase(new module.warehouse.ModuleWarehouseTest());
		runner.addCase(new module.water.ModuleWaterTest());
		// issue #482：鱼塘容器时序（write-tests 阶段，对未修复实现失败）
		// ——注册容器 null（FarmApplication.as:1055）+ 主循环补位
		//（ModuleWater.as:38-56）与加载成功（:75-92）的先后顺序：加载成功
		// 抢在首个 tick 前时 view 也必须挂上场景层；正常顺序结果相同
		//（view 只加一次、占位移除）；成功后再 tick 不重建占位
		runner.addCase(new module.water.ModuleWaterContainerTest());
		runner.addCase(new module.decorate.ModuleDecorateTest());
		runner.addCase(new module.mainScene.npc.widgets.DogFoodWindowTest());
		// issue #35：shop 功能 swf 翻译（write-tests 阶段，对 stub 失败）——
		// ShopModel 纯逻辑：六页签装载门位与 LOADING/LOADED/FAILED 派发、
		// 买入交易位（beginTransaction/endTransaction 与各买入守卫）、应答
		// 回调（种子/鱼苗 Settings 配置合并与升序排序、装饰倒序+四元块换位、
		// 广告双网关三分支、合作专区 targetid 过滤、onTransactionError 派发
		// 表）；StepperMaker 夹取数学（高夹先行、floor 收尾）；AdItem 双导入
		// 通道（服务端键 "" 缺省 / 缓存下划线键 null 缺省）
		runner.addCase(new module.shop.ShopModelTest());
		runner.addCase(new com.qzone.qui.makers.StepperMakerTest());
		runner.addCase(new entities.AdItemTest());
		// issue #36：warehouse 功能 swf 翻译（write-tests 阶段，对 stub 失败）——
		// WarehouseModel 纯逻辑：六页签装载门位与 LOADING/DATA_CHANGED 派发
		// （index 表 0 蔬果/1 种子/2 花束/3 材料/5 成鱼）、作物应答单表拆三仓
		// （isFlower==1 → flowers、type==11 → cards、其余 → crops，crystals 后拼
		// 进 cards）、(lvl,id) 排序与 crops_sort _sort 表、配置补丁（isFlower/
		// isLock/isFood/isVIP 守卫 + isLock 2→0 归一）、allFlower 缺料计算
		// （lack/canMake/pic/swf/cName）、collectNotLockedIDs 四路过滤、isEmpty
		// 槽表、removeSeed 递减/移除、上锁应答三仓/鱼仓回写（未命中派发残留
		// 尾元素）、出售应答分支（sale/saleAll/saleSeed/sellAllSeeds/saleFish/
		// saleAllFish 的 code/errorType/direction 派发与 num 回填）、送花扣料与
		// m_sendFlowerID、onTransactionFailed 文案、onLoadDataError 恒不派发
		// FAILED（:318 恒真门）；MyBagModel 纯逻辑：分栏（种子 sortOn _cId 数值
		// 降序前置，其余 crops_sort 升序、未列 -1 最前、_cId 0 → 99 垫尾）、
		// 鱼苗 fish_info 合并（lifecycle 独占来源）、fillterType 三栏（鱼食插
		// 首个武器下标，无武器垫尾）、reload 门位、deleteItem 首命中
		runner.addCase(new module.warehouse.house.WarehouseModelTest());
		runner.addCase(new module.warehouse.bag.MyBagModelTest());
		// issue #492（write-tests 阶段，对修复前实现失败）：仓库打开卡顿——
		// 内容没变也重画全部格子。模型层：onCropsLoaded 同内容应答逐项比较
		// 后复用原数组原对象（refreshLock 的 data==param1 硬需求）、分仓独立
		// （变异仓重建/不变仓复用）、_ext 非空一律视为不同、裸行序排列不影响
		// 排序后比较、事件派发不变；页签层：同一数组对象跳过 TileList 重建
		// 但 setData 照跑（合计跟随就地改写、神仙加成中途进退更新总价、空态
		// 提示与按钮状态逐态正确）——PlantsPage/SeedsPage/CardsPage/
		// FishPage/RecvFlowersPage 五页全钉
		runner.addCase(new module.warehouse.house.WarehouseCropReuseTest());
		runner.addCase(new module.warehouse.house.widgets.WarehousePageReuseTest());
		// issue #37：pool 功能 swf 翻译（write-tests 阶段，对 stub 失败）——
		// WaterModel 纯逻辑：装载门位（loadFishes pending 闸 + reset/
		// checkWhiteList）、cgi_fish_index 应答（null 关塘/数组装载 + 逐鱼
		// calcNextStepTime）、canSteal 判定表（checkAll 短路/thief 名单/
		// left>min）、harvestAll 返回码（-3/-2/-1/0，主人侧不看 min 与
		// thief）、单捞/放/喂副作用位、cgi_fish_harvest 应答（单对象 exp
		// 升级 + 出队 + FISH_HARVESTED、数组起批 BATCH_FISH(2)）、
		// cgi_fish_steal 应答（thief 补记 + status 回写 + remove 判定）、
		// processBatchFish 队列推进、growLoop 成熟结算单飞与两连发封顶、
		// onGetOutput 匹配回写、onNetError 七 cmdID 派发表（open 关塘/
		// output 记账/「服务器错误.」缺省文案/steal 双路）；FishMover 纯面：
		// formatFishName 符号命名（FS/FJ + 补零 + level 钳 2）、
		// equalZeroSpeed 0.05 阈值、stop 冻结语义、ctor 初始态；ObjectPool
		// 对象池：借尽抛错/grow 翻档/restore 同实例复用/purge 两分支/
		// initialze 反射调用/SimpleFactory null 类
		runner.addCase(new module.water.WaterModelTest());
		runner.addCase(new module.water.FishMoverTest());
		// issue #477：水面点击接线的显示树集成契约（write-tests 阶段，
		// 对未接线实现失败）——WaterPool 真树（createPool 反射装配 +
		// 水面图形注入）经命中解析 → 目标派发 → onClick 光标分流全链：
		// 开通状态点水面命中栈顶=WaterPool 且 onClick 恰好一次；鱼苗光标
		// 走放鱼（grow）、捞网走单捞（harvest）、一键捞走 harvestAll、
		// 鱼食走喂食（feed）各分支恰好一次；箭头光标不触任何分支（反假阳
		// 门）；水面图形之外不命中不触操作（命中域不外溢）；交互子件
		//（木牌）照常为命中目标、pool 在冒泡链内
		runner.addCase(new module.water.WaterPoolHitWiringTest());
		runner.addCase(new common.cache.ObjectPoolTest());
		// issue #38：decorate 功能 swf 翻译（write-tests 阶段，对 stub 失败）——
		// DecorateModel 纯逻辑：装载门位（loadItems dirty/loading 双闸 +
		// resetLoadingFlags 复位）、getUserItems 应答（current→组 0/items→组 1
		// 装载、空应答清表置 null、空子表落 null 组、在用狗回填 myDogID——
		// 二次装载旧组 splice 清空 + 狗 setter 先于 LOADED 沿旧字典键逐组派
		// DataChanged）、槽位 setter（myBoardID 全表重标/-1 只清旧行 break/
		// 未装载不派发、myDogID 逐组重标/逐组派发）、boards 配置倒序装载与
		// status 标记、selectBoard/selectDecorate 门位与请求锁存、
		// active/deactive 应答（board 回填与清除/失配仍通知、装饰组 1 同型
		// 重标 + 组 0 换槽/原位/push 三路、背景停用补默认件、失败文案字面量）、
		// onNetError 文案与 dirty 保留
		runner.addCase(new module.decorate.DecorateModelTest());
		// issue #39：TweenLite 本体翻译（write-tests 阶段，对 stub 失败）——
		// 默认 easeOut 插值采样（t/d 各档 + 非零起点）、自定义 ease、from 的
		// runBackwards/immediateRender 即时倒放起点、overwrite 语义（缺省
		// mode=1 杀同目标旧补间/显式 0 并行/异目标身份键分桶）、delayedCall
		// 越延迟单次派发、killTweensOf 两分支（禁用/补渲染收尾）、killVars
		// 摘链冻结、propTweenLookup 起止登记、构造链 initClass 四静态
		runner.addCase(new com.greensock.TweenLiteTest());
		// issue #42：提示片（write-tests 阶段，对 stub 失败）——TipControl
		// 注册表与 show/update/hide 的 TipEvent 派发、TipLayer getTip 门位/
		// onTipShow 待显暂存/onTipUpdate 同型刷新路由、四 tip 真身纯面
		// （MouseTip/CropInfoTip 的 data null→"" 归一与文本落位、无舞台
		// mX/mY -5/+20 跟随、DiyMouseTip 到期文案含原文 "11" 尾、
		// LandInfoTip countHealth 健康衰减/动作档位表（含 :107 整式截断与
		// Array 日志丢弃）/jsonToArray 时序排序/data 路由/-60/-120 锚点）
		runner.addCase(new common.view.tip.TipControlTest());
		runner.addCase(new framework.layers.TipLayerTest());
		runner.addCase(new common.view.tip.MouseTipTest());
		runner.addCase(new common.view.tip.CropInfoTipTest());
		runner.addCase(new common.view.tip.DiyMouseTipTest());
		runner.addCase(new common.view.tip.LandInfoTipTest());
		// issue #43：引导与启动杂尾（write-tests 阶段，对 stub 失败）——
		// adobe StringUtil 整类（beginsWith/endsWith 前后缀比对、ltrim/rtrim
		// 的 >32 裁剪集与 U+00A0 边界、replace 手工扫描的跳针/空针语义、
		// remove、stringsAreEqual 大小写两档与 null 相等、stringHasValue）；
		// DisplayUtil 整类（setEnabled 的 hasOwnProperty 门与 filters 无条件
		// 写、copyProperties 选择性拷贝与双真值门、copyXYWH 四键、removeChild
		// 三卫塔回归钉、removeChildByName/At、disableMouse 双分支）；
		// GameGuide 步进纯面（九步坐标表、toggle_water/_stop/前进向/表长
		// 四道门、大小视图偏移与 icon 特加、(-1,-1) 动态锚、dir 朝向变换、
		// 容器缺失抛错、hide/autoHide(0)、tip 懒建只在 WATER_FISH_ITEM 步
		// 挂载）；CursorLayer setPosition 两分支与 remove；UserChangingBar
		// 切换结果分支与 __reload__ 重派发
		runner.addCase(new com.adobe.utils.StringUtilTest());
		runner.addCase(new com.qzone.utils.DisplayUtilTest());
		runner.addCase(new module.GameGuideTest());
		runner.addCase(new framework.layers.CursorLayerTest());
		runner.addCase(new module.load.UserChangingBarTest());
		// issue #44：qui 组件库管理器/工具（write-tests 阶段，对 stub 失败）——
		// FrameTimer 帧驱动语义（ms→帧换算表、frameCount%delay 触发门、
		// setTimeout 单发自清/setInterval 周发/clear 摘表/init 只装一次门、
		// 实例 start/stop/delay/currentCount/repeatCount/reset，FakeStage 钉
		// 30fps 无窗舞台手动派 ENTER_FRAME）；ButtonMaker 状态表（setEnabled
		// 的 mouseEnabled!=门、enable/disable 分支监听与滤镜、ROLL_OVER/
		// ROLL_OUT/MOUSE_DOWN/MOUSE_UP 滤镜轮换、addTarget/removeTarget
		// 标志位）；DragManager 注册表与拖拽事件流（hitArea 名键、父容器
		// MOUSE_MOVE/UP 装拆、LOCATION_CHANGE 的 _draging 门）；
		// EffectManager 无 effect 分支（完成回调透传、登记实例 complete 前置）
		runner.addCase(new com.qzone.qui.utils.FrameTimerTest());
		runner.addCase(new com.qzone.qui.makers.ButtonMakerTest());
		runner.addCase(new com.qzone.qui.managers.DragManagerTest());
		runner.addCase(new com.qzone.qui.managers.EffectManagerTest());
		// issue #45：messages 补缺 PostWindow 公告窗（write-tests 阶段，对
		// stub 失败）——ctor 常量与 param2/3/4 落位（442.1×435.8、windowName
		// SystemPostMsgWindow、param4 边距 3/5/27/5 与 PostWindowBG 守卫分支
		// 保持 Panel 默认）、setData→text 路由（_postText.htmlText 同步）、
		// text/imgUrl 空值守卫、enableBtn 的 _btn null 门与按钮写入、
		// confirmFn 关窗+回调（回调用后不清）、fixSize 只写
		runner.addCase(new common.view.window.PostWindowTest());
		// 新测试文件在这里注册：runner.addCase(new XxxTest());
		// issue #41：farm-basic 窗口框架 9 类（write-tests 阶段，对 stub 失败）——
		// WindowControl 注册表与 open/close 事件语义、WindowLayer 模块托管窗
		// 拒建、Alert/Confirm/AddButton/ValidateCode/RequestError/RedUp 六窗
		// 的数据提取与文案表、UpgradeBlack 的 formatNumber 分组
		runner.addCase(new common.view.window.WindowControlTest());
		runner.addCase(new framework.layers.WindowLayerTest());
		runner.addCase(new common.view.window.AlertWindowTest());
		runner.addCase(new common.view.window.ConfirmWindowTest());
		runner.addCase(new common.view.window.AddButtonWindowTest());
		runner.addCase(new common.view.window.ValidateCodeWindowTest());
		runner.addCase(new common.view.window.RequestErrorWindowTest());
		runner.addCase(new common.view.window.RedUpWindowTest());
		// issue #326（write-tests 阶段，对现状失败）：真实 init() 的
		// requestClass 同步回调时序——onRedBannerLoaded 必须在 init() 和
		// 首次 setData() 都完成后执行（cpp null 字段写崩进程）
		runner.addCase(new common.view.window.RedUpWindowInitTest());
		runner.addCase(new common.view.window.UpgradeBlackWindowTest());
		// issue #264（write-tests 阶段，判别行对现状失败）：StringTools.urlEncode
		// 冒充 AS3 encodeURIComponent 的四处既有调用点扫尾——四处的分享/上传
		// 串拼装按反编译原文（六段拼接、保留字符集 ~!*'() 原样、转义集百分号
		// 三联大写、mod 与 url 间无分隔符的原版缺陷）逐字钉死：UpgradeBlackWindow
		// .onShare（模板分派 + rank 判别注入）、ToolCommand._SaveQuick（picName/
		// picDesc 表驱动）、ResearchModel.shareHandler（五参表驱动）、
		// FarmLandsView.askSharePlane（summary 原文含 ~ 判别）
		runner.addCase(new common.view.window.UpgradeBlackWindowShareTest());
		// issue #56：T3 时间轴行为对拍门禁（write-tests 阶段，对 stub 失败）——
		// 期望侧纯逻辑（tools.TimelineSpec：结构 JSON 解析/键推导（""=主轴、
		// "#<charId>"=无导出名）、多帧过滤、stepsFor=最大帧数、推进契约的
		// currentFrame 序列/帧标签命中序列/循环次数与终点推导）与比对器纯逻辑
		// （tools.TimelineDiff：记录 JSON 解析缺省、四件序列项独立判红（注入
		// 跳帧/抓不动/倒放/提前 stop 各自红且步号准确）、剪辑缺失/多报、
		// 步数不符资产级红、帧事件盲区降级标注（scriptFrames 非空不判红
		// 非假绿、无脚本凭空触发红）、render 定位资产/符号/步/项）。CLI 与
		// format 结构提取器、node 探针按 issue 走 implement 阶段，PR 说明列
		// 复用件清单（StepAnimate.hx 等）
		runner.addCase(new tools.TimelineSpecTest());
		runner.addCase(new tools.TimelineDiffTest());
		// issue #57：T2 资产渲染对拍门禁（write-tests 阶段，对 stub 失败）——
		// 拍点计划纯逻辑（tools.RenderPlan：静态关键帧=起点帧+各标签帧去重
		// 升序、单帧符号也拍起点；播放抽帧=起点/中间/回绕必抽+每隔 k 步、
		// 单帧与零步门、k<1 报错）；容差像素 diff 纯逻辑（tools.PixelDiff：
		// 四通道等权逐像素取最大、边界含的 perPixel/ratio 容差、缺省 0/0
		// 逐字节、尺寸不等哨兵红且容差不救、长度前置校验）；图像内容哈希
		// （tools.RenderHash：MD5 over 规范文本布局钉死、宽高参与、一字节
		// 敏感——基线兼容性哨兵）；基线文件（tools.BaselineFile：
		// asset|symbol|shot 拍点键、JSON 形状与缺省、键升序确定性序列化、
		// source 换源口）；自回归基线比对与聚合报告（tools.RenderDiff：逐
		// 拍点哈希比对、missing/extra 对齐红、注入改坏恰红一处、报告定位
		// 拍点键）。stub 按「stub 归树」规矩放 tools/tools/（implement 原地
		// 填充）；截图探针、node/浏览器通道选型、生成/重建 CLI 按 issue 走
		// implement 阶段
		runner.addCase(new tools.RenderPlanTest());
		runner.addCase(new tools.PixelDiffTest());
		runner.addCase(new tools.RenderHashTest());
		runner.addCase(new tools.BaselineFileTest());
		runner.addCase(new tools.RenderDiffTest());
		// issue #58：帧脚本清查与补偿（write-tests 阶段，对 stub 失败）——
		// 清查器纯逻辑（tools.FrameScriptSurvey：构造器 op 流 → addFrameScript
		// 登记表（多对单调用、四种方法取法形态、0 基实参 → 1 基帧号）、
		// frameN 方法体空体判定（剥 OThis/OScope/调试 op 后无行为 op；未映射
		// op 按实义不猜））；补偿登记表（shim.FrameScriptCompensation：已知
		// 实义帧脚本的 (库, 符号, 帧, 动作) 查表——MaoPaoFlag frame24 文本+
		// stop、RedUp 主轴 frame134 派发 "end"，空体/无脚本键不虚造；注入
		// 自检即删表必红）；RedUp 入库门（UpgradeAnimLibrariesTest：URL 映射
		// RedUp 库名 + libraries.xml + legacy-assets.txt 三不变式，implement
		// 把 swf 入库后转绿）。真工具的 swf → FrameScriptOp 解码（format 3.7.0，
		// DumpAbcMethod 先例）与 SymbolClass.afterAttach / LocalSwfLoader 接线
		// 按 issue 走 implement 阶段
		runner.addCase(new tools.FrameScriptSurveyTest());
		runner.addCase(new shim.FrameScriptCompensationTest());
		// issue #249（write-tests 阶段，对实现前状态失败）：牧场素材收口——
		// 帧脚本补偿登记门（test/fixtures/pasture-frame-scripts.json 1622 行
		// 逐行精确匹配，行内 cite 是部署 swf DoABC 字节码 op 流原文；删掉
		// 任一登记即红，#58 完成标准 3 同款）+ 五族入库对账门（926 件
		// libraries.xml 声明/legacy-assets.txt 行/库 id 唯一 + 不入库件
		// 负断言，逐件出处见测试类头）。动物 mov/stop 上报链断则
		// Animal.hx:467-468 状态机冻住、Product frame2 不补件数文本永不
		// 落上、upgrade frame114 不报 complete 升级收尾链断
		runner.addCase(new shim.PastureFrameScriptCompensationTest());
		runner.addCase(new PastureMaterialLibrariesTest());
		runner.addCase(new UpgradeAnimLibrariesTest());
		// issue #249（review-impl 驳回回归，implement 补）：补偿动作执行
		// 通道门（test/shim/FrameScriptCompensationChannelTest——驱动 run()
		// 跑真登记行，不是只对查表数据断言）：SetText/InitSelfProp 的动态
		// 属性读写必须同通道（写 ClipProps 侧表、读也得查侧表），
		// farmui_full MaoPaoFlag 的声明字段分支同时保住；把 SetText 读
		// 通道退回 childOf-only 即红
		runner.addCase(new shim.FrameScriptCompensationChannelTest());
		// issue #59：T1 视觉升级——场景视觉对拍（write-tests 阶段，对 stub
		// 失败）——连拍规格判定纯逻辑（tools.SceneShotPlan：检查点
		// screenshot/burst 声明解析与校验、未声明的默认单张、场景级逐步
		// 拍法）；能量曲线计算（tools.MotionEnergy：相邻帧像素变化量时间
		// 序列＝PixelDiff.differing 计数语义、冻住全零、尺寸/长度数据错先
		// 炸）；两级判定（tools.SceneShotDiff：逐张容差 diff＋曲线 diff、
		// 长度不齐哨兵红、记录与声明对齐门 recordMatches）。截图通道
		// （复用 #57 探路结论）、场景清单补视觉检查点、基线生成/重建按
		// issue 走 implement 阶段
		runner.addCase(new tools.SceneShotPlanTest());
		runner.addCase(new tools.MotionEnergyTest());
		runner.addCase(new tools.SceneShotDiffTest());
		// issue #61：cpp typer 全量扫描固化（write-tests 阶段，对 stub 失败）——
		// 临时 hxml 变换纯逻辑（tools.CppTyperPlan：-main/-js 行删、html5 专属
		// -D 按名删（#18 点名 + #18/#29「等」的 2026-11-25 实测补齐）、第 4 个
		// 起 --macro 删、末尾追加 -cpp + include('', true, ['mx.core.mx_internal'],
		// ['src'])，其余逐字透传；golden 两侧 = 实测判据绿的 debug.hxml/扫描
		// hxml 快照）；haxe 输出判据（tools.CppTyperVerdict：判据尾巴＝末两个
		// 非空行恰为 hxcpp 未装 + Build failed、命中＝定位行/引用链行/未知
		// Error 行打全不截断不去重、无尾巴必红——0 输出 no-compilation 形态与
		// 裸模块名形态（#29）都不许绿）。执行脚本 tools/scan_cpp_typer.sh
		// （读 debug.hxml、mktemp、调 haxe）按 issue 走 implement 阶段
		runner.addCase(new tools.CppTyperPlanTest());
		runner.addCase(new tools.CppTyperVerdictTest());
		// issue #65：help.swf 新手引导（write-tests 阶段，对 stub 失败）——
		// help0316_fla 六类纯面：MainTimeline.frame1 初态（仅 page1 可见 +
		// closeButton1 隐藏）、next/pre 翻页矩阵（五页全隐后单页落点，
		// 含 nextClick 无 page5 分支/preClick 无 page1 分支的全隐落空）、
		// 连续翻页与全链点击（页类转发 → MainTimeline 翻页 → closeButton2
		// 的 closeEvent bubbles=true 冒到根——WelcomeView 收尾链）、
		// MainTimeline.closeButtonClick 的非冒泡 closeEvent（对照 page5 的
		// bubbles=true，别抄错位）；页类 frame1 的按钮接线（CLICK → 裸串
		// 事件转发恰一发、bubbles 极性、page5 closeEvent 冒泡到父级）。
		// 接线胶水（content 驱动 5 页与按钮——具名子件/SymbolClass 取符号
		// 按 implement 验证择一）与 41 个 DefineEditText 的文字渲染（cpp
		// TextEngine，根因 B）按 issue 走 implement 阶段 + CI 门禁
		runner.addCase(new help0316_fla.MainTimelineTest());
		runner.addCase(new help0316_fla.PagesTest());
		// issue #63：基类 m_view/m_model（Dynamic）读写盲区补扫（write-tests
		// 阶段，对 stub 失败）——scan_dyn_writes 基类扩展纯逻辑
		// （tools.DynWriteScan）：collect 基类 Dynamic 字段收集（m_view/
		// m_model 收、m_module 非 Dynamic 不收，出处 framework/base/
		// Controller.hx:12-14）、基类字段读/写命中形态矩阵（write `=<非=>`/
		// read 其余字段接触/this. 前缀/对象字面量值位；null 判、对字段本身
		// 赋值、方法调用、cast 不命中）、#62 回归锚点（527fdc0a^ 修复前
		// WaterController.hx:366 m_view.x 必中、527fdc0a 修复后零基类命中——
		// issue 验收原文样例，fixture 为两版 git 原样快照）、既有写检测
		// 通道保留（局部 Dynamic 变量字段写不受影响）。extends 链跨文件装
		// 配/已知名单兜底与 scan_dyn_writes.py 脚本侧接线按 issue 走
		// implement 阶段
		runner.addCase(new tools.BaseFieldScanTest());
		// issue #64：cpp linux 启动冒烟（write-tests 阶段，对 stub 失败）——
		// 冒烟断言判定纯逻辑（tools.BootSmokeVerdict）：三断言全过才绿
		// （后端探活先行/15 秒进程存活/日志无 Invalid field+Uncaught
		// exception+Called from 三标记）、「后端没起」归账不冒充 app 红、
		// red 样例形态（Invalid field:x + Called from WaterController::
		// initialze 两行证据原序原样）、失败输出 tail 末 80 行边界含与
		// 单行不截断。xvfb 起二进制/kill -0/curl 后端/timeout 兜底与
		// tools/cpp-boot-smoke.sh 脚本侧接线按 issue 走 implement 阶段。
		// 环境变量基址入口纯逻辑（shim.SwfUrlBase.resolveCpp）：
		// QFARM_BASE_URL 非空 + 相对 *.php → <base>/home/qqfarm/core/<url>
		// （build.sh:40 部署事实），base 缺位行为不变、绝对/根相对/非 php
		// 原样；读环境变量与合并点接线归 implement
		runner.addCase(new tools.BootSmokeVerdictTest());
		runner.addCase(new shim.SwfUrlBaseCppTest());
		// issue #67：普查待分诊桶三件（gifts_v_11/farmui_full_v_40/farmui1_v_42）
		// 加载链考证定级（write-tests 阶段，结论文件不存在/family reason 占位
		// 而失败）——研究任务的验收门：三件各自的「引用出处 → 活跃/非活跃 →
		// 定级建议」结论要素（nc_main.php:22/:11 与 mc_main.php:21 引用行、
		// ModuleFreeGift 反射链、freegifts visible 表与 gift_send 白名单缺位、
		// farmui_full 207 DoABC 的 stub/帧脚本族定性与 #58 对齐、farmui1
		// 农场侧排查结论）、「未验证」必须带卡点说明、baseline 匹配口径不动。
		// 考证结论的落点：farmui1 写进 mc/main/* 族 reason（issue 点名更新
		// 的唯一在账条目）；gifts/farmui_full 已在 main_swfs 无账可写，
		// 结论按 test/** append-only 落新文件 test/Issue67TriageNotes.hx
		// （纯 const 字符串类，implement 新建即转绿）
		runner.addCase(new SwfTriageBaselineTest());
		// issue #68：农场侧 17 件无归属带代码 swf 加载链考证定级（write-tests
		// 阶段，结论文件 src/Issue68TriageNotes.hx 空串 stub 不转绿）——研究任务
		// 的验收门：17 件全覆盖（键集合恰 17、每件非空）、「引用出处 → 活跃/
		// 非活跃 → 定级建议」要素齐全（nc_addon.php:121/:128/:288/:289 与
		// plugins 节锚点、happyfarm3 FarmLite.as:366 lite_ui 预加载器硬引用、
		// main3 module/recall 模块链）、行号级出处可核对、「未验证」必须带
		// 卡点说明、五件未定位引用项与插件三兄弟的「零引用或链路」收口、
		// freegift/monthEnd 版本漂移与窗口过期点名项。结论落点是产品交付物
		// （非测试零件）：17 件均已进 main_swfs 无 baseline 账可写，按 stub
		// 归树规矩落 src/Issue68TriageNotes.hx（write-tests 建空串 stub，
		// implement 原地填即转绿——src/ 不受 test/** append-only 约束）
		runner.addCase(new Issue68TriageTest());
		// issue #70：机器门收口两件——test/** 禁 throw-stub 扫描（#56 僵尸
		// stub 归树规矩的差集报警）与跨树重复模块路径扫描（-cp tools 后
		// 三棵树共享包空间的静默遮蔽枚举）。write-tests 阶段对 stub 失败；
		// 被测是纯逻辑（行集→命中/冲突），走目录/exit 码/接线归 implement
		// 的脚本侧（tools/scan_test_stubs.py / scan_module_paths.py）
		runner.addCase(new tools.TestStubScanTest());
		runner.addCase(new tools.ModulePathScanTest());
		// issue #77：新手引导真机文字残留（#65 后续，write-tests 阶段，对
		// 带盲区的现行 HelpGuideWiring 失败）——range 补洞的两个盲区：
		// walk 下钻 SimpleButton 四态子树（9 个 DefineEditText 真例化在按钮
		// up/over/down 状态 sprite 里，非死符号）、attach 后第一个
		// ENTER_FRAME 一次性重放（真机 41 条告警 = 修复在真实加载流一条未
		// 生效）；fixture（test/fixtures/help-fields.json）钉死 41 字段的
		// HTML 原文与 32 直挂 + 9 按钮状态的挂载账（提取自
		// legacy/decompiled/help/swf.xml）。node 真实流测试与真机复验按
		// issue 走 implement 阶段 + owner
		runner.addCase(new shim.HelpGuideWiringTest());
		// issue #83：swf-inventory 生成器手写增补保留逻辑（决策点 a：同
		// path 条目的手写键在再生成后存活——#30 四条 code 块被 399a5faa CI
		// 再生成抹掉、无测试钉住无人察觉的收口）。write-tests 阶段对 stub
		// 失败；被测是 JSON 文本进→出的纯逻辑（tools.SwfInventoryMerge，
		// stub 在 tools/tools/ 归树），读文件/写回/接线归 implement 与人裁
		// 决的脚本侧
		runner.addCase(new tools.SwfInventoryMergeTest());
		// issue #95：swf-inventory 保留判式接线（write-tests 阶段，对 stub
		// 失败）——#83 判式零调用（#95 背景实锤「全仓引用 SwfInventoryMerge
		// 的只有判式本体、测试、handbook 页」）的收口两片的纯逻辑面：
		// 再生成对账门判式（tools.SwfInventoryReconcile：再生成前后手写键
		// 集合对账三缺口态 missing_entry/missing_key/altered、单文件自检
		// duplicate_path/null 值、生成器接线静态对账 wiring_missing——
		// 「任何已登记手写块消失即红」，#83 完成标准「死了无人察觉不再可
		// 能」的判式落点）与 runner 进程面契约（tools.SwfInventoryMergeRun
		// 的三文件位参回路、keep 报告行进 stdout、退出码三态 0/1/2、写回
		// json.dump 形态——#95「runner 随接线同做，不拆」）。scripts/、
		// checks/、.github/ 人管侧接线 edit 归 implement + 人（#95「执行
		// 模式与路由」节）
		runner.addCase(new tools.SwfInventoryReconcileTest());
		runner.addCase(new tools.SwfInventoryMergeRunTest());
		// issue #94：T2/T3 门禁接线（write-tests 阶段，对 stub 失败）——
		// CI wrapper 判定纯逻辑（tools.CiGatesVerdict）：退出码分流（0 绿/
		// 1 红/2 基建坏、未声明码归基建、基建坏也判 CI 红但行里标注「gate
		// 基建问题非渲染回归」）、两闸独立不拖累（一闸基建坏不埋另一闸
		// 红行；基建坏不吐陈旧报告红行）、报告红行提取进 step 日志（T2
		// 拍点键三形 + T3 跑偏行 + 资产错误行；降级/通过/统计行不进）、
		// 红≠一律修的豁免面（登记条目按闸按清单路径整串匹配、错误行不可
		// 豁免、看不见红的 exit 1 照红、报告红行压过退出码绿）。豁免
		// 登记表（tools.GateExemptions）：farmui1_v_42@T3 偏差候选带裁决
		// 记录（T3 唯一诚实红，豁免后全量对拍出绿）。wrapper 跑双闸/读
		// 报告/两闸 --self-check 同跑或省略理由、.github/ 人管线按 issue
		// 走 implement 阶段 + 人
		runner.addCase(new tools.CiGatesVerdictTest());
		runner.addCase(new tools.GateExemptionsTest());
		// issue #86：牧场库底座（write-tests 阶段，对 stub 失败）——LipiUI
		// 组件库/第三方库/Flex 资产类四件纯逻辑面：Base64Encoder（编码块
		// 数学、窗口尾提前成块、76 字符换行与 newLine 静态、drain/reset/
		// flush 流转、encodeBytes 的 :70 绝对下标窗口与 position 保存还原、
		// 32767 buffer 翻档结构断言）；SHA1（三入口、ASCII==标准向量、
		// charCodeAt 码元面、digest 标准（大端）字节序副本、hashToBase64
		// == 常规 base64(digest)——AS3 ByteArray 缺省 BIG_ENDIAN，openfl
		// 平台差异由 implement 显式钉大端、hashBytes position 保存还原）；
		// NumbericStepper 步进边界（min/max/
		// NaN 钳制与 :58 选区分支、updateSpinBtns 钮位翻转、disable 三分支
		// 位标志、滚轮/点击步进出界钳回、numTextChange 双派发、focusOut
		// 拉回）；SimpleCollection（bg 首装/换装层级与尺寸写透、width/
		// height 覆写字段初值 100）。LipiUI 其余显示面、JPGEncoder/
		// HTTPRequest/FileLoader/RightMenu/snowkit 等按 issue 走 implement
		// 阶段；R12 StartSound 探路归 implement + owner
		runner.addCase(new mx.utils.Base64EncoderTest());
		runner.addCase(new com.adobe.crypto.SHA1Test());
		runner.addCase(new com.minutes.ui.control.NumbericStepperTest());
		runner.addCase(new com.minutes.ui.collections.SimpleCollectionTest());
		// issue #87（write-tests 阶段，对 stub 失败）：牧场网络与数据层——
		// GetCropID id↔名称/URL 拼装与 INI XML 查询（fixture mc-ini.xml）、
		// FBridge 网栈（RequestManager 熔断/文案、FeartureManager 灰度分桶、
		// FRequest lastRequest 与 httpUrl 转发）、mc.model（MainData 公式与
		// 好友过滤、TinItemsData 重映射与旋转、OpenControl 时间窗）、通用
		// 窗件（AlertWindow/ConfirmWindow/HtmlTextWindow 布局、MaterialProxy
		// 跳过守卫）、光标（Cursor 派发、CursorClassLib 注册表、CursorTool
		// ctor）、飘字 Float 派发、GameProxy me 真值表、MouseTip 定位
		runner.addCase(new mc.view.farm.GetCropIDTest());
		runner.addCase(new mc.fBridge.FRequestTest());
		// issue #409（write-tests 阶段，对 throw stub 失败）：[flaky 测试]
		// FRequestTest 墙钟耦合收口——装饰段非零定点断言（farmTime/
		// pastureKey 锚 1700000000）对 get_serverTime 的 getTimer 漂移项
		// 竞态（#396 判定；#354 同族但 0 纯分支锚钉不了非零定点数）。
		// 确定性重造 FRequestDecorationTimeTest：计时器读取注入面
		// shim.ServerTimeClock（受控钟钉住后 setter 落位与 getter 漂移同
		// 钟源、窗恒为零，断言值仍钉具体数；受控钟改钉推进 n 整秒的边界
		// 场景自证被测路径读的确实是受控钟、不再碰真实钟）；定点断言从
		// FRequestTest 迁出、其 setup 改钉 0 纯分支（// changed for #409）
		runner.addCase(new mc.fBridge.FRequestDecorationTimeTest());
		runner.addCase(new mc.fBridge.RequestManagerTest());
		runner.addCase(new mc.fBridge.FeartureManagerTest());
		runner.addCase(new mc.model.MainDataTest());
		runner.addCase(new mc.model.TinItemsDataTest());
		runner.addCase(new mc.model.OpenControlTest());
		runner.addCase(new mc.model.DiyDataTest());
		runner.addCase(new mc.model.FarmDataTest());
		runner.addCase(new mc.model.TaskDataTest());
		runner.addCase(new mc.model.ProductDataTest());
		runner.addCase(new mc.view.common.AlertWindowTest());
		runner.addCase(new mc.view.common.ConfirmWindowTest());
		runner.addCase(new mc.view.common.HtmlTextWindowTest());
		runner.addCase(new mc.view.common.MaterialProxyTest());
		runner.addCase(new mc.view.common.HListTest());
		runner.addCase(new mc.view.common.LanguageTest());
		runner.addCase(new mc.view.common.MoneyIconTest());
		runner.addCase(new mc.view.main.cursor.CursorTest());
		runner.addCase(new mc.view.main.cursor.CursorClassLibTest());
		runner.addCase(new mc.view.main.cursor.CursorToolTest());
		runner.addCase(new mc.view.main.floating.FloatTest());
		runner.addCase(new mc.view.main.tip.MouseTipTest());
		runner.addCase(new mc.view.main.game.ValidateCodeWindowTest());
		runner.addCase(new mc.view.main.windowControl.WindowClassLibTest());
		runner.addCase(new mc.view.proxy.GameProxyTest());
		runner.addCase(new mc.view.CropLoaderTest());
		runner.addCase(new mc.view.WindowsManagerTest());
		runner.addCase(new mc.api.AppHelperTest());
		// issue #88（write-tests 阶段，对 stub 失败）：牧场命令层——
		// TaskCommand cgi_up_task 接任务拼装与 currentTask 写面；
		// DonateAnimalCommand 状态守卫/确认窗 price/2 文案/cgi_donate_animal
		// 串行闸与应答分派；ToolCommand 队形 mod 转发/whistleData 写面/
		// checkSameDay；DiyItemCommand 验价 payitem 公式/open==1 双通道/
		// forDNA 原位重发/buyDiyFn 文案模板；TinItemCommand 三键拼装/
		// 双通道验价/buyTool 三分支/buyToolFn2 hunter 写面；FarmCommand
		// 喂食罐头拍蚊扫便偷取收获的守卫与拼装/getUserSeedFn tId 重映射/
		// requestNum 字面量 bug；MainCommand 任务推进/checkParade 队形/
		// 排序比较器/出售买入聊天日志 DIY CFT/addReward 键名 bug；
		// ModuleManager 静态时间窗与 ids trim 解码
		runner.addCase(new mc.control.TaskCommandTest());
		runner.addCase(new mc.control.DonateAnimalCommandTest());
		runner.addCase(new mc.control.ToolCommandTest());
		runner.addCase(new mc.control.ToolCommandSaveQuickTest()); // issue #264（见上）
		runner.addCase(new mc.control.DiyItemCommandTest());
		runner.addCase(new mc.control.TinItemCommandTest());
		runner.addCase(new mc.control.FarmCommandTest());
		runner.addCase(new mc.control.MainCommandTest());
		runner.addCase(new mc.control.ModuleManagerTest());
		// issue #89（write-tests 阶段，对 stub 失败）：牧场商店窗族——
		// ShopWindow 页签派单/seedInfo 过滤排序/getStringWidth；ShopSeedWindow
		// 购买数推算/价格合成/buySeed 派单；ShopToolWindow 黄钻折价/牧草
		// 上限/buyTool 派单；ShopTinWindow 明细文本/财付通折价/setprice 电台
		// 与验价；ShopDiyWindow 四电台分派/cgi_buy_item/验价；CropItem
		// 三态四参数表+事件转发/开窗；PreviewBackWindow 取消预览三段链；
		// 瓦件容器 ShopSeedTile 窝棚提示/排版/开窗、ShopTinTile appid 分缓存/
		// 过滤迁移/开窗、ShopToolTile/ShopDiyTile 开窗、TinItem/ToolItem/
		// ShopDiyItem 事件转发与「已购买」遮罩状态机
		runner.addCase(new mc.view.main.window.shop.ShopWindowTest());
		runner.addCase(new mc.view.main.window.shop.ShopSeedWindowTest());
		runner.addCase(new mc.view.main.window.shop.ShopToolWindowTest());
		runner.addCase(new mc.view.main.window.shop.ShopTinWindowTest());
		runner.addCase(new mc.view.main.window.shop.ShopDiyWindowTest());
		runner.addCase(new mc.view.main.window.shop.ErrorTextTest());
		runner.addCase(new mc.view.main.window.shop.CropItemTest());
		runner.addCase(new mc.view.main.window.shop.PreviewBackWindowTest());
		runner.addCase(new mc.view.main.window.shop.ShopSeedTileTest());
		runner.addCase(new mc.view.main.window.shop.ShopTinTileTest());
		runner.addCase(new mc.view.main.window.shop.ShopToolTileTest());
		runner.addCase(new mc.view.main.window.shop.ShopDiyTileTest());
		runner.addCase(new mc.view.main.window.shop.TinItemTest());
		runner.addCase(new mc.view.main.window.shop.ToolItemTest());
		runner.addCase(new mc.view.main.window.shop.ShopDiyItemTest());
		// issue #90（write-tests 阶段，对 stub 失败）：牧场仓库/DIY/升级/
		// 任务窗族——WarehouseWindow 页签派单/首开序列/页签宽；ProductTile
		// 锁跳过总价/显隐；CubsTile 键位改写/type==9 过滤无回落/半价总价；
		// MaterialTile isLock 跳过/全价总价/childClick 窗型分流/allSellFn
		// cIds 收集；SellCropWindow 收入公式/派单分流/锁态门/锁四件
		runner.addCase(new mc.view.main.window.warehouse.WarehouseWindowTest());
		runner.addCase(new mc.view.main.window.warehouse.WarehouseProductTileTest());
		runner.addCase(new mc.view.main.window.warehouse.WarehouseCubsTileTest());
		runner.addCase(new mc.view.main.window.warehouse.WarehouseMaterialTileTest());
		runner.addCase(new mc.view.main.window.warehouse.SellCropWindowTest());
		runner.addCase(new mc.view.main.window.warehouse.SellCubWindowTest());
		runner.addCase(new mc.view.main.window.warehouse.SellCubSureWinTest());
		runner.addCase(new mc.view.main.window.warehouse.SellAllCubWinTest());
		runner.addCase(new mc.view.main.window.warehouse.SellCrystalWindowTest());
		runner.addCase(new mc.view.main.window.warehouse.FruitItemTest());
		runner.addCase(new mc.view.main.window.warehouse.CubItemTest());
		// issue #90 diy 族——DiyWindow 页签分派/tabSelected 手动补发；
		// DiyTile 当前装扮首项选择/yellowtype 过滤空滤回落（与 CubsTile
		// 相反）；MyDiy activeItem 派单/行高公式/商店跳转/currentDiy 互斥
		// 写；DiyItem used currentDiy 闸/补零日期/无限期提示；HunterItem
		// used 无闸/无补零日期；HunterTile 点击三分支与确认链 deferred
		runner.addCase(new mc.view.main.window.diy.DiyWindowTest());
		runner.addCase(new mc.view.main.window.diy.DiyTileTest());
		runner.addCase(new mc.view.main.window.diy.MyDiyTest());
		runner.addCase(new mc.view.main.window.diy.DiyItemTest());
		runner.addCase(new mc.view.main.window.diy.HunterItemTest());
		runner.addCase(new mc.view.main.window.diy.HunterTileTest());
		// issue #90 levelup 族——AlignUtils int 截断对齐/超限缩放；
		// LevelUpModel 四表逐字/黄钻判式/常量 URL；LevelUpWindow 窝棚
		// index+1 命中拼块/种子四条件过滤/字号纵偏三档/双就绪四态；
		// DenShedItemRender 窝棚文案逐字/科研-8 减位/8 级边界；
		// SeedItemRender proxy 三件套/HouseIcon1/2 窝棚分流/GAP_ROW；
		// LevelUpModule while 逐级开窗发帖计数
		runner.addCase(new mc.view.main.levelup.AlignUtilsTest());
		runner.addCase(new mc.view.main.levelup.LevelUpModelTest());
		runner.addCase(new mc.view.main.levelup.LevelUpWindowTest());
		runner.addCase(new mc.view.main.levelup.DenShedItemRenderTest());
		runner.addCase(new mc.view.main.levelup.SeedItemRenderTest());
		runner.addCase(new mc.view.main.levelup.LevelUpModuleTest());
		// issue #90 task 族——Task 双按钮排布数学/缺省值八件/缓存语义/
		// floor 居中/operation fun 门；LevelAndExperience ctor 预置单钮
		// 形态/LevelAndExperienss 双 s 素材名/缓存不直入树
		runner.addCase(new mc.view.main.task.TaskTest());
		runner.addCase(new mc.view.main.task.LevelAndExperienceTest());

		// issue #91（write-tests 阶段，对 stub 失败）：牧场动物与地块/
		// 科研所族——Animal 游走速度算术与方位映射/早退闸、AnimalManager
		// getTime 格式化/animals 时钟派发/clearAll、HunterInfo 工资倒计
		// 天时分段 html 与 mY 上抬 70；AnimalInfo 成长碎片 h 吞秒/状态
		// 文案分支/growBar 宽度、ProductInfo name 五分支 html 与生产中
		// 无 br 追加、ClockOperateFloating start 起/闭双闸；ResearchModel
		// endTimeDate 三式/槽位判式/setHGNum 事件序/请求键集/openFirstBox
		// 三闸/常量表逐字、ResearchController payitem 拼装/应答链、
		// ResearchWin 倒计时递减/沙漏分拣/槽回填/沙漏扣时与用尽/价值
		// 产量公式/reclaimPay 应答分派、ResearchAnimalWin 等级×金币×
		// 槽位三闸
		runner.addCase(new mc.view.farm.animals.AnimalTest());
		runner.addCase(new mc.view.farm.animals.AnimalManagerTest());
		runner.addCase(new mc.view.farm.animals.HunterInfoTest());
		runner.addCase(new mc.view.farm.land.AnimalInfoTest());
		runner.addCase(new mc.view.farm.land.ProductInfoTest());
		runner.addCase(new mc.view.farm.land.ClockOperateFloatingTest());
		runner.addCase(new mc.view.farm.research.ResearchModelTest());
		runner.addCase(new mc.view.farm.research.ResearchModelShareTest()); // issue #264（见上）
		runner.addCase(new mc.view.farm.research.ResearchControllerTest());
		runner.addCase(new mc.view.farm.research.ResearchWinTest());
		runner.addCase(new mc.view.farm.research.ResearchAnimalWinTest());

		// issue #107（write-tests 阶段，对 stub 失败）：scale9Grid 皮肤符号
		// 渲染修复的分区坐标纯逻辑（shim.Scale9Skin.slices——九宫格分区数学：
		// PanelSkin/ButtonSkin/ButtonOrange 按窗/按钮目标尺寸的 9 片 src/dst
		// 矩形、恒等目标 dst==src、单轴独立、无 grid（PanelCloseButton 对照）
		// 返回 null）。软画布像素/窗底板可见按 issue 走 implement 的 node
		// 探针 + CI web-smoke/场景对拍
		runner.addCase(new shim.Scale9SkinTest());
		// issue #107（review-impl round 2 回流）：压缩分支表驱动覆盖已并进
		// 上面的 Scale9SkinTest（ExpBlue 低百分比 X 压缩/双轴压缩/Y 单轴/
		// 边条和边界）；本用例钉补偿后皮肤的交互命中契约——双 false 的宿主
		// 让按钮 padding 与窗口皮肤区点击穿透（openfl DisplayObjectContainer
		// .hx:814 早退），现状对 implement 失败
		runner.addCase(new shim.Scale9SkinHitTest());

		// issue #323（write-tests 阶段，对 stub 失败）：滚动条皮肤符号的
		// 摆放矩阵丢失——AnimateTimeline 吸收 shape 子件时丢矩阵，
		// VScrollBarThumb 以未旋转 65×14 参与九宫格补偿（歪 + 到不了底）。
		// 本用例钉「吸收子件 bounds × 摆放矩阵」的摆放后 bounds 纯几何
		//（shim.Scale9Skin.placedChildBounds stub）+ 629 真参数的九片 src
		// 在栅格化位图内的验收包含判定；渲染面走 CI web-smoke/场景对拍
		runner.addCase(new shim.Scale9SkinPlacedBoundsTest());

		// issue #478（write-tests 阶段，对现状失败）：九宫格补偿的三处全局
		// 登记（states/compensated 静态表 + 实例级 ENTER_FRAME）只在舞台
		// 期间存活——上舞台登记一次、下舞台三处全清、再上恢复；离屏改宽
		// 高不再有帧广播兜底，离屏直绘消费者（TweenEffect.getSnap/
		// Scale9RenderProbe）改走 relayoutNow 显式重排。本门钉登记生命
		// 周期/20 循环不增不叠/100 实例归零/离屏改宽回舞台立即新铺装/
		// 遍历中离场不漏其余实例/重复补偿检测切换；漏内存量测面归
		// scripts/android/repeat.py 真机（容器内不可跑）
		runner.addCase(new shim.Scale9SkinStageRegistrationTest());

		// issue #92（write-tests 阶段，对 stub 失败）：牧场场景装配——
		// WhistleManager 队形阵列/排序 quirks/落位跳过链/MAO_PAO 派发、
		// ToolBar 光标路由往返开关与野兽闸早退/setPosition 步进、
		// ToolsPack 四件路由/me 双面显隐/paradeError 灰化、PackBar
		// normal/tool 过滤/好友三件锁/牧草窗与 CursorTool 分流/
		// selectMuCao 发帖/幼仔数量递减清零摘除、SelectWindow 步进封顶
		// 与锁文案、PackItem 瓦片 id 取位与锁滤镜、BuyFoodWindow 高价
		// 买窗封顶与金币不足链、WhistleToolWindow 五队形只数闸/生产闸/
		// 欢迎语 18 字闸/selectWhistle==0 尾覆写/setWhistle 发帖、
		// DiyScene 私有窝棚限容表与 nongliang 串 + QD 支付链 open
		// 宽松等值闸、InsectScene killInsect 的 addExp 文本强转。
		// CancelViewWindow 不进纯逻辑测试：confirmButtonClick 的还原链
		// 是 `new WhistleToolWindow()` 真构造 + WControl.open 开窗 +
		// WhistleManager.stop 的窗编排（CancelViewWindow.as:54-78），
		// 逐字直译后无参数拼装/数值公式/JSON 解析类钉点；DiyScene 主体
		// 同理（装饰摆放/动画/开窗——CI 场景连拍门禁承接），仅其表驱动
		// 纯函数与 QD 支付链拼装面经 DiySceneTest 覆盖
		runner.addCase(new mc.view.farm.WhistleManagerTest());
		runner.addCase(new mc.view.farm.ToolBarTest());
		runner.addCase(new mc.view.farm.toolsPack.ToolsPackTest());
		runner.addCase(new mc.view.farm.packBar.PackBarTest());
		runner.addCase(new mc.view.farm.packBar.SelectWindowTest());
		runner.addCase(new mc.view.farm.packBar.PackItemTest());
		runner.addCase(new mc.view.farm.packBar.BuyFoodWindowTest());
		runner.addCase(new mc.view.main.window.tool.WhistleToolWindowTest());
		runner.addCase(new mc.view.farm.DiySceneTest());
		runner.addCase(new mc.view.farm.InsectSceneTest());
		// issue #93（write-tests 阶段，对 stub 失败）：牧场主界面与入口
		// 接线——McAPI 的 INI postUrl 三通道分流/getURL 野生物件 URL 拼装/
		// mainData 三事件改名转发/reloadUserSeed 恒真；Debug 的 send 枢纽
		// 连接串拼装/operation 路由/域许可与监听器闩/allowLog 闸；根包
		// VersionUtil 的构建号推导与右键菜单项装配；Friend 的用户名宽度
		// 截断/yellow 化零/userlevel 分档/setMC 灰化；PaginationFriend 的
		// 页码 setter 使能表/翻页四路闸与载荷/shrinkage 拦窗与翻面/show
		// null 掷错/ctor 类闸/refurbish 的 showFriendPage 写回与 refresh
		// 两键分流；FriendLayer 的 refurbish 节流闸（时间窗×计数闸与重置）/
		// REFURBISH·REFURBISH2 分流/滚轮方向分支/shrinkage 展开首拉门闩/
		// 翻页串门委托映射；NumAnimation 的 20% 收敛与三态写入；ExpBar
		// 的 112*(percent*0.01) 宽度公式与黄条优先支；PropertyText 的
		// goldValue 负数钳 0（**对现行实现即转绿**——#90 已越权报备充
		// 真身，本用例是补钉防回归，见测试类头）；AddMoneyFloating 的
		// 正负号前缀分支（int() 截断判定 quirks）；NewIconTip 的四件载荷
		// 装配与 ViewEvent 派发。
		// 不进纯逻辑测试的面：Master2/Pasture 启动链（addChild 序与单例
		// 接线是 CI 场景对拍门禁的验收面，无参数拼装/公式/JSON 解析类钉
		// 点）；TaskLayer/WindowLayer/窗口框架（窗编排与动画——CI 承接）；
		// HeadToolBar/HeadBar/PersonInfo/Level/NameText（素材子件坐标与
		// 文本直通赋值）；ExpBar 的 addBar 素材装配链与 exp/nextExp 直通
		// 文本、AddMoneyFloating 的 start 帧驱动闸与 ctor 素材链（CI 时间
		// 轴对拍承接）；MyIconBar/FriendInfo/LeftInfo/InformationIcon/
		// REGiftWindow（ExternalInterface 外链与图标显隐直通）；HelpWindow
		// （Loader 链与 stage 度量居中——显示对象与素材度量门禁）；
		// NewIconTipLayer（Timer 计数与素材剪辑落位）；Master2_EMBED_FONT_A/
		// VersionUtil_versionXml（数据资产类——VersionUtil_versionXml 的
		// 字节内容经 VersionUtilTest 的派生串间接钉住）；Friend 的 icon
		// Loader 链/vip 位图装配与 PaginationFriend 的 show/add 瓦件装配
		// （素材与 LipiCanvas 容器链，CI 承接）；FriendLayer 的 effHandler
		// 伸缩缓动（读 stage.stageWidth——无舞台无钉点）、createPagination
		// Friend/onAddedToStage（素材装配与 stage 落位链）、friendChange
		// （转发 show 瓦件装配链）。
		runner.addCase(new McAPITest());
		runner.addCase(new DebugTest());
		runner.addCase(new VersionUtilTest());
		runner.addCase(new mc.view.main.friend.FriendTest());
		runner.addCase(new mc.view.main.friend.PaginationFriendTest());
		runner.addCase(new mc.view.main.friend.FriendLayerTest());
		runner.addCase(new mc.view.main.head.NumAnimationTest());
		runner.addCase(new mc.view.main.head.ExpBarTest());
		runner.addCase(new mc.view.main.head.PropertyTextTest());
		runner.addCase(new mc.view.main.head.AddMoneyFloatingTest());
		runner.addCase(new mc.view.newicontip.NewIconTipTest());
		// issue #111（write-tests 阶段，对现行实现失败）：收获/附属飘字
		// 修复的先红测试——onHarvestData 的飘字 payload 构造（三态类型分派
		// HAC/HAP/HA + 落点坐标取地块全局位 + 五键逐字面，#110 探针归因
		// 的坐标变换断点：m_items 经 Array<Dynamic> 裸读 x/y 不触发 openfl
		// 访问器，js 上 NaN 落点 (0,0)；按原版语义断言，修正落地前保持
		// 红——FarmLandModelTest isAllGoldLand 先例）；FloatingLayer 注册表
		// 反射实例化→挂树链（#110 归因点（a）的持绿护网钉）；收获步连拍
		// 能量曲线每点 > 0 的场景判定层（plant.json:56 契约 +
		// HarvestAnimation.as:55-64，对现行基线即绿的回归护网）
		runner.addCase(new module.mainScene.farmLand.FarmLandsViewHarvestFloatTest());
		runner.addCase(new module.mainScene.farmLand.FarmLandsViewSharePlaneTest()); // issue #264（见上）
		// issue #497（write-tests 阶段，对修复前实现失败——onReGetOutput/
		// onGetOutput 从不触发重扫，星标只靠 PC 鼠标移动碰巧带出）：产量
		// 回包后重扫放收获提醒的集成契约——首块回包触发 EVENT_SHOW_PICK_ICON
		// 重扫并落第一块可摘地、第二块回包已放置则永不重放（扫序对抗：
		// land3 先回、land0 扫序在前）、种子/化肥/农药/铲子在手只放星标
		// 不抢工具、空手/箭头按既有规则换收获手、健康模式/welcomeMode/
		// 好友农场既有规则不被动、切农场/重载两场景陈旧回包不触发（请求
		// 体经 buildCommonPostParams 现场戳取保持机制中立，对照臂身份吻合
		// 正常触发）、getOutput rsp→pickCall→pickPlaced 审计行序；初始化
		// 零产量扫描不放（禁忌下界）与产量已知当场放置两条现状即绿护网
		runner.addCase(new module.mainScene.farmLand.FarmLandPickReminderTest());
		runner.addCase(new framework.layers.FloatingLayerTest());
		runner.addCase(new HarvestBurstCurveContractTest());
		// issue #112（write-tests 阶段，除注明外对现状失败）：收获附属动画
		// 场景扩容——金币/经验飘字与一键收获连拍。PersonInfo.onAccountInfoChanged
		// 差值→openFloat 分派钉（附属飘字 payload 三键逐字，PersonInfo.as:506/
		// :518——回归护网对现行实现即绿）；plant 收获步的区域能量契约（issue
		// 给定 x80-420/y10-80 区「连拍前两张必须有能量」的机器钉——region
		// 声明/回声/regionCurve 都不存在，红）；一键收获场景扩容三件套
		//（harvest-all 场景/fixtures/基线都不存在，红）；区域能量曲线与
		// region 解析的两个工具契约（curveRegion 是 stub、SceneShotPlan 不
		// 解析 region 键——合法形态钉红，null-region 缺省钉对现行实现即绿）。
		runner.addCase(new module.uitools.widgets.PersonInfoAccountFloatTest());
		runner.addCase(new HarvestRegionEnergyContractTest());
		runner.addCase(new HarvestAllScenarioContractTest());
		runner.addCase(new tools.MotionEnergyRegionTest());
		runner.addCase(new tools.SceneShotPlanRegionTest());
		// issue #113（write-tests 阶段，对 stub/缺位失败）：T1 门禁卫生收口——
		// 视觉环境指纹「键漂移静默」防呆。键集判式纯逻辑（tools.VisualFingerprintKeys：
		// scenario.mjs 声明常量的最小提取 + 集合语义键集差集）归
		// tools.VisualFingerprintKeysTest；仓内活体一致性（scenario.mjs 声明
		// 常量↔CANONICAL 登记账↔全场景 *.record.json 基线键集三方互锁）的
		// 契约断言按 issue 点名落进 ScenarioRunnerContractTest.hx（已有注册行，
		// 新增三个测试方法随它进 Runner）
		runner.addCase(new tools.VisualFingerprintKeysTest());
		// issue #124（write-tests 阶段，对 stub 失败）：新手礼包条目瓦件——
		// GiftItem ctor 两态 label 装配（big/small 坐标/尺寸/autoSize 与
		// TextFormat 逐字）、update() eType 支与 type·id·num 支标签装配
		//（名×数量、DECORATE 恒 ×1）、WEAPON 缩放 0.85 门只读 eType、
		// setContent 边界参数（AS3 形参强转语义）。窗体真身（GiftWindow）
		// 与 Renewal/VipIcon/Fertilizer/Crop_7_Seed 四符号垫片按 issue 走
		// implement 阶段
		runner.addCase(new common.view.window.GiftItemTest());
		// issue #125（write-tests 阶段，对骨架/缺位失败）：新手礼包窗真身——
		// GiftWindow ctor 常量、setData 逐键映射（direction/vipText/title/
		// levelup/item/vipItem/confirmHandler 与缺键 else 支）、adjustLayout
		// big/非 big 尺寸分支（height=330 写入序列钉——终值被尾调 setSize
		// 冲掉）、confirmButtonClick 关窗/回调/清空三断言、新手数据形状
		//（feast_getpackagelist.php taskid==0）两条 item 进 giftList 端到端；
		// nodeboot 驱动三件套契约（drive-giftchain.mjs + 两个 Feast fixture
		// 都不存在——存在性/驱动断言面/fixture 逐字形状）
		runner.addCase(new common.view.window.GiftWindowTest());
		runner.addCase(new GiftChainDriverContractTest());
		// issue #137（write-tests 阶段，对 stub 失败）：任务弹窗三症 2/3——
		// 任务窗按钮文字不垂直居中。shim.DeviceFontMetrics 的度量表
		//（flashMetrics 逐名查 swf DefineFont3 权威 em 比、表外 null）、
		// 别名通道换算（aliasAscender/aliasDescender 的 em×upem 量化入
		// Int）、格式通道写入面（applyToTextField 逐 range 按名查表 +
		// defaultTextFormat 真身 + __layoutDirty 标脏 + 全表外 no-op）、
		// qui 按钮标签几何收敛（首行 layoutGroup 基线 == 原版公式值
		// 14.0703125——GUTTER 2 + 12×1.005859375，判据出处
		// farmui_full_v_40/swf.xml:33695 Verdana fontAscent=20600）
		runner.addCase(new shim.DeviceFontMetricsTest());
		// issue #138（write-tests 阶段，对现行实现失败）：任务弹窗三症 3/3——
		// 关窗闪烁：Haxe 存取器对反射不可见致 disableAnimation 探测失效。
		// As3.hasProp 的 trait 矩阵（(get,never)/(get,set)/@:isVar/物理字段/
		// null 值字段/原型方法/缺位/null 对象/匿名对象/openfl 库内 (get,set)
		// 与探测零副作用）与 propOf 读值矩阵（getter 逐次求值、(get,set) 读经
		// getter 不触 setter、物理字段直读、null 值字段读 null、缺位/null
		// 对象读 null、原型方法返函数本体）；PopUpLayer 开关窗双分支——
		// disableAnimation 窗口 addPopUp/CLOSE 全程零补间（effect.In/Out 与
		// tweenerClass.from/to 计数全零）+ CLOSE 同帧离树（removedEffectEnd
		// 同步路径），对照窗口证明补间分支仍然可达（防把动画路径修死）
		runner.addCase(new shim.As3PropTest());
		runner.addCase(new com.qzone.qui.managers.PopUpLayerTest());
		// issue #139（write-tests 阶段，对缺位失败）：种子物料链全族一致性门——
		// 部署包 allcrops 的 Crop_<id>_Seed.swf 762 个逐个断言：src/ 同名符号
		// shim 类 + 同库名 SymbolClass.bind、libraries.xml 非 preload 声明、
		// legacy-assets.txt 行、SymbolClass.dceAnchor 类引用。shim 缺席时
		// MaterialProxy 的 requestClass 只认的编译期类表恒 miss（RSLLoader.
		// _urls 去重吞掉二次加载，回调永不来）：背包种子瓦「加载中」卡死 +
		// 点击被 PackItem 守卫吞掉、播种链起不来
		runner.addCase(new SeedMaterialLibrariesTest());
		// issue #140（write-tests 阶段，对现行桩字体失败）：[背包种子加载
		// 与播种 2/3] 背包种子数量角标位置偏差——embedFontA 桩字体的
		// lime Font 度量字段（ascender/descender/unitsPerEM）ctor 初始化
		// 全 0，TextEngine.setLineMetrics 分支 b（TextEngine.hx:1075
		// unitsPerEM!=0）永不可达、12px 落兜底 ascent=size（基线 14 vs
		// 原版 12.86328125，偏下 1.13671875px——「角标文字下缘贴着瓦片
		// 底边」方向）。期望值出处 main3_v_221/swf.xml:92142 DefineFont3
		// fontAscent=18540/fontDescent=4340，em 比换算 (x/20)/1024
		//（haxelib swf AnimateDynamicTextSymbol.hx:95 同款、#137 表同值
		// 交叉验证）。钉字体资产度量本身（upem>0 分支可达前提 + ascender/
		// upem 与 |descender|/upem 比值 == 原版 em 比 + descender 负值
		// sfnt 惯例）与 12px 消费链纯算术（分支 b 公式镜像）——布局几何
		// 在 eval 上 getFontInstance 恒 null 与被测单元脱钩，不钉；
		// 探针像素终值归 implement 的 nodeboot 量测（issue 验收口径）
		runner.addCase(new module.EmbedFontAMetricsTest());
		// issue #143（write-tests 阶段，对 stub/缺位失败）：[农场刷新按钮
		// 1/1] port 层有意偏差的悬浮刷新按钮（原版无此 UI，#120 查证）+
		// refresh 场景对拍。纯决策面：shim.RefreshButton 两条 dispatch 分支
		//（在家 MSG_SWITCH_USER+null 走 m_backToHost 全量重载链——冷启动直发
		// reload 会被 null-player 分支静默丢，故必须带 null 载荷；好友农场
		// +{"__reload__":true} 原地重进，载荷字面 UserChangingBar.as:80、拦截
		// 判式 FarmApplication.hx:731）与重载在飞闸（MSG_USER_SWITCH_FLAG
		// showLoading true→false 开合、缺位落 false 同 UserChangingBar.hx:80-86
		// 读法；:827 派发、:619/:580/:445/:428 收口）——onRefreshClicked/
		// onUserSwitchFlag 是 throw stub，红。显示面（符号/挂载/锚定/install
		// hook）归 implement + CI 场景，不进单测。refresh 场景数据契约
		//（refresh.json/refresh.record.json 都不存在、执行器新原语
		// clickRefresh 源串断言，红）：enter 同 plant → land4 种白萝卜 →
		// clickRefresh 后恰一条 user/run 重载请求（ownerId="0"+flag="1"，
		// FarmApplication.hx:819-831）+ land4 cId==0（本地种植被服务器态
		// 覆盖）/ land0 cropStatus==6（nodeboot 重发共享快照——「不退出
		// 重进看到最新状态」的机器证据）
		runner.addCase(new shim.RefreshButtonTest());
		runner.addCase(new RefreshScenarioContractTest());
		// issue #144（write-tests 阶段，对现行实现失败）：[仓库弹窗左上闪现
		// 修复与场景验 1/2] 弹窗「先左上角闪再居中」——As3.hasProp 对
		// haxe js 的 __properties__ 存取器表盲判。表项判真矩阵（合成对象
		// get_/set_ 半边各自在册、类载体、缺位判假、坏表值/空表不判有不
		// 崩）、null 值真字段两侧判真（表感知只补不吞）、纯数据对象/原型
		// 方法/#138 闭包通路回归护网。表形状 = html5 bundle 实测
		//（export/html5/bin/OpenflFarm.js openfl.display.DisplayObject 原型
		// 字串值表 + $extend 合并）；探针实证现行 hasProp 在本 bundle 对
		// openfl x/y 已判真（#138 闭包关），「恒 false」是 #138 前旧态——
		// 真正余红面是登记面只在表、闭包不可见的形状（dce full 裁剪，#138
		// lesson）。开窗快照对拍（修复前后 nodeboot 探针）归 implement 阶段
		// 验收证据，不进单测
		runner.addCase(new shim.As3HasPropAccessorTableTest());
		// issue #145（write-tests 阶段，对缺件失败）：[仓库开窗场景验收三件套
		// 2/2] ①件回归护网（#144 已交付即绿）：nodeboot mync-<mod>.json 无
		// act 整名路由层 + cgi_farm_getusercrop 应答 fixture 的 PHP echo 逐
		// 字形状（空 fruit → crop:[]；user_run 整包会被
		// WarehouseModel.onCropsLoaded 的 [].concat(null) 崩）。②③件红：
		// warehouse 场景（enter→openWarehouse 两步、action.type=openWindow
		// 点导航条 index=5）+ scenario.mjs 的 openWindow 原语与
		// windowsTrace 采集通道（源串断言）+ 基线记录的 windows 回声与
		// 居中/可见性逐帧断言（真窗 (180,54) 全程不动、位图 x=180 恒定、
		// y 单调 84→54 且无低于居中值帧、动效完成位图离场真窗显形——
		// warehouse.json/warehouse.record.json 都不存在，红；implement 按
		// issue 交付后转绿。采样契约（t0 样本捕 y=84 起点）见该文件类头
		runner.addCase(new WarehouseScenarioContractTest());
		// issue #230（implement 阶段交付，注册行同 #18 lessons 先例——implement
		// 阶段新增测试文件只能由本阶段注册）：[真机刷新不更新金币] 场景对拍
		// 门——refresh-money 五步场景（enter→开仓→全部卖出增值 3981→确认→
		// 点刷新回落快照 0）+ hostMoney 词表键（harness readHostMoney 窄口）
		// + saleAll 应答 fixture 对 repertory_saleall.php echo 形状 + 基线
		// 记录 hostMoney 三锚（0→3981→0）。为什么不塞进 refresh.json：
		// RefreshScenarioContractTest 钉死三步而种植 echo 无 money 键，三步
		// 形态金币检查点恒真空转——出处与判定链见该测试类头
		runner.addCase(new RefreshMoneyScenarioContractTest());
		// issue #141（implement 阶段，交付即绿）：[背包种子加载与播种 3/3]
		// 场景回归：开背包→点种子→点地播种全链路（bag-plant 四步场景 +
		// scenario.mjs 的 clickTool/clickBagItem 新原语与 stageMouse 钉点
		// 通道 + repertory/getUserSeed 应答 fixture 的 PHP echo 逐字形状
		// （#168 交付、本门钉护网）+ 基线记录的请求计数面（背包数据恰
		// 1 次——播种后本地扣量不 reload——与 planting 恰 1 次 wire 参数
		// 钉 place=4/cId=2）+ 播种步 burst 曲线非零能量点（--self-check
		// 有牙前提）。plant.json 的 setCursor 直注绕过背包（#118 盲区），
		// 本场景是「背包选种→播种」真实链路的机器钉。
		runner.addCase(new BagPlantScenarioContractTest());
		// issue #136（write-tests 阶段，对 throw stub 失败）：[新手任务插图
		// sbr 软换行] WelcomeTaskWindow 任务插图说明文字只显片段——
		// task_v_2.swf 说明字段 htmlText 带 <sbr />（全库 16 处、仅此 swf），
		// openfl 9.5.2 HTMLParser 无 sbr 分支（:18 只认 <br>），全文排一行
		// 溢出 362px 字段宽。fixture 全账钉板（swf.xml 22 字段 + 11 符号
		// 挂载）+ 未接线对照护栏（openfl 若自补 sbr 分支先红，wiring 变
		// 冗余）+ 四面接线钉板：char#12 折 3 行/45 字逐字保留（texts/12.txt）/
		// range 全覆盖无 "You found a bug" 洞（次生坑：sbr 重写后 </p> 恢复
		// 生效追 \n 不入 range——补洞须同包，#65 同法）/四态 walk（#77 先
		// 例）。SymbolClass.attach 的 libraryId 闸与早于 :144 首量测的时点
		// 归 implement + CI 场景，不进单测
		runner.addCase(new shim.FresherTaskWiringTest());
		// issue #181（write-tests 阶段，对缺位失败）：作物生长档符号 shim 全族
		// 一致性门——由 nc_data 作物表 + assets 表推导可达三元组全集（2817 个
		// 类名 = 753×3 档 + 311 个 m0 可解 0 档 + 247 个 m4 可解 6 档；目录有
		// 文件 ≠ 可达，以 asset_id 为准），逐条断言 src/Crop_<cId>_<n>.hx 四件套
		//（bind 库/符号、dce 锚、libraries.xml 非 preload 声明、legacy-assets.txt
		// 行）；34 个 dump 实测异常（公共回退/悬空/零导出/换名导出）钉死跳过集
		// + 公共分支 Crop_1_0/Crop_1_6 回归钉。shim 缺席 = requestClass 只认的
		// 编译期类表 miss（RSLLoader._urls 去重吞掉二次加载、onCropLoaded 永不
		// 回调）：真机 ≥1 档作物本体不可见、0 档种子可见。
		// changed for #215：四件套的 dce 锚件改钉分块形状——族锚 2785 条拆进
		// src/shim/DceAnchorCropStage*.hx（每块 ≤800、#if !eval 包裹、族名跨块
		// 恰一次不漏不重）、SymbolClass 侧引用块类且自身零族条目残留；3918 条
		// 单锚的 SymbolClass.cpp 巨型 TU 让 NDK clang 确定性段错误、android CI
		// 红，分块是修复方向。write-tests 阶段块文件尚不存在，四断言红
		runner.addCase(new CropStageLibrariesTest());
		// issue #182（write-tests 阶段，对 stub 失败）：hxcpp 真机闪退族
		// （#177 Dynamic 裸写 openfl 存取器属性抛 Invalid field、#178
		// Reflect.field 读存取器恒 null——html5 被 openfljs 的原型存取器
		// 掩盖，eval 单测/html5/web-smoke 全绿、唯有真机现形）的类型感知
		// 机器门——判据纯逻辑（tools.DynAccessVerdict：DYN-ACCESS 扫描行
		// 解析、file|fn|kind|prop 基线键（行号不进键）与计数差集（基线外
		// 命中红、登记数缩水只提示可摘）、基线 JSON 形状、注入自检恰等
		// 判据）。宏半边（typed AST 扫描 + openfl 存取器名集合机械导出）、
		// 基线登记 tools/dyn-access-baseline.json 与入口
		// tools/scan_dyn_access.sh 按 issue 走 implement 阶段
		runner.addCase(new tools.DynAccessVerdictTest());
		// issue #262（write-tests 阶段，对 stub/未登记基线失败）：机器门
		// 差集收口——#245/#246/#247 三翻译批次带入 19 笔 Dynamic 裸读
		// （全是 reflectGet）的登记面 + scan_dyn_access 接进 ci-gates.sh
		// 的注入自检判据。两件：①19 笔权威清单（重跑对账）对实际基线
		// judge 必须零基线外/零超计数——接收者逐笔对照反编译原文全是
		// 协议/配置数据载荷（CLAUDE.md 三选一都是显示对象通道不适用），
		// 预期去向是「by-design 安全」登记分支，implement `--register`
		// 登记后才绿；②tools.DynAccessVerdict.ciInjection（stub，implement
		// 原地填充）：净树绿前提下「临时造一笔基线外命中」必须恰红在那笔
		// 上（两闸自检「精确红在那步那项」同款标准——门没牙/多红/净树
		// 不绿皆步红）。逐笔理由行与 CI 实跑红样例归 implement 的 PR 说明
		runner.addCase(new tools.DynAccessCiGateTest());
		// issue #184（write-tests 阶段，对 stub 失败）：真机诊断会话日志
		// shim.DiagLog 的纯逻辑面——脱敏硬要求（farmKey/g_tk/cookie/uinY
		// 与任何形如 key/token/sign 的字段一律 ***、白名单 mod/act/ownerId/
		// cId 值保留、大小写不敏感、boot wire 原样打码）、行格式（UTC
		// 时间戳/级别/类别/消息 + 词表常量，含 Math.floor Int32 回绕陷阱
		// 样例）、会话轮转（保留 N 个、闪退后重开上一会话必须还在、杂文件
		// 不占名额）与大小上限（丢最老行、新行永不丢）、网络行消息
		// （status/ms/error 语法 + 内部必经 sanitizeUrl 的组合面）。I/O 面
		// （落盘/flush/trace 替换/异常钩子接线）归 implement
		runner.addCase(new shim.DiagLogTest());
		// issue #275（write-tests 阶段，对 stub 失败）：崩溃钩子覆盖面加固——
		// #274 闪退时异常从 lime ThreadPool/native 回调链冒出、不经
		// LoaderInfo.uncaughtErrorEvents 挂点，会话日志零 CAT_CRASH。钉：
		// 挂点路径词表（loaderinfo/native）、crashLines 组装（首行带挂点
		// 括号 + "  at Called from" 帧行 + 错误文本过 sanitizeUrl 防御纵深
		// + 全函数不许抛）、reportCrash 漏斗逐行 log(ERROR, CAT_CRASH) 路由
		//（捕获缝 support/DiagLogCapture）、两挂点入口逐路径注入、真实异常
		// 与 toString 自爆敌意注入。挂点接线机制与真机验收归 implement+所有者
		runner.addCase(new shim.DiagLogCrashTest());
		// issue #303（write-tests 阶段，对未修复实现失败）：trace 钩子自写面
		// 加固——hookTrace 里我们自写的 Std.string 转录裸调（DiagLog.hx:696），
		// 被 trace 对象 toString 自爆时异常从钩子逃出 + 该行日志丢失。钉：
		// 敌意 toString 夹具下自写面不逃异常（inert-orig 隔离面）、占位行
		// `<unstringable>` + pos 落盘（即使 orig 通道抛出也不许丢行）、
		// orig 原通道 throw 行为不变逐字穿透（不吞不包）、正常对象 trace
		// 逐字节不变零回归（表驱动九形态 + pos 透传 + sanitizeUrl 防御纵深
		// 不回归）。真钩子本体经 @:privateAccess hookTrace + haxe.Log.trace
		// 换装驱动（eval 实证 Probe2.hx），捕获缝 support/DiagLogCapture
		runner.addCase(new shim.DiagLogTraceTest());
		// issue #355+#406（write-tests 阶段，对未修复实现失败）：assetLibraryFailed
		// 打点的 Std.string(err) 自写面守护（#355，与 #303 hookTrace 同族敌意
		// toString 缺口）+ err 文本过 sanitizeUrl 防御纵深第三路（#406——trace
		// 转录行 #184 与 crashLines 首行 #275 同通道已脱敏，err 是唯一漏网面，
		// #378 判定 PR #376 follow-up；#355 的「err 逐字节不变」是当单验收面
		// 非仓不变式，#406 预答节原文）。钉：敌意 toString 夹具下打点不逃异常、
		// 占位行 `<unstringable>` 照常落盘且与脱敏面正交、敌意不毒化后续行；
		// 带凭据查询串 URL 形 err 落行为脱敏形（非白名单打码、mod/act/ownerId/
		// cId 白名单保留——红因：未修复实现 errText 未过 sanitizeUrl）；正常 err
		// （本地路径/无 `?` 五形态+空查询边界）逐字节不变零回归。eval 观测面 =
		// support/DiagLogCapture 捕获缝（崩溃漏斗 #275 先例「特意不设 ioOn 闸」通道）
		runner.addCase(new shim.DiagLogAssetTest());
		// issue #185（write-tests 阶段，对 stub 失败）：启动失败/卡住不再黑屏
		// ——shim 启动看门狗 + 「网络异常，请重试」层的纯逻辑面
		// （shim.BootRetryModel：触发判定 + 看门狗状态机 + 重试闸）。钉：
		// 六错误分支（-1/-2/-3/-5/-6/ecode）即亮且亮后 tick 不收层、看门狗
		// T=25s 到点亮（>= 边界）/T-1 不亮、场景装配完成（startMain 调
		// startGame）解除且进农场后错误不归本单、迟到就绪让路（agent 裁决）、
		// 放行重试清层 + 旧 deadline 丢弃 + 从新 boot 重新武装、重试闸逐字
		// 照抄原版 snowSlide（legacy FarmLite.as:316-329：阈值 7/10s 窗/恰
		// 10s 边界/复位 cookie 键名 counter 坑/复位后 ++undefined=NaN 一次
		// 失败即拦）、纯看门狗触发的重试同受闸约束（闸与触发解耦）、
		// 7 连败第 7 次重试被拦、窗外再点放行、文案词表（提示/按钮/原版
		// 拦截文案逐字）。墙钟通道 Float + 全表真实量级 epoch 毫秒钉死数值
		// 域（~1.78e12 不过 cpp Int32，窄化回绕后 10s 窗永不成立＝永久锁死，
		// 教训 lessons「epoch 毫秒不过 Int32」条、先例 DiagLog tsMs:Float）。
		// 显示层（TextField+重试按钮盖最上层）、FarmLite 六分支一行钩子、
		// 真实计时器归 implement 的 src/shim/BootRetry.hx + CI/真机验收；
		// nodeboot boot-fail 场景不做（夹具静态分档、无 5xx/挂起/恢复语义，
		// 失败启动永不就绪使 runner 前提不成立——PR 说明登记跳过，issue 明示
		// 不强求）。
		runner.addCase(new shim.BootRetryModelTest());
		// issue #211（implement，#202 的纯插入注册窄门）：boot-stall 取证
		// 注册表（shim/LoadForensics，#181 登记的 flake 的取证链）——
		// pending/终态判定、终态只闭未闭项、同 id 顺序两次加载互不串扰、
		// bootReport 拷贝语义。注入形态（SCENARIO_SWALLOW_LIB）是场景跑
		// 演示，不进单测（见测试类头）。
		runner.addCase(new LoadForensicsTest());
		// issue #231（write-tests 阶段，对 stub 失败）：触屏输入适配层手势
		// 判定核（shim.TouchGestureModel）——hover-tip/hover-detect 两条已
		// 批准映射（spec/interaction-map.json，所有者 2026-12-08 裁决）的
		// 状态机：时长边界表（499 普通点击补发 out/500 出 Tip）、到点判定
		// 每入口、容差内微移不取消与严格 > 边界、移出容差取消（出 Tip 前）
		// 与隐藏（出 Tip 后）、长按吞灭配对点击、连击隔离、out/over 目标
		// 严格同对象（ToolTipLayer ROLL_OUT 配对硬约束）、空闲防御位。
		// 事件拦截/合成派发/光标层隐藏/install 归 implement 的
		// src/shim/TouchInput.hx + CI 场景/真机验收，不进单测
		runner.addCase(new shim.TouchGestureModelTest());
		// issue #239（write-tests 阶段，对现有实现红）：UIComponent.delayCall
		// 的 RENDER 帧重放去重语义——AS3 renderCalls 以方法闭包为键的
		// Dictionary 同键覆盖（同帧同方法只重放一次 + rest 后写覆盖），AVM2
		// 方法闭包两次提取相等而 hxcpp/eval 闭包身份各异不去重（真机确认框
		// 正文下移 44px 的根因；eval 实测同形态天然先红，issue 预留的比较器
		// 构造不需要）。钉：同方法两写一帧一次、带参后写覆盖、不同方法/不同
		// 组件/不同匿名闭包不误并、跨帧重新去重不吞后续调用。真机正文与
		// 按钮间距归 CI 画面比对与真机验收
		runner.addCase(new com.qzone.qui.controls.UIComponentDelayCallTest());
		// issue #240（write-tests 阶段，对 stub 失败）：挂样式表通道
		// shim.As3.setStyleSheet 绕 openfl 9.5.2 set_styleSheet「先重解析
		// 后赋值」缺陷（挂表前已写入的 htmlText 的 a:link 永不生效，商店
		// 「交流论坛」真机深灰丢红的根因）。钉：先文字后挂表两形态
		// （ShopView event: 链接 / RedUpWindow textColor 盖色后 font-family
		// 为可观测面）挂表后链接段的色/字体/url 与可见文本全部到位、
		// 先挂表后写文字的原生生效顺序不回归。真机红色显示与汉字照常
		// （font-family 不在 DeviceFonts 别名表）归 CI 画面比对与真机验收
		runner.addCase(new shim.As3SetStyleSheetTest());
		// issue #245（write-tests 阶段，对 stub 失败）：签到翻牌
		// （cards_v_1.swf）模块 1:1 翻译——CardsGameModel 请求侧参数面
		// （spec note 6：getReward/getBonusGift 同 cmd 59 不同参数，经
		// support.RecordingApp 截获 theApp.run 入参观测）与应答侧解析
		// （签到板黄钻 2-number/普通 1-number、翻牌/礼包先派发后入账、
		// 透传无 code 门）；CardsGameController 活动时间窗开区间判定
		// （nc_addon.php:75-76 部署值）与 MSG_REFRESH_CARDSGAME 门；
		// CardsGameWindow initalize 常规/活动两套 itemPos 网格（左移
		// 100，spec note 5）与 9 瓦落位、resetTempArray 挖礼包位；
		// CardsGameWindowItem returnTips 两文案与 setMatetialContent
		// 配置行装载。素材窗落位/计时链/外链归 CI 画面比对与真机验收
		runner.addCase(new module.cardsgame.CardsGameModelTest());
		runner.addCase(new module.cardsgame.CardsGameControllerTest());
		runner.addCase(new module.cardsgame.CardsGameWindowTest());
		runner.addCase(new module.cardsgame.CardsGameWindowItemTest());
		// issue #246（write-tests 阶段，对 stub 失败）：quickshoot_v_0.swf
		// 快拍+健康模式双功能模块 1:1 翻译——JPGEncoder 字节级对拍（SOI/
		// APP0/DQT 质量表驱动/SOF0 尺寸大端/DHT 内联常量/SOS/EOI 与 8x8/
		// 16x16 整帧 byte-exact，期望值经 Python 镜像与 eval Haxe 直译探针
		// 双向互证；#86 先行入库的现存实现构造即崩是缺陷灯，implement 随
		// 本单修正）；HealthModel 状态机（hmv2level parseInt/开关请求参数面/
		// onOpened 中文区间串与 EVENT_RESULT/onError cmdid 门/set healthMode
		// me 分叉与畸形 date 早退/checkTimeCanPick (hour+8)%24 窗口表与分钟
		// 边界/updateHealthMode 超时链与 canCancel 翻转的 AS3 松等灯——
		// 前导零 "08|30" 数值化比较判别行）；QuickShootController（bigmode
		// cookie ctor、confirmQuickShoot 计数门 5 次拦截报警与死链
		// UPLOADING→ERROR 序列、postScreen 的 /refer=[a-zA-Z]*/ig 写回替换
		// + 参数序列与 encodeURIComponent 保留字符集、JPEG 尺寸两态、应答
		// errno 门与正则剥尾/未知错误/null 字面三形态）。显示面/计时链/
		// JS 回注链归 CI 画面比对与真机验收
		runner.addCase(new com.adobe.images.JPGEncoderTest());
		runner.addCase(new module.health.HealthModelTest());
		runner.addCase(new module.quickshoot.QuickShootControllerTest());
		// issue #247（write-tests 阶段，对 stub 失败）：WildShellNc_v_5.swf
		// 野生动物壳 16 类 1:1 翻译——ParserBeast/BeastBase 三段组装与
		// dynamic Array 子类逐项入列契约；CmdSetup checkUpdate 时间窗
		// （returntime 剔除/stealtime+3600 到点/param2 抑制）与
		// updateServer/getNick postRequest 五参面（common="mc" 语义标记
		// 原样，spec note 3）、getWildIcon/getWildAnimalIcon URL 前缀拼装
		// 表驱动（wild-v37.xml fixture + FakeBeastAPI 恒等 addPrefix）；
		// DataShell E4X 静态查询（@id/@name 过滤、缺失落空/空串）与
		// formatString 顺序三替、昵称字典三键面（fid 松等命中）、dy/dy1
		// 站立位与 weapon rect 的 JSON 数组解码链；DataScene addDrops/drops
		// 两 setter 的 concat/置换与派发；DataTools canReleaseNum 事件桥；
		// EvtAPI 常量逐字核对 main3 EvtAPI.as（宿主契约闭环第 3 条）。
		// 显示耦合（FarmStage/WildAnimal/Weapon 素材面）与网络耦合
		// （CropLoader/ModuleManager/WildShell 拉起链）不进单测
		runner.addCase(new wild.com.shell.business.analyzer.setup.ParserBeastTest());
		runner.addCase(new wild.com.shell.command.CmdSetupTest());
		runner.addCase(new wild.com.shell.DataShellTest());
		runner.addCase(new wild.com.scene.DataSceneTest());
		runner.addCase(new wild.com.tools.DataToolsTest());
		runner.addCase(new EvtAPIConstantsTest());
		// issue #274（write-tests 阶段，对修复前实现失败）：升级窗素材壳
		// pending 态 createPanel 裸取子件真机崩——eval 无库空壳即 pending
		// 等价物，五 shareType 形构造不崩 + 子件接线经 afterAttach 登记 +
		// attach 仿真重放后接线生效（htmlText/y 三档漂移/双按钮显隐四件套/
		// shut/share/notYellow 点击路由）、捕获为空即「去掉包裹」红
		runner.addCase(new module.levelup.LevelUpWindowTest());
		// issue #289（write-tests 阶段，对缺 shim 的现状失败）：反射符号覆盖
		// 机器门——扫 src/（除 mc/wild）传给 getMaterial/getClass/getClassInstance/
		// setChildObjectByMaterialName/setMaterialByName/setChildObject 的字符串
		// 字面量，逐个断言「同名/@:native 类存在且在 dceAnchor」或「白名单带理由」；
		// 修复对象三符号（ExpIcon/GoldCardsGame 领奖窗图标、PostWindowBG 公告窗
		// 背景——ApplicationDomain→Type.resolveClass 只看编译期类表，shim 缺席
		// 即恒 null）现状无 shim 必红，implement 补 shim+锚后转绿；白名单 14 条
		//（拼接前缀 task/FDog/com.qzone.ui、编译期直引 module.Main、牧场注册表
		// 七件 Lipi 皮肤、plane 库未入库三符号——dump_swf.php 与 nc_addon.php:289
		// 已考证）各带理由
		runner.addCase(new shim.SymbolShimCoverageTest());
		// issue #290（write-tests 阶段，对 throw stub 与修复前实现失败）：
		// [真机窗口标题靠下] 纯中文 Verdana 文本按原版宋体行度量排版——
		// shim.DeviceFontLink 判定核（needsCjkFallback 区块边界表——回退集
		// 五块与 Verdana 自带弯标点/模型外文字的边界钉；lineMetrics 分类与
		// 混排按分量取大矩阵；lineMetricsForFace 按名集成与 CJK 原生族豁免/
		// 表外 null）+ DeviceFontMetrics.applyToTextField 按内容写入面
		// （纯中文 Verdana→宋体、拉丁/混排保持 Verdana 对照、htmlText 逐
		// range 独立分类、雅黑不穿宋体、表外不动）+ 首行 layoutGroup 几何
		// 收敛（16px 标题基线 2+16×0.859375=15.75 判据本体，拉丁/混排/雅黑
		// 对照修复前即绿）。运行时挂钩点选型/定量核验证据链/真机字形残差/
		// T1 基线重录归 implement + 所有者验收
		runner.addCase(new shim.DeviceFontLinkTest());
		// issue #291（write-tests 阶段，对 throw stub 失败）：[触屏工具反馈]
		// 触屏工具光标动作瞬显 + 工具栏按钮高亮的判定核——shim.
		// TouchCursorFeedbackModel 显示状态机（工具光标 CLICK 显示、回第 1 帧
		// 收层、箭头/空名/null 不显示且收层、长按被吞 CLICK 对光标层不存在、
		// 动画中再点保持显示并重置 deadline、同名/异名 SET_CURSOR 一律取消
		// 动作显示、超时安全网与 0 帧哨兵、隐藏中 tick 不复活）+ 光标名→
		// 工具栏按钮下标映射表（含 HAND 双候选与无按钮光标全表）+ 高亮查询
		// 拷贝语义 + 补位规则（CROPSEED 居中/其余原点落位，照译 setPosition）。
		// stage 监听位置/光标层拨动/工具栏实例发现/高亮样式落地/android 目标
		// 闸/牧场另单归 implement + CI 场景/真机验收
		runner.addCase(new shim.TouchCursorFeedbackModelTest());
		// issue #292（write-tests 阶段，对 throw stub 失败）：[触屏工具反馈]
		// 牧场半边补齐——shim.TouchPastureFeedbackModel 显示状态机（工具光标
		// CLICK 显示、按帧迹分流终止：帧离开过 1 再回 1＝播完即收/帧从未离 1
		// 的无动作段光标走固定窗口到期收/无剪辑哨兵即收/超时只兜离 1 不回的
		// 病态；"CursorArrow"/"Cursor_Wild_Arrow"/空名/null 不显示且收层、
		// 长按被吞 CLICK 对光标层不存在、动画中再点重置 deadline 与帧迹、
		// 同名/异名 CURSOR 一律取消动作显示、固定窗不续命已播完的段、超时
		// 不抢固定窗）+ 光标名→牧场工具栏 Tool_* 按钮类键映射表（六工具 +
		// 无按钮光标全表）+ 高亮查询拷贝语义与显示/高亮互不拖累。stage 监听
		// 位置/光标层拨动/帧号观察通道/工具栏实例发现/高亮样式落地/android
		// 目标闸归 implement + CI 场景/真机验收
		runner.addCase(new shim.TouchPastureFeedbackModelTest());
		// issue #321（write-tests 阶段，对 throw stub 失败）：[触屏工具反馈
		// 失效] 三块——TouchInputWiringTest 接线级契约（真 Stage 替身 + 真实
		// FarmLayer/CursorLayer/RollCollection 走「按下→抬起→CLICK」：农场
		// tap 后光标剪辑 visible 且已进入动作段、合成 ROLL_OUT 照达叶子/中层
		// 容器（#231 不回退）、牧场 tap 不派 USE_TYPE "system"）+
		// TouchCursorFixedWindowTest 固定显示窗口契约（CROPSEED/TOOL 两族帧迹
		// 分流：帧从未离 1 走 600ms 固定窗、动作段播完即收、超时不抢窗、
		// frame==0 中性、重 CLICK 帧迹归零）+ TouchBagHighlightTest 背包
		// 选中格判据（bagCellMatches 严格相等、type 参与键、Int/字符串双形态
		// 命中）。FarmLayer 排除实现选型/html5 不变/工具栏高亮落地/真机
		// SimpleButton 滤镜渲染核实归 implement + 真机验收
		runner.addCase(new shim.TouchInputWiringTest());
		runner.addCase(new shim.TouchCursorFixedWindowTest());
		runner.addCase(new shim.TouchBagHighlightTest());
		// issue #301（write-tests 阶段，对缺 shim/缺入库的现状失败）：看门狗
		// 矢量符号族零 shim——FDogMaterialLibrariesTest 逐号覆盖门（dog_info
		// 29 号从 nc_data.php 解析，FDog<num>/Dog<num> 双档 shim+bind+
		// libraries.xml+legacy-assets.txt+dceAnchor 四件套，现状全缺必红）；
		// DogRenderTest 行为钉（素材在时 vectorCartoon 装配路径正确——eval
		// 无注册域的假面驱动，对逐字照译的现状实现即绿，钉面防回归）
		runner.addCase(new FDogMaterialLibrariesTest());
		runner.addCase(new module.mainScene.npc.widgets.DogRenderTest());
		// issue #302（write-tests 阶段，对缺入库/缺 shim 的现状失败）：
		// [飞机功能未入库] plane_v_0.swf 整链接入门——PlaneMaterialLibrariesTest
		//（secondList "plane" 配置链对账 + libraryIdForUrl 库名映射两笔现状即绿
		// 钉权威链；LandCropEffect/PlaneAnimation/PlaneWindow 三符号 shim+bind、
		// libraries.xml 声明不带 preload、legacy-assets.txt 行、dceAnchor 合并
		// 扫描、LandCropEffect frame75 自摘帧脚本登记——现状全缺必红，
		// implement 整链接入后转绿）。T2 渲染基线补采归 implement + CI（本单
		// grep 零 plane 拍点）；三笔白名单随本单摘除（SymbolShimCoverageTest）
		runner.addCase(new PlaneMaterialLibrariesTest());
		// issue #322（write-tests 阶段，对空壳/缺 shim 的现状失败）：[商店道具
		// 全是加载中/免费] 两块——entities.ItemTest 实体映射钉（构造器经
		// importObject 逐字段解析 toolstype.php 真实行：普通化肥 price=400/
		// 高速化肥 FBPrice=10、_shortage 读 saleOut 不读 shortage 键、藏獒行
		// buy 六键+isQd、武器行缺键 Utils 缺省、new Item(null) 的 AS3 类型
		// 默认值、importFromCache 下划线键裸拷贝 12 键——对 #7 空壳构造器与
		// throw stub 必红）；ToolMaterialLibrariesTest 反射覆盖盲区门（
		// GetCropID._toolList 21 名枚举自 legacy 原文：17 名 shim 三件套 +
		// id 4/5/6/8 四名「部署包无此素材」豁免（6309 件 swf 导出表全扫零命中）
		// + Tin 两名 + 武器 Weapon_Icon_Small_1-7 shim/bind/dceAnchor——
		// write-tests 阶段 18+7 个 shim 全缺必红，implement 补后转绿）
		runner.addCase(new entities.ItemTest());
		runner.addCase(new ToolMaterialLibrariesTest());
		// issue #325（write-tests 阶段，除注明「现状即绿护网」外对修复前实
		// 现失败）：[商店有机标重影] 商店瓦片 TileList 快速滚动重入（data→
		// null→同一 data，TileList.as:148-149 摘下写 null + :132-135 同 data
		// 重写）时绿标与角标只加不删——module.shop.widgets 两件：
		// CropItemTest（有机绿标单一且 x/瓦片宽回到首写值——修复前实测绿标
		// 34→103 排成一串、瓦片宽 70→139→208；_isFood 标记加绿标组合两件都
		// 清；餐厅标记单一；_loaded 置真后早退门不变与无标常态路径零叠加两条
		// 现状即绿护网）+ FishItemTest（鱼苗锁角标同形重复：lock 0/2 单一、
		// lock 1 零角标护网——eval 上 FishLocked/FishUnlock 由测试类自锚，
		// dceAnchor 表 #if !eval）。CropItemVip/ToolItem 无同形可重入路径
		//（_vipIcon 构造器一次；ToolItem 早退门无 _loaded 且 TileList 重建
		// 即换新瓦片），核对结论见 PR 说明
		runner.addCase(new module.shop.widgets.CropItemTest());
		runner.addCase(new module.shop.widgets.FishItemTest());
		// issue #324（write-tests 阶段，对 throw stub 失败）：[商店/仓库列表
		// 触屏按住内容区直接拖动滚动] 两块——TouchListScrollModelTest 纯判定
		// 核契约（findScrollBase 最近可用宿主/嵌套越过/可见且可用双读/
		// isScrollbarHit 子树检测/clampContentPosition 钳制表含负上界坍缩；
		// 手势状态机：容差内点击照常、严格 > 容差 onset、第一条增量全量不
		// 抵扣、全量位移流非差分、零位移产条目、粘性不回脱、横向不触发不
		// 取消、45° 对角归属、横后纵无缝、吞灭一次性不泄漏、null/宿主外/
		// 滚动条起点全程不介入、drain 拷贝语义、inContentDrag 生命周期）+
		// TouchListScrollWiringTest 接线级契约（eval 最强形态「真实
		// TileList」＝空实例真类布局+注入 + 真实 VScrollBar；断言值全取 rig
		// 量化网格不动点——真 ScrollBar 写路径窄化回读，写 50 读回 58，
		// attempt-1 的 ==50 不可达被驳回后改；每用例修复前必红：对照组
		//（轻点/横向/滚动条起点/列表外＝农场平移面）先锚定「拖动确实滚了」
		// 再验对照面，上/下界钳制从非零网格位起步 ==900/==0（修复前停
		// 802/303 必红）；吞灭观察面＝stage 捕获低位 999+冒泡截断双面
		//（openfl 手工派发下 at-target 取消缺口不可断言，类头注登记）；
		// attempt-1 的拖动期零 ROLL_OVER 用例已删（500ms 时钟 eval 不可
		// 驱动，长按冻结面归模型 inContentDrag 契约+真机））。android 目标
		// 闸/html5 不变/真实页面拇指同步观感归 implement + CI 场景/真机验收。
		// visit-3（review-impl 2026-12-24 驳回点收口）：LINE 模式行单位列表
		//（ComboBox 下拉件 new List——健康模式窗小时/分钟两下拉）不介入
		// 像素级内容拖动——模型层分流表（scrollMode==LINE → 宿主解析 null
		// 不介入；pixel/null/未知值照常——严格相等排除非「非 pixel 集合」
		// 排除，vScrollMode null 拷贝的机器面 ScrollBase.hx:130）+ LINE
		// 宿主手势全程惰性 + 接线级两案（LINE 替身宿主+真实 LINE 滚动条
		// 大拖动 pos 恒 0、CLICK 放行——未排除的实现写 100 行窄化读回 16
		// 必红；pixel/null 形态排除不外溢——回 pixel 网格写 20 读回 29，
		// 修复前 pos 恒 0 必红）；裁决登记＝排除（非行高换算）——行单位
		// 写入不是「内容跟手」（13px≈81% 全程，LINE 网格探针实证）、每
		// move 全量 rebuild 销毁命中条目、批准面只有商店/仓库，三依据逐行
		// 登记在模型测试 LINE 表注释
		runner.addCase(new shim.TouchListScrollModelTest());
		runner.addCase(new shim.TouchListScrollWiringTest());
		// issue #328（write-tests 阶段，对 throw stub 失败）：[真机画面发糊]
		// 位图缓存按设备分辨率生成的纯逻辑契约——shim.CacheHiRes 密度门
		//（k>1 → density=k 介入；k==1 零干预逐像素不变；k<1 过采样无糊可修；
		// NaN 保守不介入）+ 滤镜像素参数缩放表（Glow/DropShadow/Blur/Bevel
		// 的 blur/distance 乘 k，ColorMatrix/Convolution/DisplacementMap/
		// Shader 透传，k<=1 连克隆都不做的恒等闸）。方案选型/对象级接线/
		// 渲染量化验收/显存估算归 implement + 真机（测试类头分节）
		runner.addCase(new shim.CacheHiResTest());
		runner.addCase(new shim.CacheHiResWiringTest());
		// issue #327（write-tests 阶段，对修复前实现失败）：[种子详情页] 两块
		// ——BuySeedWindowContentTest（buildContent 种子详情说明串对真实 crops
		// 装配：cropTime 补全后「季作物/成熟时间/再次成熟」行齐全、cropGrow
		// 下标钉 4、边界 id "0"/查无作物恒空——Type.createEmptyInstance 空实例
		// + 反射写 _data + @:access 直调真 buildContent，DogFoodWindowTest 同型）
		// + DeviceFontHeiTest（「黑体」度量表登记：flashMetrics("黑体")==SimHei
		// 行值相同、lineMetricsForFace 按名命中非 null、与 SimHei 端到端行为
		// 一致、alias 通道换算、SimHei 行/表外名对照锚点——fontID 20「黑体」
		// 出处 farmui_full_v_40/swf.xml:35932、值出处同 swf.xml:74337 SimHei）
		runner.addCase(new module.shop.widgets.BuySeedWindowContentTest());
		runner.addCase(new shim.DeviceFontHeiTest());
		// issue #356（write-tests 阶段，对 stub 失败）：junit XML 报告器两
		// 块——JunitXmlTest 序列化纯逻辑契约（Surefire 单 testsuite 根方言
		// 逐字锚、计数按 testcase 归账、failure/error 合并形态、skipped
		// 分流、五字符+非法字符转义硬保证）+ JunitReporterWiringTest 接线
		// 级契约（嵌套 Runner + 恒绿/恒红/抛错三探针实跑：文件落盘、逐测试
		// 命名、计数与 utest 汇总一致、onComplete 订阅序时序契约、覆写语义）
		runner.addCase(new tools.JunitXmlTest());
		runner.addCase(new tools.JunitReporterWiringTest());
		// issue #356：junit 报告器接线（tools.JunitReporter.install）必须排在
		// Report.create **之前**——utest 的 PlainTextReport 在 eval 目标的
		// onComplete 里直接 Sys.exit（utest/ui/text/PlainTextReport.hx
		// complete()），onComplete 按订阅序派发，订阅比它晚的报告器连执行
		// 机会都没有（时序契约由 test/tools/JunitReporterWiringTest.hx
		// test_xml_written_before_later_oncomplete_handlers 钉死）。write-tests
		// 阶段 install 是空体 stub（原因见 tools/tools/JunitReporter.hx 类头），
		// implement 填充后 haxe test.hxml 跑完在仓库根落 test-report.xml。
		// yaml 侧（suite junit: 路径 + preflight 接线）由所有者/Claude 手工
		// PR 落地（.orchestrator/ 保护路径，// issue #356 要做什么节第 2 条）。
		tools.JunitReporter.install(runner, "test-report.xml");
		// issue #353（write-tests 阶段，对空串 stub 失败）：[狗动画时序]
		// FDog 多帧狗 swf 帧脚本清查收口——#301 入库时 #58 式清查未做
		//（FrameScriptCompensation 零 FDog 条目，FDog100 695 帧带病入库）。
		// 本门 = 清查结论的机器化去向账：权威数据 fixture（58 件逐 op
		// 提取——全族 addFrameScript 零登记、无脚本时间轴自由循环即原版
		// 行为）+ 结论账 DogFrameScriptSurveyNotes 58 键逐件对账（空串
		// stub 必红，implement 填账即转绿）+ 登记表 58 键负断言虚造即红
		//（现状即绿护网）+ fixture 变正即报警的正向护网（不是永久免责书）
		runner.addCase(new shim.DogFrameScriptCompensationTest());
		// issue #329（write-tests 阶段，对 stub 失败）：[真机滤镜失真]
		// 时间轴自带滤镜两症状的纯逻辑契约——TimelineFilters：data.json
		// 滤镜编码 decode 表（Glow/DropShadow/Blur/ColorMatrix 四型 +
		// fixed8 小数原样/负强度/blur 0 边界 + null/空/未知型回退）、
		// 主界面常驻六库普查登记表（条目数 129/范围闸/白光 3/3/10 文字
		// 族恰 7 条完整性/与代码路 GlowFilter(0xFFFFFF,1,3,3,7) 元组
		// 不相交——「现有描边不变差」的机器面）；PopUpShadowPad：弹窗
		// 阴影「同参数」对 Style.getShadowFilter 的单一来源守卫、openfl
		// 偏移 Std.int 截断表、WindowBg 半透明底板事实（0xF8FDFF、
		// 234/255）、over 合成四列表（有阴影垫底预测与 PC 取色
		// 236,241,244 每通道 ≤5、无阴影判别式失败、手机取色吻合
		// 无阴影计算=带病证据链）
		runner.addCase(new shim.TimelineFiltersTest());
		runner.addCase(new shim.PopUpShadowPadTest());
		// issue #329（implement 阶段新增，test/ append-only）：TimelineGlowRuntime
		// 的纯逻辑契约——expandFilters 展开表（族白光 strength 10 → 10 遍、
		// 代码路 …,7 透传不相交、混合保序）、hasFamilyGlow 族识别、scanObject
		// 幂性（重写一次后重扫不再写）与 ×N² 叠乘防线（recentSigs 记忆）
		runner.addCase(new shim.TimelineGlowRuntimeTest());
		// issue #438（write-tests 阶段，对 stub 失败）：[真机字体过大] #436
		// GL 缓存开关的 TimelineGlowRuntime 配套闸——GPU 滤镜路构建里白光
		// 展开完全不启用（strength 真生效、叠加过粗），软件路照常；install
		// 本体在未定义开关构建里的转调接线面（极性写反时唯一能红的机器面，
		// review round 2 驳回点）与 install 函数体内 define 引用的源文本
		// 契约；Project.xml 的 android openfl_force_gl_cacheasbitmap
		// haxedef 冻结守卫（摘掉它带滤镜文字退回 Cairo 路放大 k 倍）
		runner.addCase(new shim.TimelineGlowGpuGateTest());
		runner.addCase(new shim.ProjectXmlGlCacheGuardTest());
		// issue #329（implement 阶段新增，test/ append-only）：PopUpShadowPadRuntime
		// 的纯逻辑契约——isShadowedPopUpAtK 行为特征识别（原值/×k 缩放值双元组
		// 命中、时间轴阴影不误伤）、scanTree GPU 路插入/幂等/软件路零干预、
		// 垫层几何跟随与 syncPad 重画判据
		runner.addCase(new shim.PopUpShadowPadRuntimeTest());
		// issue #329（write-tests 回炉，review-impl round 1 驳回补缺）：载体
		// 生命周期与载体甄别契约——真 addPopUp/removePopUp 路径（removePopUp
		// 只删 modal 与弹窗本体，垫层必须由扫描对账随载体离树移除，开关循环
		// 不累积、关顶层只剪顶层垫）；值元组假阳性面零干预（ToolTip.hx:81 /
		// FarmLandController.hx:324 同值元组不垫）；非 modal 弹窗（ComboBox.hx
		// :251）仍是载体——甄别按父容器身份不按 modal 兄弟。对 implement
		// attempt 1 的现行 PopUpShadowPadRuntime 即红（缺陷 1/2）
		runner.addCase(new shim.PopUpShadowPadLifecycleTest());
		// issue #439（write-tests 阶段，对现行 syncPad 即红——syncPad 只同步
		// 位置尺寸不看 visible）：[真机关窗残影] 垫层显隐跟随契约——关窗
		// Move.Out/开窗 Move.In 的 0.3 秒里 TweenEffect.setSnap 把真窗设为
		// visible=false 而窗口仍在树上（isCarrier 判真、垫层不剪），syncPad
		// 必须让垫层跟随显隐：hidden 即隐（仍在树不靠删建）、恢复即现（几何
		// 正确）、首扫 hidden 插入即隐、显隐变化计入变更返回（重扫幂等）、
		// hidden 窗口离树后垫层照旧剪除
		runner.addCase(new shim.PopUpShadowPadVisibilityTest());
		// issue #442（write-tests 阶段，对 throw stub 失败；其中垫层
		// alpha 手写面用例对现行 syncPad 即红）：[真机弹窗动画卡顿] GPU
		// 渲染路上弹窗开关动画由移动快照改为移动真窗的契约三件——
		// PopUpRealMove 动画语义（Move.In/Out 同形同义：300ms/30px 自
		// TweenEffect.duration、Move.distance 直读不另抄、TweenLite
		// easeOut 二次缓出；第一帧协议＝PENDING 近零 alpha>0（恰 0 时
		// 引擎跳过渲染、缓存不生成）+ 起表两拍制——开窗首拍 prime 只
		// 铺首帧渲染：不消费时间、不起表、不动 alpha/y（缓存构建
		// 开销吃进近零 alpha 相位），第二拍才起表；关窗起步态已可见
		// 已缓存、无 prime，首拍即起表（// changed for #442 round 3：
		// 本注释原写「首拍 advance 才起表」，round 1 契约措辞、与两拍
		// 制直接矛盾——review-impl round 2 驳回已要求一并更正，
		// implement 阶段对 test/ append-only 改不了，write-tests 回炉
		// 落实；契约全文见 PopUpRealMoveTest 类头与
		// handbook/architecture/popup-realmove.md「第一帧协议」节）；
		// 回调恰一次带原参数表（null 表零参调用）；
		// complete 打断跳与自然完成同终态且幂等；动画期间点击屏蔽、
		// 逐位复原原值；关窗收尾 alpha 恢复 1 保复用；诊断行 open/close
		// frames/maxFrame/firstShow 每轮恰一行）；PopUpRealMoveRuntime
		// 替换闸（GPU 路 + BaseWindow + 父级 PopUpLayer + effect==Move
		// 四条全中才换——非 GPU/非 BaseWindow/null effect/非弹窗层
		// 父级/已换幂等各自不换）；垫层 alpha 跟随（#442 真窗全程
		// 可见后，跟随面从显隐（#439）扩到 alpha，含真 addPopUp/
		// removePopUp 链逐帧联动与摘树剪除）
		runner.addCase(new shim.PopUpRealMoveTest());
		runner.addCase(new shim.PopUpRealMoveRuntimeTest());
		runner.addCase(new shim.PopUpShadowPadAlphaFollowTest());
		// issue #451（write-tests 阶段，对现行 PopUpShadowPadRuntime 即红）：
		// [真机弹窗阴影] 去掉右下硬黑边——底板改为视觉上不透明、垫层不再
		// 外露的契约：垫层填充 = 不透明灰 0x666666（readGraphicsData 读回
		// 接线层的实际 beginFill）；底板合成色 236,241,242 且与黑/白/绿背景
		// 无关（#329 PC 基准 236,241,244 每通道 ≤5 对账——issue 行文的
		// 244 是 PC 实测基准，平底灰 102 算法 B 至多 242.40）；垫层四边
		// 严格内收于底板皮肤（Panel._skin 的 WindowBg 实例）实际范围、
		// 移动/改尺寸/花饰伸出原点都不出界；皮肤非 WindowBg（公告
		// PostWindowBG/裸 Sprite）不垫；底板过小不画不报错。既有面（载体
		// 甄别/生命周期/显隐/alpha/软件路零干预）契约在各自套件不动，
		// 替身窗补皮肤的 // changed for #451 手术散在那些文件里。
		runner.addCase(new shim.PopUpShadowPadOpaqueTest());
		// issue #354（write-tests 阶段，对 stub 失败）：[flaky 测试]
		// MainDataTest.test_getKey2_sha1_of_server_time 墙钟竞态收口——
		// 期望值对定点 1700000000 求 SHA1 而 get_serverTime 非零分支随
		// floor(getTimer()/1000) 整秒漂移（CommonData.hx:163-167），setter
		// 与 getter 跨秒边界即红（#328 run 首轮 sha1('1700000001') 实证）。
		// serverTime 受控值注入面（tools.ServerTimePin：直写静态位钉
		// _serverTime==0 纯分支——不触 getTimer，非零锚结构性带窗、公共
		// setter ±1 守卫会静默吞 0 邻域赋值，选型登记见该类头）+ getKey2
		// 确定性重造（SHA1("0") 锚 + 跨秒边界自证）；旧用例与 setup 锚点
		// 从 MainDataTest 迁出（// changed for #354）。同族 FRequestTest
		// 非零定点另单跟进——#409 已收口（mc.fBridge.
		// FRequestDecorationTimeTest + shim.ServerTimeClock 受控钟注入面）
		runner.addCase(new mc.model.MainDataGetKey2Test());
		// issue #382（write-tests 阶段，对 throw stub 失败）：[真机收获手失灵]
		// 触屏手势审计日志接线——吞灭来源/工具选中链/命中面四候选判据面。
		// 被测 shim.TouchGestureAuditModel 是纯判定核（只产 {level,
		// category, message} 行三元组，不落盘）；契约测试钉四候选各一个
		// 手势序列的日志行两两可区分（C1 长按配对 long-press / C2、C3
		// 武装残留 armed-residue+noPairedClick 预警 / C4 命中面分叉
		// __crop__ 放行），C2/C3 同来源靠吞灭行的 cursor 名+命中链区分。
		// 类别与来源词表登记在 DiagLog（CAT_GESTURE + SWALLOW_* 三词）；
		// TouchInputRuntime 喂入/落盘接线归 implement，真机日志导出裁决
		// 归所有者侧（验收 3）
		runner.addCase(new shim.TouchGestureAuditModelTest());
		// issue #383（write-tests 阶段，对 throw stub 失败）：[真机收获提醒
		// 迟到] 入场 LandPickIcon 有时不显示/显示慢、刷新后才出——
		// onDataInitialized 三门闸+get-output 网络轮审计日志接线。被测
		// shim.LandPickAuditModel 是纯判定核（只产 {level, category,
		// message} 行三元组，不落盘）；契约测试钉四态可区分（早退
		// entryEarlyExit 数据先于瓦片 / 门吃了 entryGates swallowed
		// gate=hitTest|wild 带当下触点坐标 / 数据晚到 getOutput req/rsp
		// 行对照 count=0 mature>0 放置行 / 放置失败同形放置行无网络行），
		// 三门各构造一种输入（items 空判/hitTest 触屏错配/wild 闸）。
		// 类别与判词登记在 DiagLog（CAT_LANDPICK + GATE_HITTEST/
		// GATE_WILD）；FarmLandsView/FarmLandModel 汇聚点接线归
		// implement，真机日志导出裁决归所有者侧（验收 2）
		runner.addCase(new shim.LandPickAuditModelTest());
		// issue #384（write-tests 阶段，对 throw stub 失败）：[真机性能]
		// 静态图标永不复取——商店静态图（种子/道具图标、页签背景图）每次
		// 打开商店都重新走网络，图标迟到、后端浪费流量；原版跑在浏览器、
		// 重复取回由浏览器 HTTP 缓存层兜着，android/cpp（lime/curl）无此层，
		// 本单在仓内补等价物（首取落本地、续开秒出）。被测 shim.IconCache
		// 是纯缓存核（存储经注入面 IconCacheStorage 喂假件，不发网络、不碰
		// 显示对象、不碰真文件系统）；契约测试钉 issue 完成标准 1 的六面：
		// 命中（同会话+跨重启持久命中，内容逐字节一致＝完成标准 2 的可对比
		// 钉）/未命中（首发处置+落盘懒+键＝URL sha1）/在途合并（一发网络
		// 多方交付，登记序、每交付独立拷贝；失败交 null 清在途可重试）/
		// 逐出（LRU、命中刷新使用序、使用序跨重启不漂、满容先逐再写）/
		// 版本清（版本键换代即全清、首启不清）/广告族不缓存（服务器下发
		// 旋转图恒 Bypass、连存储都不读，误路由 completeFetch 也不落盘），
		// 另钉两个防御面（脱钩 completeFetch 静默忽略、容量 0 退化但定义
		// 良好）。选型裁决登记在 IconCache 类头（sha1 键/前缀锚定/LRU/
		// 拷贝交付/清单保序）；ExtLoader android/sys 接线（#if 门排除 eval）
		// 与 files/icon-cache/ 文件实现归 implement，真机验收归所有者侧
		//（issue 验收 3）
		runner.addCase(new shim.IconCacheTest());
		// issue #410（write-tests 阶段，对未修复的红）：[真机崩溃面]
		// LandPickIcon 懒建失败链两处无判空 null 崩——creatCanPickIcon 的
		// asMovieClip(null) 后 :50 mouseChildren 裸写、play() :40-41 末两行
		// 裸用（原版同形，#274 族 getMaterial-null 崩真机先例）。契约测试钉
		// issue 的两处防护（creatCanPickIcon 失败早退不留半态 + play() null
		// 安全，含失败链生命周期组合）+ 一条夹具前提 canary：失败路径靠
		// 「eval 无库 → getMaterial("canPickIcon") 回 null」驱动，前提是
		// CanPickIcon 不被任何测试代码锚进编译单元（eval 按引用收模块，
		// 探针实证——锚定即互斥，故成功懒建路径归 CI 门禁不在此测）；
		// moveTo 的第三处裸用（#427 修复前 :87，AS3 锚 LandPickIcon.as:70）
		// 在 #410 两处修复后仍崩——#410 时归 followup，#427 起同类的
		// moveTo 组用例收口（write-tests 阶段新增，修复前红）。
		// 登记型偏差候选进 PR 正文。
		runner.addCase(new module.mainScene.farmLand.widgets.LandPickIconTest());
		// issue #437（write-tests 阶段，对未修复的红）：[真机黄格变黑闪退]
		// TouchInputRuntime 辉光识别 × CacheHiRes 滤镜缩放的组合缺陷——两 shim
		// 各自的单测都绿、真机顺序组合才爆：选中背包格子加 TOOL_GLOW（blur 6，
		// TouchInputRuntime.hx:190）→ 同帧 EXIT_FRAME 被 CacheHiRes 按 k≈2.285
		// 乘（blur 13.71）→ 下一次复扫 indexOfGlow 只认 blur==6（:1087）不认
		// 自己缩放过的辉光 → 再加一件 → 签名变 → 整组再乘 k → 指数叠（issue 表：
		// 复扫 6 blur 854、复扫 7 blur 1952 ≈ 3.4GB 位图）→ 黑格 + 真机闪退；
		// 换选摘除同因失效（旧格辉光摘不掉）。本门 = 两 shim 真机帧序组合
		// （ENTER_FRAME 复扫心跳 + 同帧 cache.tick，显式 k = 2.28515625）钉
		// issue 测试节六面：20 轮复扫辉光恒一件/blur 恒 6k、换选旧格摘新格一件、
		// 同格另带可缩放滤镜不随辉光增删被再乘（保持 5k）、牧场工具钮同 20 轮、
		// 缩放 blur 上限 255（openfl GlowFilter.blurX 文档值域）、k=1 组合行为
		// 不变（恒绿钉）。修复前五面红、k=1 面恒绿。
		runner.addCase(new shim.TouchGlowCacheHiResTest());
		// issue #440（write-tests 阶段，对未修复的红）：[触屏] 点击地块显示
		// 详情并保持，点别处才收起（取代长按）。spec/interaction-map.json
		// hover-detect 条所有者修订（2026-12-28 approved）：农场地块
		// LandItemRender 轻点即合成 over 调出详情、抬起后不消失，下一次任意
		// 按下合成 out 收起（点到另一块地换显）；按住多久松开都算一次点击
		// （无 500ms 到点判定）、配对 CLICK 不吞（工具动作照常执行）；荒地与
		// 扩建牌不适用。三个受测面：TouchGestureModel 常显支（onDown 第 5 参
		// persistentTarget——默认 false 行为一字不动）、TouchGestureAuditModel
		// 常显回报（#382 词表新增 tip=persist、不武装配对账、未吞 CLICK 行成
		// 常态）、TouchInputRuntime 接线（findLandInfoTarget 静态解析 + 真实
		// FarmLayer/LandItemRender 全链：over 派在渲染器本体不是叶子、离树
		// 叶子照收、荒地不走常显、离树渲染器走 FarmApplication.hideTip 兜底、
		// #321 合成 ROLL_OUT 的场景层排除不回退）。
		runner.addCase(new shim.TouchGesturePersistentTest());
		runner.addCase(new shim.TouchGestureAuditPersistentTest());
		runner.addCase(new shim.TouchLandInfoWiringTest());
		// issue #450（write-tests 阶段，除注明「现状即绿护网」的未就绪面外
		// 对修复前实现失败——recordSymbolReady/isSymbolReady 是 throw stub）：
		// [仓库/商店图标恒显「加载中」1 秒+] 六族瓦片「符号已绑过时间轴则
		// 跳过 1 秒延迟当场出图」的帧驱动契约——商店 CropItem（含验收 4：
		// 快路径置 _loaded、同 data 重写早退）/CropItemVip/FishItem、仓库
		// PlantRenderItem（含卡片/水晶不走快路径两条边界钉）/FishRenderItem、
		// 消息 HistoryItem（作物行读 cId/成鱼行读小写 cid 两路镜像）；
		// SymbolClassReadyTest 钉登记契约本身（未登记符号 getClass 可解析也
		// 不就绪＝「禁用 getClass 判就绪」的机器面、登记不泄漏兄弟/异族、
		// 符号名公式钉——现状即绿护网）。共用驱动/计数/接线收
		// test/support/IconDelayHarness.hx（类头四节机制说明）；每族三笔
		// 原延迟语义（30 帧/取消/单次）现状即绿护网，已就绪与混排面修复前
		// 必红。作物 id 9501-9534/鱼 id 8101-8124 按文件分段独占，与真域
		//（作物 ≤1208、鱼 1-17）不撞
		runner.addCase(new shim.SymbolClassReadyTest());
		runner.addCase(new module.shop.widgets.CropItemIconDelayTest());
		runner.addCase(new module.shop.widgets.CropItemVipIconDelayTest());
		runner.addCase(new module.shop.widgets.FishItemIconDelayTest());
		runner.addCase(new module.warehouse.house.widgets.PlantRenderItemIconDelayTest());
		runner.addCase(new module.warehouse.house.widgets.FishRenderItemIconDelayTest());
		runner.addCase(new module.messages.widgets.HistoryItemIconDelayTest());
		// issue #473（write-tests 阶段，对 stub 失败）：[确定性闪退] 点头像或
		// 左侧消息图标开「个人信息」窗即崩——ProfileCost.addText 的样式文字
		// 含空规则 a:link{}，openfl 9.5.2 的 CSSParser.parseRules 读 null 的
		// arr.length（CSSParser.hx:54 ← getMatches :616 零匹配返 null）空引用
		// （android 模拟器 run 52516653706；eval 同抛、形态 "Null Access"）。
		// 契约三条：ProfileCost.LINK_STYLE_CSS 样式常量（implement 去空规则）
		// parseCSS 不抛且 a:hover 的 textDecoration=underline——修复前 stub
		// 持原文必红；引擎钉板带空规则原文必抛（openfl 修好时绿转红、提醒
		// 恢复原文）；RedUpWindow/ShopView 两段同文样式文字正常解析不受影响。
		runner.addCase(new module.messages.widgets.ProfileCostTest());
		// issue #474（write-tests 阶段，对 stub 失败）：[启动进度] 进入游戏时
		// 显示进度条和正在加载的内容，取代白屏——BootProgressModel 纯状态机
		// 契约：URL→项目表（全 URL/相对/版本漂移形态、未知忽略、重复计一次）、
		// 任意完成顺序只增不减全完成=100、文案选取（已起跑未完成里权最大、
		// 同权表序先者、空档 fallback「正在布置农场」）与 3 秒「（已等 N 秒）」
		// 后缀（时长自所属阶段起跑计）、重试归零+旧代际忽略（onFileComplete
		// 是唯一挂在 guardBootCallback 之外的挂点）、移除时机九则（双条件下一
		// 帧、bg 失败两序、sceneReady 后 5s 兜底、移除后不复活、终态）、IDLE
		// 早退路径不盖、bgCoverRect 铺满居中裁切几何表（2340/2400/1920×1080、
		// 4:3、超宽分支）。显示层（android-only 盖板、进度条绘制、JNI
		// hideBootCover 交接）归 implement 的 src/shim/BootProgress.hx + CI/真机。
		runner.addCase(new shim.BootProgressModelTest());
		// issue #470（write-tests 阶段，对未修复实现失败）：[点击丢失] 重开
		// 游戏后第一次点商店没反应——素材已预载时 lime Future.onComplete 立即
		// 回调，Module.onLoadModuleFile 的 _loadEvent/_loading 还没记下。
		// LocalSwfLoaderTest 钉 shim 契约：已载入素材的完成/失败不在 load()
		// 返回前通知、泵后恰好一次、未载入不额外推迟、LoadForensics 终态保留；
		// ModuleTriggerRedispatchTest 钉模块面：MSG_SHOW_SHOP 重派恰好一次 +
		// _loading 落 false + 二连击只加载一次只开窗一次
		runner.addCase(new shim.LocalSwfLoaderTest());
		runner.addCase(new framework.base.ModuleTriggerRedispatchTest());
		// issue #452（write-tests 阶段，对未修复实现失败）：[触屏播种手感]
		// 两块——现象 1「背包选中种子的高亮不明显」：TouchBagGlowStyleTest
		// 钉新滤镜参数（橙色 0xFF6600/内侧/blur 8/strength 6）七面——悬停
		// 滤镜共在（游戏侧 ColorMatrix 提亮真锚，增删高亮不碰它）、「互不误认」
		// 两方向机器面探针（种入黄形背包识别不得认错/种入橙形工具栏识别不得
		// 认错）、农场工具栏钮态黄色 TOOL_GLOW 恒绿钉（牧场半边由
		// TouchGlowCacheHiResTest 测试节 4 未动钉住）、新样式 20 轮稳态 + 8k
		// 对账/换选移位/k=1 基值 8——测试 1/2/5/6/7 对现状红、测试 3/4 恒绿
		// 回归钉；TouchGlowCacheHiResTest 背包面四用例移除对旧样式的断言
		//（// changed for #452——issue 指令原地改新参数与流水线「旧测试保持
		// 绿」核验冲突，故样式断言去新用例）、#437 回归不变量改以样式无关
		// 形态保留（GlowFilter 总件数、blur 跨轮恒定），修复前后都必须绿。
		// 现象 2「种子图消失得慢」：TouchCursorFixedWindowRegisteredTest 钉
		// 注册值与接线（FARM_NO_SEGMENT_WINDOW_MS = 250 红面/牧场 600 不动/
		// 倒挂保证/runtime 喂注册值）——固定窗收层规则与动作段播完规则由
		// TouchCursorFixedWindowTest 注入值既有测试钉死（issue 原文「不用
		// 重写」）
		runner.addCase(new shim.TouchBagGlowStyleTest());
		runner.addCase(new shim.TouchCursorFixedWindowRegisteredTest());
		// issue #459（write-tests 阶段，对实现前状态失败）：[装饰不显示]
		// 预览和购买装饰后农场画面没变化——734 个装饰素材只打包了 4 个。
		// DecorAssetReconcileTest 钉对账门：nc_data.php item_info asset_id.m
		// 全量装饰 swf ↔ libraries.xml 声明 + legacy-assets.txt 同步行、
		// 豁免登记三类五件精确（missing：diy/627/669 部署包无文件；corrupt：
		// diy/265 adler32 校验坏；pipeline：diy/62/64 转换崩——implement
		// round-1 回退裁决，逐件证据见该测试豁免登记）、库 id 全局唯一；
		// shim.LocalSwfLoaderIdTest 钉消歧映射：装饰 diy_ 前缀、装饰/看板/
		// 鲜花三族同号互异、board_/snd1_/snd2_ 等现有映射不变
		runner.addCase(new DecorAssetReconcileTest());
		runner.addCase(new shim.LocalSwfLoaderIdTest());
		// issue #460（write-tests 阶段，对 throw stub 失败）：[鱼塘] 「池塘成功
		// 开启」窗口空白且位置偏——相对图址在 android 上加载不到：补全函数
		// shim.ImgUrlBase（相对图片地址 → <后端>/home/qqfarm/core/、绝对原样、
		// / 开头与空值透传、后端地址末尾有无 / 都不双斜杠；规则自
		// IconCacheRuntime.resolveForFetch 单源提出，无 CGI 的 .php 后缀门）与
		// PostWindow.imgUrl 取址步骤（resolveImgUrl 薄委托——nc_addon.php:98
		// fishTutorial 相对址经 WaterGrayOpen 直拉取不到的根因面；eval 无法观察
		// Loader 请求，取址步骤即单测面）
		runner.addCase(new shim.ImgUrlBaseTest());
		runner.addCase(new common.view.window.PostWindowImgUrlTest());
		// issue #461（write-tests 阶段，对 throw stub 失败）：[android 键盘]
		// 收起键盘后底部留黑边、工具栏被盖住一半——键盘弹出时系统退出全屏、
		// 收起后没人重新进入（推断未证实，SDL 自带恢复依赖已弃用回调）。
		// KeyboardRestoreModelTest 钉触发判定核（shim.KeyboardRestoreModel
		// 状态机）：issue 测试节三条原文的实现化——失去焦点触发一次（防抖
		// 到点恰一条、reason 记首信号）、连续切换输入框不重复触发（防抖窗
		// 内 focusIn 取消、过时 out 忽略、慢切不取消）、没弹过键盘不触发
		//（IDLE 全序列零输出），加 episode 独立性/双信号归因/drain 拷贝
		// 语义机器面；防抖时长是 issue 未指定的 agent 自决项，构造注入、
		// 测试不钉注册值。KeyboardRestoreLogTest 钉诊断行渲染单源（shim.
		// KeyboardRestoreLog）：issue 要做什么 1 的 focusIn/focusOut/
		// winResize 三行 + restore 行，窗口物理宽高 × 舞台逻辑宽高并排
		//（win 不变而黑边在 = 全屏丢失；win 变过又变回 = PlayerBox 要跟
		// 恢复——推断证实/证伪的判据读数）、类别 keyboard 与 DEBUG/INFO
		// 级别词表。PlayerBoxViewportTest 钉视口重算纯公式（shim.PlayerBox.
		// viewportHeightFor，install 现行实现的逐字提取单源）：2340×1080
		// →473 实机读数、上限 SCENE_HEIGHT 钉回、压矮-恢复一去一回对照对。
		// runtime 接线（事件采集/输入型过滤/恢复执行/android 闸/落盘）归
		// implement，真机复测归所有者侧自动测试（issue 验收不阻塞合并）
		runner.addCase(new shim.KeyboardRestoreModelTest());
		runner.addCase(new shim.KeyboardRestoreLogTest());
		runner.addCase(new shim.PlayerBoxViewportTest());
		// issue #533（write-tests 阶段，对现行实现失败）：[画面闪动] 用过
		// 输入框后状态栏闪一下——#461 给 KeyboardRestoreRuntime.restore()
		// 加的「翻转恢复 window.fullscreen（先 false 再 true）」每次执行都
		// 让系统状态栏露出 0.1~0.5 秒（模拟器六段录屏六次三闪），而它要修的
		// 黑边其实在实体键盘按键后才出现、加不加它都在（#533 实测：键盘
		// 弹出/收起全程窗口尺寸不变，恢复动作本不需要）。FullscreenWrite
		// ScanTest 钉源码形状：src/ 全部 .hx 去注释后不得有对 .fullscreen/
		// .displayState 的赋值（只匹配赋值不匹配 == 比较、扫 0 件判失败），
		// 基线命中恰两笔＝restore() 的翻转两腿，#533 删掉即绿；全屏翻转的
		// 症状只在真机可见，源码扫描是它唯一的机器面。KeyboardRestore
		// Model/Log 与 PlayerBoxViewport 三测试一条不动（#483 要复用「输入
		// 何时结束」判定，旧测试不许从报告里消失）。
		runner.addCase(new shim.FullscreenWriteScanTest());
		// issue #462（write-tests 阶段，对 throw stub / 无改写接线失败）：
		// [触屏提示位置] 长按调出的提示放手指右下方被手挡住（所有者
		// 2026-12-29 真机反馈）——需求源 spec/interaction-map.json hover-tip
		// 条所有者修订（approved:true）「显示在手指左上方：右边不超过手指
		// 位置，下边在手指上方至少 45 个逻辑单位；左边放不下就贴屏幕左边、
		// 仍在手指上方，上方放不下就放到手指左侧；任何情况都不放在手指右
		// 下方」。TouchTipPlacementTest 钉摆放纯函数（shim.TouchTipPlacement
		// .place——issue 实现方向「位置计算提成纯函数」）：测试节表驱动六
		// 用例（中间/靠左/靠上/左上角/右下角/提示比舞台还宽）+ 高向防御行
		// + 跟随严格变化契约（未钳位域），断言面＝「不超出舞台」按维分解
		// + 「不与手指右下方开象限相交」+ 各钳位规则的逐字落点；TouchTip
		// PlacementWiringTest 钉接线（替身 stage + 真实 TouchInputRuntime/
		// FarmLayer/TipLayer/TipControl + 真派发 msgCenter + MaterialFakes
		// 下真 MouseTip/LandInfoTip——长按链全真、合成钟锻造无 sleep、
		// 300ms Timer 直调接管、帧钩子 ENTER/EXIT 两入口覆盖）：issue 测试
		// 节四条原文的实现化——首次可见位置是新位置（严格位＝纯函数输出，
		// 宽高度量自 rig 事实）、容差内移动跟随同规则、抬起后换目标长按
		// 重算、LandInfoTip 恒 (mX−60, mY−120) 不变（稳定性契约——stub
		// 阶段平凡绿，implement 扩出跟随族即红）。帧钩子入口/族判定机制
		// /html5 不变/牧场 scope 归 implement 不进单测的面
		runner.addCase(new shim.TouchTipPlacementTest());
		runner.addCase(new shim.TouchTipPlacementWiringTest());
		// issue #465（write-tests 阶段，对 throw stub 失败）：[界面隐藏]
		// android 隐藏好友侧边栏和刷新按钮（功能保留），点农场图标时一并
		// 同步金币元宝。两件测试面：①RefreshButtonTest 追加的 #465 节
		//（shim.RefreshButtonTest 已在 #143 块注册，同 case 内新增用例）
		// 钉金币同步的第二个触发点——shouldArmBackfillOnSwitchUser 纯判定
		// 表（载荷 null + 在家 + 在飞闸开三条件，农场图标 "farm" 分支派发
		// 面 src/module/uitools/UIController.hx:271-273 与按钮在家点击同
		// 频道同载荷；逐行对应 issue 测试节：在家图标触发武装、好友农场/
		// Friend 载荷/__reload__ 载荷不武装、在飞判断同样覆盖）+
		// onSwitchUserMessage 实例层端到端（金币、元宝等于服务器值、第二
		// 次应答不再改、金币零差不挡元宝差、按钮自己点击的两处不重复处
		// 理、在飞期间触发不能让好友账户的应答改错 host 的账）；
		// ②AndroidHiddenUiTest 钉 android 隐藏面闭集（恰好友层
		// LAYER_FRIEND + 刷新按钮本体名 "__refresh__" 两件判真，LAYER_
		// TOPMOST 与其余十层与未知名全假——判定核/接线分离，#if android
		// 接线与 html5 不变归 implement 与场景对拍面）。RefreshButtonTest/
		// RefreshScenarioContractTest/RefreshMoneyScenarioContractTest
		// 一条不动（issue 原文「原样通过」）
		runner.addCase(new shim.AndroidHiddenUiTest());
		// issue #467（write-tests 阶段，对 src/shim/HtmlTextFirstLine.hx 的
		// throw stub 失败）：HTML 文字框光标归零共用函数 HtmlTextFirstLine.
		// applyToTextField 的契约钉板——牧草购买窗详情串超高被 openfl 的
		// htmlText-光标跟随滚动（TextField.hx:2602-2604 → :2388 布局收尾
		// 重放 → __updateScrollV）滚离首行：处理后停在 scrollV == 1 且
		// 二次布局稳定；幂等重入不置脏、滚过的不拉回；白萝卜对照（放得下
		// 的字段无可见变化）；可输入/选字中/代码主动滚过（控制台形态）三类
		// 不被触碰。字段按 swf 库实例化次序复刻 cropDetail 形态
		// （farmui_full_v_40/swf.xml cid 572），详情串真调 buildContent。
		runner.addCase(new shim.HtmlTextFirstLineTest());
		// issue #468（write-tests 阶段，对 src/shim/InGamePayModel.hx 的
		// throw stub 失败）：[元宝买不了东西] 元宝付款出口的纯逻辑核——原
		// 版元宝付款经网页付款页（pay.php+pay.htm，SwfAppLib.pay.showBuy 弹
		// iframe，c1.js:1040）完成，手机上没有网页、QQOutlets.available 恒
		// false 把它一起关掉。契约测试钉 issue 要做什么的全部可测面：
		// url_params 解析表（cgi_farm_shop_pay.php:84 回显九字段，每 shopType
		// 一条真实形状，含飞机 ai 空串）/payitem 编号表（pay.php:74-143
		// app==353 分支表逐行，黑土地「后端已加过 1 不要再加」、飞机不
		// 支持类型→null 不静默）/确认窗规格（标题「购买道具」c1.js:1072、
		// 两行文字 pay.htm:23+pay.php:35-36、元宝不够 pay.php:44、buy_fb==0
		// 与不支持类型 pay.php:40、恰好买得起不拦）/扣款闸（一次确定一次
		// 请求、等待期间连点只发一次、元宝不够/buy_fb==0/编号缺位零发送、
		// 超时后不重发）/gb_buy 回复裁决表（成功 tId/itemId 两形状、扣款数
		// fb/FB 都认原样负数、code:50 msg 与 code:0 direction 透传、传输层
		// 失败三形状归一 issue 原文「网络异常，请重新打开商店核对元宝」）/
		// 回调载荷 {ret:"ok"}（c1.js:1046-1051 setBoughtRes）。窗口真实开闭、
		// mod=gb_buy 网络层接线（reload 重试保持关闭）、Session 元宝更新、
		// 原回调派发归 implement + CI 场景/真机验收（issue 验收节：500 元宝
		// 买 5 元宝化肥→495）。裁决项登记在 InGamePayModel 类头。
		runner.addCase(new shim.InGamePayModelTest());
		// issue #483（write-tests 阶段，对 throw stub 失败）：[画面适配]
		// 偶尔进游戏后底部留一条约 125 像素高的白边——PlayerBox.install
		// 只在启动读一次窗口宽高（系统栏未隐藏时高≈954），窗口变 1080 后
		// 画面不跟（宽度同理 2273/2400 漂移）。ViewportRemapModelTest 钉
		// 重算判定核（shim.ViewportRemapModel，长在 KeyboardRestoreRuntime
		// 现有接线上）：remapHeightFor 纯函数表（issue 测试节六行：2400×
		// 954→407、2400×1080→461、2340×1080→473、1920×1080→576、宽度
		// 不大于 860 不处理、高度封顶 800）+ 与 viewportHeightFor 单源
		// 转发互证；先 954 后 1080 按最后尺寸重算（画面高度=直接用 1080
		// 算的 461）；键盘 episode 内变化只记账、结束有变才补算一次；重
		// 复通知不重置稳定钟、只算一次；尺寸没变零产出；1080→954→1080
		// 0.6 秒 transient 零重算、954 稳定满时长恰一次（stableMs 构造注
		// 入、不钉注册值）；宽度 2273→2400 只宽变也重算、≤860 门内通知
		// 整体忽略、真变化重起钟、open 幂等、drain 拷贝语义/发生序。
		// ViewportRemapLogTest 钉 install/remap 两行渲染（窗口宽高、缩放
		// 全精度、画面高度三要素——宽度必须在行里；win Std.int 截断）与
		// 类别/级别词表（复用 CAT_KEYBOARD、双 INFO 状态变迁行）。runtime
		// 接线（现有监听喂本核、Remap 执行 remapToWindow、UI 跟随者
		// Event.RESIZE 通知、日志落盘）归 implement，真机连续重开 10 次归
		// 所有者侧自动测试（issue 验收：不阻塞合并）。
		runner.addCase(new shim.ViewportRemapModelTest());
		runner.addCase(new shim.ViewportRemapLogTest());
		// issue #484（write-tests 阶段，对 not-implemented stub / 无闸接线 /
		// 缺陷读写通道失败）：[触屏] 买完东西后多出一条说明一直不消失；长按
		// 「升级土地」却没有说明。三个受测面：①TouchTipGateModelTest 钉悬停
		// 提示准入闸的纯判定核（shim.TouchTipGateModel——issue 要做什么第 1
		// 条原文「没有手指按着、又不是触屏层自己合成的，就拦下」的机器化：
		// 手指/授权双通道或允表、授权独立于手指态且抬起不关、配对冲账 out
		// 是唯一关闭口、幂等防御位）；②TouchTipGateWiringTest 钉接线（替身
		// stage + 真实 TouchInputRuntime/FarmLayer/LandItemRender + TIP 总线
		// 直用 rig.app 生产同通道 + 合成钟锻造无 sleep + 原生 ROLL_OVER 的
		// __dispatchEvent at-target 复刻）——issue 测试节前三条原文的实现
		// 化：窗口关闭穿透 show 拦下 + TIP_HIDE 联动收编、长按满 500ms 显示
		// 抬起收掉、点地块详情授权期放行收起后回拦，外加按下期穿透放行的
		// 稳定性钉；③ToolBarTipTextTest 钉「写读同一通道」端到端（空实例
		// 驱动三写入法 + ROLL_OVER → onToolRollOver → showTip 记账）——
		// 爪印/升级土地对 ClipProps 侧表红（缺陷：只写 ToolBase.tipText 自
		// 有属性），普通锄头参照面 pre-fix 即绿。拦截手段/优先级取值/
		// TouchInput.hx 类头更正/handbook 补充归 implement 不进单测的面。
		// TouchInput/TouchGestureModel 既有测试一条不动（issue 原文「现有
		// 测试原样通过」）
		runner.addCase(new shim.TouchTipGateModelTest());
		runner.addCase(new shim.TouchTipGateWiringTest());
		runner.addCase(new module.uitools.widgets.ToolBarTipTextTest());
		// issue #509（write-tests 阶段，对实现前状态失败）：[装饰] 「告示牌」
		// 页所有格子空白无图——loadBillBoard 用裸 Loader 网络加载 swf，没走
		// LocalSwfLoader 本地库。三个受测面：①BoardAssetReconcileTest 钉对账
		// 门：nc_data.php <boards> 段 35 个看板 swf ↔ libraries.xml 声明 +
		// legacy-assets.txt 同步行、豁免恰 1 件（missing：board/90019.swf 部署
		// 包无文件，原版这一格也没有图）、部署包缺失集 == 豁免集（新缺失当场
		// 红）；write-tests 全量普查零 LEAK（swf_code_audit）、zlib 全过、34
		// 件转换全过——豁免别无借口件；②shim.LocalSwfLoaderBoardIdTest 钉
		// 映射（恒绿）：diy/board/5.swf → board_5、与 diy/5.swf 的 id 不同，
		// 加既有 board_1 与新入库 90020/90473 号段；③common.view.
		// MaterialProxyBillBoardTest 钉 loadBillBoard 本地化（对实现前状态
		// 失败——eval 上裸 Loader.load 在 openfl Loader.hx:411 直接抛）：走
		// 本地取库通道、完成后子对象 94×94 居中 + _loaded + 回调内
		// hideLoading、#470 推迟窗内换牌最后显示后一个、移除格子的完成回调
		// 零伤害（不抛/不回挂/不写坏 childObjcet——issue 注意事项「回调不会
		// 改到别的牌子」的移除半边）。
		runner.addCase(new BoardAssetReconcileTest());
		runner.addCase(new shim.LocalSwfLoaderBoardIdTest());
		runner.addCase(new common.view.MaterialProxyBillBoardTest());
		// issue #512（write-tests 阶段，对 not-implemented stub 失败）：[牧场入口
		// 2/7] mcloader 配置层——①common.INITest 钉 INI 六取值方法
		// （getModuleUrl/getMaterialUrl/getHost/getCommonUrl/loadingUrl/
		// getMaterialTip）与 getPostUrl mode/xymode 分支在 php 生成的 mc_main
		// 真实配置样本（test/fixtures/mc-main.xml）上的行为：五素材 farmui1/
		// farmui2/commonui/wild_ui/title 配置序、无 size 属性空串、moduleList2
		// 不入查询路径、null-data 降级、loading/submodule/postUrl@common 缺位
		// 空串（mc_main 配置即如此）；②common.LocalDataTest 钉 set useflag 位串
		// 解码（qzone/xymode=="" 支读位 7、xiaoyou 支读位 6、steal/login 恒
		// 位 5/4、短串/非"1"字符）与四个行内初值（YD_FONT_COLOR/CSS 两串/
		// module）；③com.qzone.corelib.js.JSProxyTest 钉 JSProxy 缺方法的宿主
		// 不可用兜底（checkLogin=0/getSex=1/getParams=null 等逐字不对称）与
		// getUserPortraitUrl 数字分片 %4+1/campus 尺寸档位后缀纯拼接。
		runner.addCase(new common.INITest());
		runner.addCase(new common.LocalDataTest());
		runner.addCase(new com.qzone.corelib.js.JSProxyTest());
		// issue #513（write-tests 阶段，对 not-implemented stub 失败）：[牧场入口
		// 3/7] FarmWorld 启动链与牧场自己的启动参数。四个受测面：①FarmWorldTest
		// 钉 changeParamters 两种 mode（"1"→Version.QZONE+_qz 尾缀、否则 Version
		// 无名常量("")+_xy 尾缀；去尾缀复制只写 param1、原键保留）、农场参数
		// 对象逐键不变（FlashVars.inject 真通道建对象、牧场驱动后键面/值零改
		// 动——农牧同进程共存的硬约束）、loadXMLComp 素材表（动物配置 splice
		// 素材首位+配置序五素材、主文件条后压 [0]、加载条推进三件、
		// maxThreadCount=4、超时臂）、completeHandler tXML 合并（INI 里能取到
		// animals——经 INI.iniNormalize 读取面、首末两只逐字、materialIndex/
		// 加载条推进、loadedInfo 条数——bytesTotal 原版从未写入、不钉跨目标
		// undefined 串接）、三种出错路径各派发一次 LOAD_ERROR（issue #513 的
		// 登记型偏差）+ 原文文案/Verdana 30/TextField；②shim.McFlashVarsTest
		// 钉 mc.htm 39 键渲染表（37 字面量键 + mode/pageDomain；模板变量
		// common.php:69/:8-9/:93 + _qsc.php:16-17 渲染值）、每次 create() 全
		// 新对象（改一不影响另一）、农场专有键（hmv2level/config_url 三件/
		// mill/uinMode 等）不串进牧场键面。
		runner.addCase(new FarmWorldTest());
		runner.addCase(new shim.McFlashVarsTest());
		// issue #514（write-tests 阶段，对实现前状态失败——217 件被引用
		// swf 未声明）：[牧场入口 4/7] 牧场素材清单与缺口：脚本对账。
		// PastureAssetReconcileTest 是 tools/pasture_asset_reconcile.py 的
		// 独立 Haxe 镜像（不 import 工具、逐句重推——两份推导必须同结论），
		// 五个不变式：①普查锚（配置 34 址 + product 293/aswf 594/z 装饰
		// 178/限购瓦 4/hunter 13/野战 wildanimal 5+weapon 7/叫声两声道门
		// 数——门谓词逐句复刻运行期公式：声道 1 sound="1" ∩ 在售 34 头、
		// 声道 2 ("小贴士："+tip).indexOf("    ") 门开 292/299、7 条行内
		// tip 门关且盘上无件、盘上 56 件全部门开）；②非豁免盘上 swf 逐件
		// libraries.xml id == libraryIdForUrl(运行期 URL) + path 落
		// assets/legacy/source/core/<rel> + legacy-assets.txt 精确行
		//（同 commit 改），豁免件零声明零清单行，已打包钉 1204；③豁免
		// 13 件逐件理由（main_swfs 5/#249 钉死 3/LEAK help.swf 1/a361
		// 活动窗 1/声道 1 门关多余件 3）；④配置引用但盘缺的 swf 集合
		// 钉死 8 件 + 外网 CDN 1 件 + 整目录死路 1 族 + 声道 2 门开缺位
		// 235——原版同样 404 的不造件；⑤查询串拦路（upgrade ?v=1 与
		// 496 个 aswf ?v= URL 映射 null——shim 不剥 query 既有缺口，
		// 钉红提醒重跑对账）+ wild_v_37.xml/animal_v_145.xml <assets>
		// 直引。
		runner.addCase(new PastureAssetReconcileTest());
		// issue #515（write-tests 阶段，对实现前状态失败——src/shim/SkinRoute
		// 是本单 stub，getSide/setSide/route 全 throw）：[牧场入口 5/7] 同名
		// 素材分流：牧场用牧场自己的皮肤。SkinRouteTest 四不变式：①默认侧
		// =农场、78 名字 route 恒等现行绑定（农场零变化，src/<名>.hx 活取）
		//——该用例须保持整类第一个执行（断言的是进程未切换的默认侧）；
		// ②普查锚（PastureAssetReconcileTest #514 同款独立 Haxe 镜像：T2
		// 渲染基线 f 帧哈希 61 覆盖 9同/52异、FFDec 按钮四态 PNG 1同
		// Renewal/1异 CameraButton、位图 PNG 1同 VipIcon/12异 Sort0-3+
		// SortMe+VipL1-7、定义类型 1异 ButtonDecorate、钉案 1同 PackClose
		// ——SAME 12/DIFF 66、持有库钉表 44/7/27 first-wins 活体校验、
		// TipBg/WindowBg 哈希锚）；③切牧场后 DIFF 66 各翻持有库、SAME 12
		// 与表外名字不动（多出或缺少都红）、切回全复原；④Master2.
		// setDefaultSkin 九名字（Master2.as:161-172）牧场侧全落 farmui1_v_42
		// + 农场侧零变化。
		runner.addCase(new shim.SkinRouteTest());
		// issue #515（implement 阶段补的第 4 项交付件守卫，对 pre-fix 失败）：
		// ErrorFloatWindow——mc 树 MainCommand.hx:3250 经 getFloatTip 参数直传
		// 间接取材（Master2_v_142 MainCommand.as:3515 同调用；#305 字面量门
		// 盲区），farmui2_v_44#239 无 shim 即素材空白。红面两枚：shim 文件
		// 形态（bind 恰一条 → farmui2_v_44 + @:keep）与 dceAnchor 主表锚行
		//（DceAnchorPasture 勿手改块外）；取材链恒绿钉一枚。
		runner.addCase(new shim.ErrorFloatWindowShimTest());
		// issue #516（write-tests 阶段，对实现前状态失败——src/shim/
		// PastureSwitchModel 是本单 stub，全部方法 throw）：[牧场入口 6/7]
		// 点木牌进牧场、点「农场」回来。PastureSwitchModelTest 钉状态机与
		// 台账：①正常进全链 config→materials→data→场景显示、正常回（决策表
		// + 端口调用形态，源头 toApp(358/353) 分流）；②装载中反复点只起一次、
		// 牧场里收 358（openVipToMcFn）忽略不重复建；③三种失败（配置/素材
		// LOAD_ERROR、45 秒看门狗恰值、玩家数据）都回农场弹「牧场没有加载
		// 成功，请稍后再试」带步+原因；④失败后再进：装载失败重起机、数据
		// 失败断点续跑（含带好友载荷续跑）；⑤显示过的实例常驻复用
		//（SWITCH_INSTANT，bootCount 不增）+ expressUserChange 恰一次（恢复
		// 写之后）；⑥七键共享位台账往返各侧自值（首次进不写、回还农场、
		// 复用进还牧场）；⑦inputEnabled 总门（隐藏侧无动作、装载中两侧都
		// 不吃输入）；⑧10 往返端口调用形态恒定零增长；⑨串门载荷空=自己
		//（标志 false）/JSON=好友（解码入 LocalData）、好友载荷回程
		// RETURN_FRIEND_FARM、好友牧场回再进自己清标志；⑩过代通知（上一轮
		// 迟到回调）一律不作用（#474 教训）。本类注册在 SkinRouteTest 之后
		//（其首用例断言进程默认侧=农场须先跑），setup/tearDown 钉回进程默认。
		runner.addCase(new shim.PastureSwitchModelTest());
		// issue #521（write-tests 阶段，对实现前状态/throw stub 失败）：仓库→
		// 鲜花→「送给好友花束」缩略图 20 格不显示 + 预览动画只黑幕一闪——
		// 缩略图是 module/ui/flower/<n>.gif（android lime 8.3.2 只有 PNG/JPEG
		// 解码器，裸 Loader 全失败；html5 浏览器解码不受影响），预览 swf 未入
		// 库（FlowerPlayer.hx:74 裸 Loader）。三个受测面：①FlowerAssetReconcile
		// Test 钉对账门（对实现前状态失败——20 件全未声明）：allflower.php
		// 20 个花束 id 的 swf ↔ libraries.xml 裸数字 id 声明（#459 装饰让号
		// 后 flower 独占号段）+ legacy-assets.txt 同步行、部署缺失集 == 豁免
		// 集 == 空（write-tests 普查：audit 零 LEAK、zlib 20/20、帧脚本零
		// tag、neko 转换 20/20——无一件可豁免）；②shim.LocalSwfLoaderFlower
		// IdTest 钉映射（恒绿）：module/ui/flower/5.swf → "5"（绝对/相对两形
		// 态），与 diy_5/board_5 互异；③shim.GifDecoderTest 钉 GIF 解码契约
		// （对 src/shim/GifDecoder throw stub 失败）：三样品抽检像素（1 号
		// 透明 idx255 含同 RGB 抗陷阱位、2 号透明 idx53、15 号全不透明 mcs7）
		// 120×120、透明位 alpha 0（按索引判不按 RGB 判）、LCT+GCE 手造件、
		// LZW KwKwK/流中 CLEAR 语义件、截断 10 切点与坏码/欠铺/过铺/空输入
		// 归一 null 不抛不挂（// issue #521「截断的 GIF → 空」）。GIF→
		// BitmapData 三加载点接线与 FlowerPlayer 换 LocalSwfLoader 归
		// implement + CI web-smoke/画面对拍
		runner.addCase(new FlowerAssetReconcileTest());
		runner.addCase(new shim.LocalSwfLoaderFlowerIdTest());
		runner.addCase(new shim.GifDecoderTest());
		Report.create(runner);
		runner.run();
	}
}
