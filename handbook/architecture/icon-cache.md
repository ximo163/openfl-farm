# 静态图标永续缓存（icon-cache：商店静态图首次取回后持久化）

> 子系统：`src/shim/IconCache.hx`（纯逻辑判定/记账核）+
> `src/shim/IconCacheRuntime.hx`（sys-only 运行时：文件存储、单例、族表
> 登记、URL 解析基址）+ `src/com/qzone/corelib/controls/ExtLoader.hx` 的
> `__iconCacheLoad` 接线点（唯一消费口）。
> 出处 issue #384（2026-12-26 所有者真机反馈：商店静态图标每次开商店都
> 重新走网络——图标姗姗来迟、后端浪费流量、飞行模式全空）。
> 平台胶水，无 legacy 对应物——补的是浏览器 HTTP 缓存层在 android/cpp
> （lime/curl）上的缺位等价物。

## 为什么存在（先把这条读进脑子里）

原版 Flash 跑在浏览器里，静态图（jpg/png）的重复取回由**浏览器 HTTP 缓存
层**兜着——客户端代码零参与、语义免费。android/cpp 的网络栈是 lime/curl，
**没有这层**：每次 `ExtLoader.load(url)` 都真实 curl 一遍。本仓内补等价物：
首取后落 `files/icon-cache/`，续开秒出；飞行模式下命中件照常显示。

**受益面的实证收窄**（implement 落地核实，2026-12-26）：issue 枚举面给了
种子/道具/鱼苗图标与 VIP 页签背景，但翻译仓里——

- 种子/鱼苗** swf 图标不经 ExtLoader**：消费链是 MaterialProxy.setContent →
  RSLManager.requestClass（MaterialProxy.hx:124/:169）→ LocalSwfLoader——
  URL 对上 module 库后由 Assets 本地化取根时间轴，**根本不发网络请求**
  （Crop_<id>_Seed.swf/fish_seed_*.swf 已按 legacy-assets.txt 入库）。
  这一族在本部署里本来就没有「重复走网络」的问题。
- 真正每次进店 curl 的是 **vipseeds 四图**：VipSeedTabBg.jpg /
  VipSeedBuyBg.jpg / VipSeedButtonVip.png / VipSeedButtonNonVip.png
  （// legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_addon.php:
  275/277/279/281 secondList 原文**相对路径**——secondList 条目不带 $url
  前缀，与 nc_data.php 的 assets 不同）。消费点：ShopSeedsPage.hx:352/:360
  与 BuySeedWindow.hx:372/:381（getSecondUrl 原样消费，replaceAppImg 不动
  它们）。secondList 其余非 swf 图（pengyouHead.jpg/vipReturnButton.png/
  landExtPic.jpg）全仓无消费点（rg 普查为零）。

族表仍按 write-tests 规格登记三族（测试表即规格——宽登记无害，锚定匹配下
永不命中的前缀只是死行），真正生效的是 vipseeds 一族。

## 结构（三件各管一段，别越界）

```
IconCache（纯逻辑，eval 单测钉死 13 契约）
  三闸序 策略→在途→存储 → 四态 Hit/Fetch/Join/Bypass
  LRU 逐出（remove 在 write 前）+ 清单版本换代全清 + 每交付一份独立拷贝
IconCacheRuntime（sys-only；html5/eval 编译空壳）
  files/icon-cache/ 文件存储（temp+rename 原子写，I/O 异常全吞降级）
  shared() 单例懒构 + 族表登记（相对三族 + 绝对形态双登记）
  resolveForFetch（相对 URL 补基——curl 只认绝对）
ExtLoader.__iconCacheLoad（#if (sys && !eval) 唯一接线点）
  Hit → loadBytes（COMPLETE 语义逐字节一致）
  Fetch → URLLoader(BINARY) 取字节 → completeFetch → loadBytes
  Join → 等 onJoinResolved 结算
  Bypass/单例 null → 落回原版 _loader.load 逐字不变
```

