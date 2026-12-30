package shim;

import openfl.display.Sprite;

/**
 * 「子项 mouseEnabled=false 时点击应算给父容器」的 Flash 命中语义桥（平台
 * 差异胶水，非新架构；issue #477）。
 *
 * 为什么需要它：Flash 的鼠标命中沿显示树全量几何求交，mouseEnabled 只决定
 * 谁当事件**目标**——子剪辑 mouseEnabled=false 时，点在它图形上的事件以
 * 最近的交互祖先（父容器）为目标；openfl 9.5.2 的
 * DisplayObjectContainer.__hitTest（:811 起，:859-861 的 interactiveOnly
 * 过滤式）遍历子项时按
 * `interactive || (mouseEnabled && !hitTest)` 过滤，mouseEnabled=false
 * 且不含交互子项的容器**连几何都不参与检测**——内嵌 Shape 子件（Shape 恒非
 * 交互）的鼠标失能剪辑等于整片图形不存在，点击穿透到背景。原版鱼塘
 * （WaterPool.createPool，decompiled pool_v_13 WaterPool.as:463-502）就靠
 * Flash 的穿透到父语义工作：_water/_pool/_stone/_matureFlag 全部
 * mouseEnabled=false，CLICK 等监听挂在 WaterPool 自己身上。
 *
 * wire(container, shapeSource)：让点在 shapeSource 图形区域上的命中以
 * container 为目标（与 Flash 一致），shapeSource 之外的容器区域不受影响。
 * 形状源按引用消费——命中域跟随它当前的变换与内容，不是外接矩形、也不是
 * 一次性拷贝。container 上既有交互子项（开通板、成熟旗内容）的命中链不变。
 *
 * 实现取 openfl 的 Sprite.hitArea（弃「透明可点垫层」方案：那会往显示树塞
 * 原版没有的显示对象，画面对拍门禁面无谓扩大）。openfl 的 hitArea 与 Flash
 * 语义不同、正好是本任务要的形状：Sprite.__hitTest 先照常测子项（交互子件
 * 照常优先命中、目标不变），子项全 miss 才回退按 hitArea 图形判
 * （__hitTestHitArea），且把 hitObject（容器）而非 hitArea 本身压栈——
 * 目标语义与 Flash「穿透到父」一致；命中域只在形状源图形上，不吞容器整幅。
 * 注意 __hitTestHitArea 只在 hitArea.mouseEnabled==false 时才启用（openfl
 * 特有闸），而 Flash 对 hitArea 自身的 mouseEnabled 不敏感——wire 显式把
 * 形状源钉成 mouseEnabled=false：这本来就是「点击算给父容器」语义的前提
 *（形状源是禁鼠标子件），也顺带满足 openfl 的启用闸。
 */
class HitAreaBridge {
	public static function wire(container:Sprite, shapeSource:Sprite):Void {
		shapeSource.mouseEnabled = false;
		container.hitArea = shapeSource;
	}
}