## 不能破坏的约定

1. **eval 上 `#if sys` 为真**（DiagLog.hx 同坑）——所有 sys 门必须是
   `#if (sys && !eval)`。html5/eval 编译出的 ExtLoader.load 与原版逐字
   一致（浏览器 HTTP 缓存已覆盖——issue 边界原文）；改坏了就是 html5
   回归。
2. **openfl 9.5.2 从不写 LoaderInfo.bytes**（Loader.hx 全文只赋
   bytesLoaded/bytesTotal——Flash 的 contentLoaderInfo.bytes 语义不可得，
   IconCache.hx 类头「implement 补记」节）。取字节必须走 URLLoader(BINARY)
   旁路，不能指望 Loader 完成态给原字节。
3. **键＝URL 原文 sha1、不规范化**（裁决登记 #1）；?domain= 查询串照原文
   入键。锚定匹配（裁决登记 #4）——登记前缀必须与 beginLoad 收到的 URL
   **同形**（相对配相对、绝对配绝对）；vipseeds 族到达形态是相对路径，
   绝对形态双登记只是防御冗余。
4. **原子写在存储实现侧**（temp+rename），核里同步调用——核查觉不到
   「异步落盘」，契约里 write 就是同步完成。
5. **广告/活动图永不缓存**：AdvertisementItem.hx:43-47 的 _img 服务器下发
   会轮换、AlertWindow.hx:270-278 的 picUrl 同为动态——不进族即恒 Bypass；
   接线误路由的 completeFetch 也被核的防御位 1（非族拒收）挡下。
6. **事件面不模拟 PROGRESS/OPEN**（裁决登记 #3）：四个 ExtLoader 构造点
   无人监听 PROGRESS/OPEN（静态排查核实），命中/取回路径的瞬时加载原生
   事件面即此形；COMPLETE 链与原版同源（loadBytes → contentLoaderInfo
   COMPLETE → __onLoaderCompleteHandler），ExtLoader 侧代码零分叉。
7. **竞态守卫**：__iconCacheGen 代际比对——同一 ExtLoader 复 load 时旧
   取回结算不得覆盖新图（completeFetch 仍必调：在途票是缓存面账目，与
   本实例是否还关心无关）；Join 交 null **不重走 beginLoad**（防无界
   重试环——implement 裁决登记，与 _autoRetry 耗尽即终态的原版语义对齐）。

## 行为参数与验收

- 容量 256 条 / 版本键 "v1"（IconCacheRuntime 内唯二调整面——issue 授权
  wiring 自决；内容更新时人改版本键重出 APK 即全清）。
- 真机验收（所有者侧，容器无真机——closing JSON 的 unverified 面）：
  二次进店秒出；`adb shell run-as com.qfarm.openflfarm ls files/icon-cache/`
  非空；飞行模式命中图标照出；DiagLog CAT_NET 行首开有取图行、二开无
  （命中走 CAT_ASSET debug 行对照）。
- 脱敏注意：图标 URL 无凭据（纯路径），DiagLog netBegin/netEnd 的
  sanitizeUrl 通道照旧过——无 `?` 的 vipseeds URL 零影响。

## 给下一个 agent 的指路

- 加新永续族：IconCacheRuntime.shared() 里登记（前缀+理由），测试表
  registerConfigFamilies 同步加（两表同词同序是规格钉）；先核实该 URL
  **真的经 ExtLoader**——swf 素材走 LocalSwfLoader 本地化的不在本缓存
  受益面（见上「受益面的实证收窄」）。
- 版本换代：改 DEFAULT_VERSION_KEY 一处。
- 排障：DiagLog 会话日志里 CAT_NET 有取图行但 files/icon-cache/ 空 →
  存储写入失败（看目录是否可写）；CAT_ASSET 无 hit 行但盘上有件 →
  URL 形态漂了（锚定不命中——查登记前缀与到达形态同形性）。
