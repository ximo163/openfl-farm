// zip 腐蚀防护闸门（issue #263 机制本体；2026-12-24 #358 从 RenderGate.mjs
// 抽出共享 + 超时参数化，T3 TimelineGate 同源消费）。
//
// 为什么必须有（#263）：转换器 AnimateLibraryExporter（haxelib swf 3.4.0，
// 只读不可修——修复归上游/所有者）的出口序列化有**非确定性腐败**：#249 实证
// 166/4598（~3.6%）zip 容器结构完好（EOCD/namelist 粗检拦不住）但条目 CRC
// 错/data.json 内容畸形（空槽 JSON 等），同资产串行重转即好。构建侧
// （openfl build html5 内嵌的 swf process）同受感染（FD 泄漏族另有零字节/
// 截断 zip），所以**消费前必须验**。#358 补的另一半：T3 TimelineGate 消费
// 同一批 zip，而 CI 跑序 T3 在 T2 之前——只有 T2 会修的话，沾染同族腐蚀时
// T3 先全量红在**不可豁免**的错误行（judge 判式钉死错误行不可豁免），且
// T2 修复步跑序在后永远轮不到救。
//
// 三关校验 inspectZip（与 T2 的输入指纹同一趟解压，不重复 inflate）：
//   ① 容器结构与 CRC——EOCD/中心目录逐条目解压，解压内容实测 crc32 与
//      声明值核对、解压长度与声明的 uncompressed size 核对（EOCD/namelist
//      粗检验不出 CRC 层腐败，lessons 2026-12-17 明训）；
//   ② data.json 真实 JSON.parse 且解析结果是非空对象；
//   ③ library.json 同款。
// 返回 {valid, reason(判腐蚀的原因描述，响亮红要用它点名错误形态),
// contentHash}——不变式：valid=true ⟺ contentHash 非 null（同一趟解压走到
// 末尾才有哈希）。contentHash 是 uuid 归一化后的条目内容哈希链（T2 输入
// 指纹用它；T3 不用但不变式同守）。坏 zip 的 contentHash 恒 null ⇒ T2
// 指纹不匹配 ⇒ 不跳探（与 #249 旧义一致）。
//
// 重转换收敛 repairZip：判腐蚀 → 删产物重转（standalone：`neko <haxelib
// swf>/run.n process <swf> <zip> <dummy>`——haxelib 约定末参恒被 pop 成
// 工程目录故必须跟 dummy；产物先落 convtmp 临时目录、rename 内件才碰正式
// 路径，坏输出绝不在正式路径驻留；目录形态不带 .zip 后缀——#428 对齐
// #407 bin 面约定，细节在 convertZip 头注）→ 复检，至多
// ZIP_CONVERT_MAX_ROUNDS 轮；仍腐蚀
// **响亮红**：错误行点名资产、轮次、最后一轮腐败形态，绝不静默跳过
// （跳过＝报告缺行/基线缺行，比红更糟）。批量面走 validateRepairZips
// 并发修复池（standalone 重转是 CPU 重活，串行在批量腐蚀面——本容器
// 构建受 FD 泄漏族感染动辄成百上千件——会拖到天荒地老）。
//
// —— 行为参数（#358「一切行为参数用户可改」普适规）——两个常量 env 可覆写：
//   ZIP_CONVERT_TIMEOUT_MS   单资产转换超时毫秒，缺省 300_000（校准见下节）
//   ZIP_CONVERT_MAX_ROUNDS    腐蚀重转轮数上限，缺省 4
// env 值非正整数打 stderr 警告走缺省，不静默吞（行为参数被忽略必须看得见）。
//
// —— 超时校准（#358 余量修正：120s → 300s）——120s 是按重资产 7s×17 倍定
// 的，但转换耗时存在**与字节量无关的病态形状**：#304 实证 diy/1.swf
// （150KB 轻件，id `1`）无争用单转 73.4s、并行争 CPU 下 >120s——按资产
// 字节量缩放救不了它（病型恰是轻件），缺省直接抬到 300s：修复池宽度
// min(jobs*2,16) 在核少的 CI 盒上把单件墙钟吃 ~3.3 倍（#304 实证同 swf
// 空载 11s→4 并行 36s），73.4×3.3≈242s，300s 盖住且与 tools/microbuild.py
// 的 CONVERT_TIMEOUT_SEC=300 同值同源（同一 #304 实证校准出的仓内唯一
// 真值；240s 恰卡零余量不取）。假超时的「有进展即续等」判据弃做（#358
// 标可选）：转换进程的产物落盘是缓冲式的、自然退出才 flush（lessons
// 2026-12-19：kill 僵进程本身制造坏件），中途盯临时件大小不是可靠的
// 进展信号，续等只能靠猜；env 覆写 + 300s 余量已覆盖实证病型。
//
// 本模块另带自检注入件（rewriteZipEntry/corruptZipStreamByte，T2 --self-check
// 的 zip 腐蚀牙齿证明用）与两闸共用的进程原语（spawnCapture/runPool——
// 机制的重转换/修复池都建在它们上，两闸自己的探针批量也用，同源一份）。
// convtmp 临时件卫生（#428 对齐 #407：bin 面目录形态、不带 .zip 后缀）的
// 夹具自检：node tools/ZipGate.mjs --self-test（临时目录夹具 + 一次真
// neko 转换，不动 export 真树）。

import { execFileSync, spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import crypto from 'node:crypto';
import zlib from 'node:zlib';
import { fileURLToPath, pathToFileURL } from 'node:url';

const REPO = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

// —— 行为参数（文件头「行为参数」节）：env 可覆写，缺省见校准节 ——
function envPositiveInt(name, def) {
  const raw = process.env[name];
  if (raw == null || raw === '') return def;
  const v = parseInt(raw, 10);
  if (!Number.isFinite(v) || v <= 0) {
    console.error(`[zip 闸] 行为参数 ${name}="${raw}" 不是正整数，按缺省 ${def} 继续（env 覆写入口见 tools/ZipGate.mjs 文件头）`);
    return def;
  }
  return v;
}
const ZIP_CONVERT_TIMEOUT_DEFAULT_MS = 300_000;
export const ZIP_CONVERT_TIMEOUT_MS = envPositiveInt('ZIP_CONVERT_TIMEOUT_MS', ZIP_CONVERT_TIMEOUT_DEFAULT_MS);
export const ZIP_CONVERT_MAX_ROUNDS = envPositiveInt('ZIP_CONVERT_MAX_ROUNDS', 4);

// PKZIP crc32（多项式 0xEDB88320）：node 20 无 zlib.crc32（22.2+ 才有），
// CI 与本仓容器都是 node 20，纯 JS 表驱动实现（实测 ~128MB/s，0.5–1.5GB
// 全资产面全量校验 4–12s——校验三关的总成本仍由既有的 inflate 主导）。
const CRC32_TABLE = (() => {
  const table = new Int32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = (c & 1) ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1);
    table[n] = c;
  }
  return table;
})();
function crc32(buf) {
  let c = ~0;
  for (let i = 0; i < buf.length; i++) c = CRC32_TABLE[(c ^ buf[i]) & 0xFF] ^ (c >>> 8);
  return ~c >>> 0;
}

// 严格 zip 检查（issue #263 的三关 + 同一趟解压产出的内容指纹）：
//   ① 容器结构与 CRC——EOCD/中心目录逐条目解压，解压内容的实测 crc32 与
//      声明值核对、解压长度与声明的 uncompressed size 核对（EOCD/namelist
//      粗检验不出 CRC 层腐败，lessons 2026-12-17 明训）；
//   ② data.json 真实 JSON.parse 通过且解析结果是非空对象；
//   ③ library.json 同款。
// 返回 {valid, reason(判腐蚀的原因描述，响亮红要用它点名错误形态), contentHash}
// ——不变式：valid=true ⟺ contentHash 非 null（同一趟解压走到末尾才有哈希，
// 中途任何一关不过都两个一起否）。坏 zip 的 contentHash 恒 null ⇒ 指纹
// 不匹配 ⇒ 不跳探——与 #249 旧义一致（旧 zipContentHash 解析失败返 null）。
export function inspectZip(zipPath) {
  const fail = (reason) => ({ valid: false, reason, contentHash: null });
  let buf;
  try { buf = fs.readFileSync(zipPath); } catch (e) { return fail(`zip 读不出（${e.code || e.message}）`); }
  // 解析护界：zip 文件是不可信输入（腐蚀面），越界读一律归容器结构坏
  try {
    // EOCD：尾部 22 字节起找 PK\x05\x06（swf 库写出的 zip 无 comment，但
    // 按规范从尾扫描兼容任意 comment 长度）
    let eocd = -1;
    for (let i = buf.length - 22; i >= Math.max(0, buf.length - 22 - 65536); i--) {
      if (buf.readUInt32LE(i) === 0x06054b50) { eocd = i; break; }
    }
    if (eocd < 0) return fail('容器结构坏：找不到 EOCD（截断/零字节/非 zip）');
    const count = buf.readUInt16LE(eocd + 10);
    let off = buf.readUInt32LE(eocd + 16);
    const entries = [];
    let uuid = null;
    let sawData = false;
    let sawLibrary = false;
    for (let e = 0; e < count; e++) {
      if (buf.readUInt32LE(off) !== 0x02014b50) {
        return fail(`容器结构坏：中心目录第 ${e} 条签名不对（interleave/截断嫌疑）`);
      }
      const method = buf.readUInt16LE(off + 10);
      const declaredCrc = buf.readUInt32LE(off + 16);
      const compSize = buf.readUInt32LE(off + 20);
      const uncompSize = buf.readUInt32LE(off + 24);
      const nameLen = buf.readUInt16LE(off + 28);
      const extraLen = buf.readUInt16LE(off + 30);
      const commentLen = buf.readUInt16LE(off + 32);
      const localOff = buf.readUInt32LE(off + 42);
      const name = buf.toString('utf8', off + 46, off + 46 + nameLen);
      // local header 的可变长字段与中心目录不一定一致，按 local 自重定界
      const lNameLen = buf.readUInt16LE(localOff + 26);
      const lExtraLen = buf.readUInt16LE(localOff + 28);
      const dataOff = localOff + 30 + lNameLen + lExtraLen;
      const comp = buf.subarray(dataOff, dataOff + compSize);
      let content;
      try {
        if (method === 0) content = Buffer.from(comp);
        else if (method === 8) content = zlib.inflateRawSync(comp);
        else return fail(`容器结构坏：${name} 用未知压缩方法 ${method}（内容语义取不出）`);
      } catch (inflErr) {
        return fail(`容器结构坏：${name} 解压失败（${String(inflErr.message).split('\n')[0]}）`);
      }
      // 三关之一：CRC + 长度核对（PKZIP 语义：两者都是解压后内容的指纹，
      // 腐蚀面实测命中在 data.json——CRC 合法但内容串味的形态靠 JSON 关抓）
      if (content.length !== uncompSize) {
        return fail(`CRC 校验失败：${name} 解压长度 ${content.length} ≠ 声明 ${uncompSize}`);
      }
      const actualCrc = crc32(content);
      if (actualCrc !== declaredCrc) {
        return fail(`CRC 校验失败：${name} 实测 ${actualCrc.toString(16)} ≠ 声明 ${declaredCrc.toString(16)}`);
      }
      if (name === 'data.json' || name === 'library.json') {
        if (name === 'data.json') sawData = true; else sawLibrary = true;
        let text = content.toString('utf8');
        // 三关之二/三：真实 JSON.parse + 非空对象（腐蚀实证形态：空槽 JSON
        // 能 parse 出怪异结构但语义残缺——parse 过只是第一半，结构非空是
        // 第二半；真 JSON.parse 指不是「长度非零/首字符是 { 」这类粗检）
        try {
          const parsed = JSON.parse(text);
          if (parsed == null || typeof parsed !== 'object' || Array.isArray(parsed) || Object.keys(parsed).length === 0) {
            return fail(`${name} JSON.parse 结果不是非空对象（腐蚀实证：空槽 JSON——内容串味但 CRC 层合法）`);
          }
        } catch (jsonErr) {
          return fail(`${name} JSON.parse 失败（${String(jsonErr.message).split('\n')[0]}）`);
        }
        if (name === 'data.json') {
          const m = text.match(/"uuid":"([^"]+)"/);
          if (m) uuid = uuid || m[1];
        }
        if (uuid != null) {
          // 定值替换：uuid 本体（data.json）与 libraryArgs 回声（library.json）
          // 同 token——带引号整体替换，20 字符随机串误撞语义内容的概率可忽略
          text = text.split(`"${uuid}"`).join('"NORMALIZEDUUID0000000"');
        }
        // data.json 先于 library.json 处理（zip 写出顺序如此），但顺序不作
        // 契约假设：library.json 若先遇、uuid 还没挖到，第二遍补归一化
        entries.push({ name, text, content });
      } else {
        entries.push({ name, content });
      }
      off += 46 + nameLen + extraLen + commentLen;
    }
    if (!sawData) return fail('zip 里没有 data.json 条目（不是合法转换产物）');
    if (!sawLibrary) return fail('zip 里没有 library.json 条目（不是合法转换产物）');
    // 第二遍：library.json 先于 data.json 出现时补归一化（正常转换顺序下无操作）
    if (uuid != null) {
      for (const en of entries) {
        if (en.text != null && en.text.includes(`"${uuid}"`)) {
          en.text = en.text.split(`"${uuid}"`).join('"NORMALIZEDUUID0000000"');
        }
      }
    }
    const hash = crypto.createHash('sha1');
    entries.sort((x, y) => (x.name < y.name ? -1 : x.name > y.name ? 1 : 0));
    for (const en of entries) {
      const bytes = en.text != null ? Buffer.from(en.text, 'utf8') : en.content;
      hash.update(en.name, 'utf8');
      hash.update(crypto.createHash('sha1').update(bytes).digest());
    }
    return { valid: true, reason: null, contentHash: hash.digest('hex') };
  } catch (e) {
    // 越界读/截断一类（readUInt 抛 RangeError）——统一归容器结构坏
    return fail(`容器结构坏：解析中断（${String(e.message).split('\n')[0]}）`);
  }
}

// spawnSync → 异步 spawn 的等价物（两闸并发池的共用底座，2026-12-17 #249）：
// 返回 spawnSync 同款形状 {status, stdout, stderr, error}，下游解析逻辑逐字
// 不变。timeout/maxBuffer 手实现：node 20 的 spawn 超时只杀进程不发 error
// 事件（实验实测 close(null, SIGTERM)），不额外标记的话超时会被误读成
// 「探针正常退出但 stdout 不是 JSON」；maxBuffer 同理（spawnSync 会 ENOBUFS）。
export function spawnCapture(cmd, args, opts) {
  return new Promise((resolve) => {
    const child = spawn(cmd, args, { cwd: opts.cwd });
    let stdout = '';
    let stderr = '';
    let error = null;
    let settled = false;
    let killTimer = null;
    const finish = (status) => {
      if (settled) return;
      settled = true;
      if (killTimer) clearTimeout(killTimer);
      resolve({ status, stdout, stderr, error });
    };
    const timeoutTimer = setTimeout(() => {
      error = new Error('spawnSync node ETIMEDOUT');
      error.code = 'ETIMEDOUT';
      try { child.kill('SIGTERM'); } catch { /* 进程可能已退 */ }
      // SIGTERM 杀不动的（死循环不响应）兜底 SIGKILL
      killTimer = setTimeout(() => {
        try { child.kill('SIGKILL'); } catch { /* 进程可能已退 */ }
      }, 5000);
    }, opts.timeout);
    child.stdout.on('data', (buf) => {
      stdout += buf.toString('utf8');
      if (stdout.length > opts.maxBuffer && !error) {
        error = new Error('spawnSync node ENOBUFS');
        error.code = 'ENOBUFS';
        try { child.kill('SIGTERM'); } catch { /* 进程可能已退 */ }
      }
    });
    child.stderr.on('data', (buf) => { stderr += buf.toString('utf8'); });
    child.on('error', (e) => {
      error = error || e;
      clearTimeout(timeoutTimer);
      finish(null);
    });
    child.on('close', (code) => {
      clearTimeout(timeoutTimer);
      finish(code);
    });
  });
}

// 限宽并发池（#249，2026-12-17）：items 序发车、最多 width 个在飞，结果数组
// 与 items 同序（聚合按原始下标回填——并发只改墙钟不改报告内容，报告逐字节
// 与串行同构）。fn 抛错也回填为 rejected 形态由调用点兜（两闸内 fn 自己
// 全兜成 kind:'error'，不向上抛）。
export async function runPool(items, width, fn) {
  const results = new Array(items.length);
  let next = 0;
  async function worker() {
    while (next < items.length) {
      const i = next++;
      results[i] = await fn(items[i], i);
    }
  }
  const workers = [];
  for (let w = 0; w < Math.min(width, items.length); w++) workers.push(worker());
  await Promise.all(workers);
  return results;
}

// standalone 转换一资产（issue #263 重转换通道，与 #249 实证的 /tmp 收敛
// 脚本同一路）：`neko <haxelib swf>/run.n process <swf> <zip> <dummy>`。
// haxelib 约定末参恒被 pop 成「工程目录」，尾部必须跟 dummy 目录参数，
// 否则输出路径被吃掉、zip 落在输入 swf 旁边（污染 assets/legacy——
// lessons 2026-12-17 明训）。产物先落 convtmp 临时目录、rename 内件才碰
// 正式路径，坏输出绝不在正式路径驻留。convtmp 是**目录**形态且不带
// .zip 后缀（#428 对齐 #407 bin 面临时件约定——本函数写的是 bin/lib，
// `*.zip` glob（如 ci-gates.sh 的 ls bin/lib/*.zip）永远取不到残骸）：
// swf 工具对非 .zip 结尾的输出路径按**目录**处理（Tools.hx:658，zip 落
// <dir>/<swfStem>.zip）——这里不是绕开该硬约束而是借它当机制：转换器
// 自己建临时目录、把 zip 写进里面；成功后 rename **内件**到正式路径
// （同目录保证同文件系统、rename 原子——rename 的源必须是内件不能是
// 目录本身，2026-12-19 实跑亲踩过 rename(dir→file) 撞 ENOTEMPTY），再
// 删空临时目录。写中途被杀的残骸 = 不带 .zip 名的目录（半成品 zip 藏在
// 其内、bin 面扁平 glob 取不到），sweepConvTmpResidue 目录/旧文件通吃。
async function convertZip(asset, zipPath) {
  const runN = resolveSwfRunN();
  if (runN == null) {
    return { ok: false, detail: '转换基建坏：haxelib path swf 找不到 run.n（haxelib 库 swf 没装？）' };
  }
  const swf = path.join(REPO, 'assets/legacy', asset);
  if (!fs.existsSync(swf)) {
    return { ok: false, detail: `转换基建坏：${swf} 不存在（assets/legacy 未同步？先 bash scripts/sync-legacy-assets.sh）` };
  }
  // 临时件是目录形态（#428，机制与硬约束见函数头注）：转换器在 tmpDir
  // 里落 <swfStem>.zip；随机段防 pid 复用撞名，同目录保证 rename 原子
  const tmpDir = convTmpDir(zipPath);
  const innerZip = path.join(tmpDir, path.basename(asset, path.extname(asset)) + '.zip');
  try { fs.rmSync(tmpDir, { recursive: true, force: true }); } catch { /* 残留清理无碍 */ }
  const r = await spawnCapture('neko', [runN, 'process', swf, tmpDir, '/tmp'], {
    cwd: REPO, timeout: ZIP_CONVERT_TIMEOUT_MS, maxBuffer: 4 * 1024 * 1024,
  });
  if (r.error) {
    try { fs.rmSync(tmpDir, { recursive: true, force: true }); } catch { /* 半成品清理无碍 */ }
    return { ok: false, detail: `转换进程失败（${r.error.code || r.error.message}）` };
  }
  if (r.status !== 0) {
    try { fs.rmSync(tmpDir, { recursive: true, force: true }); } catch { /* 半成品清理无碍 */ }
    const errTail = (r.stderr || '').trim().split('\n').slice(-2).join(' | ');
    return { ok: false, detail: `转换进程 exit=${r.status}（${errTail || '无 stderr'}）` };
  }
  if (!fs.existsSync(innerZip)) {
    return { ok: false, detail: '转换进程 exit=0 但没产出 zip（导出器静默失败——FD 泄漏族同族形态）' };
  }
  try {
    fs.renameSync(innerZip, zipPath);
  } catch (renErr) {
    try { fs.rmSync(tmpDir, { recursive: true, force: true }); } catch { /* 半成品清理无碍 */ }
    return { ok: false, detail: `产物落位失败（rename：${renErr.code || renErr.message}——正式路径若是目录属历史残渣，清掉再跑）` };
  }
  // 落位后删掉空的临时目录；残骸只在杀/崩进程时出现（目录形态不带
  // .zip 名，bin 面 glob 取不到；响亮失败路径 sweepConvTmpResidue 兜底清）
  try { fs.rmSync(tmpDir, { recursive: true, force: true }); } catch { /* 清理失败无碍 */ }
  return { ok: true };
}

function resolveSwfRunN() {
  // 模块级缓存：批量腐蚀面下重转换以百千计，每次重转都 spawn haxelib path
  // 解析是纯浪费（结果进程内不变）
  if (resolveSwfRunN._cached !== undefined) return resolveSwfRunN._cached;
  let found = null;
  try {
    const out = execFileSync('haxelib', ['path', 'swf'], { encoding: 'utf8' });
    for (const line of out.split('\n')) {
      const t = line.trim();
      if (t.startsWith('-')) continue; // -D swf=… 一行不是路径
      // haxelib path 输出库根或 src 子目录（版式相关），run.n 在库根
      const root = t.endsWith('/src/') || t.endsWith('/src') ? path.dirname(t.replace(/\/$/, '')) : t;
      const candidate = path.join(root, 'run.n');
      if (fs.existsSync(candidate)) { found = candidate; break; }
    }
  } catch { /* fallthrough */ }
  resolveSwfRunN._cached = found;
  return found;
}

// convtmp 临时目录名（#428 对齐 #407 bin 面临时件约定——convertZip 写的是
// bin/lib）：目录形态、不带 .zip 后缀，`bin/lib/*.zip` 扁平 glob（如
// ci-gates.sh 的 ls）永远取不到残骸；pid+随机段防 pid 复用撞名（#407
// 同款约定）。与 zipPath 同目录 → rename(2) 同文件系统、原子。
export function convTmpDir(zipPath) {
  return zipPath.replace(/\.zip$/, '') + `.convtmp-${process.pid}-${Math.floor(Math.random() * 1e9)}`;
}

// convtmp 残骸清场（响亮失败路径顺带清）：按本资产 stem 前缀扫，**目录/文件
// 通吃**——rmSync recursive 对两者都成立。#428 前的老残骸是
// `<id>.convtmp-<pid>-<rand>.zip` 文件（同 stem 前缀，兼容照扫——「旧残骸
// 清理路径兼容」）；新形态是被杀/超时转换留下的同名目录（内含半成品 zip，
// zip 本身藏在目录里、不在 bin 扁平面上）。别的资产的残骸不碰（各自的
// 修复通道/sweep 按各自 stem 清）。返回清扫数。
export function sweepConvTmpResidue(zipPath) {
  let swept = 0;
  try {
    const dir = path.dirname(zipPath);
    const stem = path.basename(zipPath, '.zip') + '.convtmp-';
    for (const f of fs.readdirSync(dir)) {
      if (!f.startsWith(stem)) continue;
      try {
        fs.rmSync(path.join(dir, f), { recursive: true, force: true });
        swept++;
      } catch { /* 清理失败无碍 */ }
    }
  } catch { /* 清理失败无碍 */ }
  return swept;
}

// 判腐蚀 → 删产物重转换，至多 ZIP_CONVERT_MAX_ROUNDS 轮；仍腐蚀响亮失败
// （绝不静默跳过——跳过＝基线缺行/指纹缺记，比红更糟，issue #263 明训）。
// afterConvert 是注入自检的试验缝（生产调用恒不传）：非 null 时在每次
// 转换成功后、校验前回调——自检用它持续制造腐败来走完轮数上限的响亮红
// 路径（转换失败的轮次不回调：没有新产物可腐蚀）。
export async function repairZip(asset, zipPath, afterConvert = null) {
  const rounds = [];
  for (let round = 1; round <= ZIP_CONVERT_MAX_ROUNDS; round++) {
    try {
      // 正式路径若是**目录**（非 .zip 输出名被 swf 工具当目录处理的历史
      // 残渣——2026-12-19 本任务实跑亲踩）：unlink 删不动、rename 撞
      // ENOTEMPTY 空转 4 轮。zip 路径上出现目录定义性就是残渣，直接清
      if (fs.existsSync(zipPath) && fs.statSync(zipPath).isDirectory()) {
        fs.rmSync(zipPath, { recursive: true });
      }
      // 普通文件**故意不 unlink**（#407 写面原子化）：旧件再腐蚀也是完整
      // 件，rename(2) 对已存在目标是原子覆写——预先 unlink 只会把「旧件
      // →新件」的原子换面拉长成「删件→缺件窗口→新件」，被杀时最终面留
      // 缺件而非旧腐蚀件（两者都过得了下轮闸门，但缺件窗口本可不产生）。
      // 最终面从此只被 rename 触碰。
    } catch { /* 文件缺失同走转换，无碍 */ }
    const conv = await convertZip(asset, zipPath);
    if (!conv.ok) {
      rounds.push(`第 ${round} 轮：${conv.detail}`);
      continue;
    }
    if (afterConvert != null) afterConvert(round);
    const insp = inspectZip(zipPath);
    if (insp.valid) {
      return { ok: true, rounds: round, inspect: insp };
    }
    rounds.push(`第 ${round} 轮：转换成功但产物仍腐蚀（${insp.reason}）`);
  }
  // 响亮红的三要素（issue #263 点名要求）：资产名、轮次、最后一轮的错误形态。
  // 顺带清掉超时/失败轮次留下的 convtmp 残骸（正式路径上不留半成品是原则，
  // 残骸虽不进校验视野但占盘混淆排查）——新目录形态/旧 .zip 文件形态通吃
  //（sweepConvTmpResidue，#428 起目录形态）
  sweepConvTmpResidue(zipPath);
  const detail = `zip 腐蚀修复 ${ZIP_CONVERT_MAX_ROUNDS} 轮不收敛——${rounds[rounds.length - 1]}` +
    `（逐轮：${rounds.join('；')}）`;
  return { ok: false, detail, rounds: ZIP_CONVERT_MAX_ROUNDS };
}

// 消费前统一闸门（T2 三模式/T3 全量自 #358 起共用）：对选中资产逐只验三关，
// 腐蚀的进并发修复池（standalone 重转是 CPU 重活，串行在批量腐蚀面——
// 本容器构建受 FD 泄漏族感染动辄成百上千件——会拖到天荒地老）。返回
// Map<asset, {zip, inspect|null, error|null}>：error 非 null 的资产走
// 错误行通道（响亮红/基建坏），inspect 供 T2 指纹复用（一趟解压不重复
// inflate）。zipOf/zipError 由调用闸注入（各闸自己的清单→库 id→zip 反查，
// 报告错误行走各闸既有行形）。
export async function validateRepairZips(assets, jobs, label, zipOf, zipError) {
  const out = new Map();
  const corrupt = [];
  let healthy = 0;
  for (const asset of assets) {
    const zip = zipOf(asset);
    if (zip == null) {
      // 基建缺位（libraries.xml 无行/文件不存在）不属腐蚀面——沿用旧错误语义
      out.set(asset, { zip: null, inspect: null, error: zipError(asset) });
      continue;
    }
    const insp = inspectZip(zip);
    if (insp.valid) {
      healthy++;
      out.set(asset, { zip, inspect: insp, error: null });
    } else {
      corrupt.push({ asset, zip, firstReason: insp.reason });
    }
  }
  if (corrupt.length > 0) {
    // 超时值照进步日志：行为参数的生效值每次跑可见（env 覆写是否被读到
    // 不用翻文档对），#358 参数化的可观测面
    const timeoutNote = `单转超时 ${Math.round(ZIP_CONVERT_TIMEOUT_MS / 1000)}s`
      + (ZIP_CONVERT_TIMEOUT_MS !== ZIP_CONVERT_TIMEOUT_DEFAULT_MS ? '（env 覆写）' : '');
    console.error(`[zip 校验] ${label}：${corrupt.length}/${assets.length} 只 zip 判腐蚀，进重转换修复（并发 ${Math.min(jobs * 2, 16)}，上限 ${ZIP_CONVERT_MAX_ROUNDS} 轮/只，${timeoutNote}）`);
    await runPool(corrupt, Math.min(jobs * 2, 16), async (c) => {
      const rep = await repairZip(c.asset, c.zip);
      if (rep.ok) {
        out.set(c.asset, { zip: c.zip, inspect: rep.inspect, error: null, healed: rep.rounds, firstReason: c.firstReason });
      } else {
        out.set(c.asset, {
          zip: c.zip, inspect: null,
          error: { asset: c.asset, kind: 'error', detail: `zip 腐蚀不收敛：${rep.detail}` },
        });
      }
    });
    const healed = corrupt.filter(c => out.get(c.asset).error == null);
    const failed = corrupt.filter(c => out.get(c.asset).error != null);
    if (healed.length > 0) {
      console.error(`[zip 校验] 修复收敛 ${healed.length}/${corrupt.length}（${healed.slice(0, 5).map(c => `${path.basename(c.asset)} ${out.get(c.asset).healed} 轮`).join('、')}${healed.length > 5 ? '…' : ''}）`);
    }
    if (failed.length > 0) {
      for (const c of failed) {
        console.error(`[zip 校验] 响亮红：${c.asset} —— ${out.get(c.asset).error.detail}`);
      }
    }
  } else if (assets.length > 0) {
    console.error(`[zip 校验] ${label}：${healthy} 只 zip 三关全过（CRC+双 JSON 真 parse），无腐蚀`);
  }
  return out;
}

// ---- 注入自检件（T2 --self-check 的 zip 腐蚀牙齿证明用，issue #263 完成标准 3）----
// 与 scale 注入同族：自检件，生产路径不走。两件腐败制造机对应校验三关的
// 两个独立检出层——CRC 层（deflate 流内翻字节，inflate 失败或 CRC 失配，
// 都是①容器/CRC 关的实证命中形态）与 JSON 层（重写 zip 把 data.json 内容
// 换成 CRC 合法的垃圾——CRC 关过了才轮到②JSON 关，证明②不是摆设）。

// 重写 zip：把 name 条目的内容换成 newContent（重新 deflate+算 CRC，其余
// 条目压缩数据原样拷贝）。自检件——产物只须规格正确到 inspectZip 能解析
// （它就是我们自己的校验器），crc/尺寸/签名按 spec 写全。
export function rewriteZipEntry(zipPath, name, newContent) {
  const buf = fs.readFileSync(zipPath);
  let eocd = -1;
  for (let i = buf.length - 22; i >= Math.max(0, buf.length - 22 - 65536); i--) {
    if (buf.readUInt32LE(i) === 0x06054b50) { eocd = i; break; }
  }
  if (eocd < 0) throw new Error('rewriteZipEntry: 源 zip 无 EOCD');
  const count = buf.readUInt16LE(eocd + 10);
  let off = buf.readUInt32LE(eocd + 16);
  const src = [];
  for (let e = 0; e < count; e++) {
    const method = buf.readUInt16LE(off + 10);
    const compSize = buf.readUInt32LE(off + 20);
    const nameLen = buf.readUInt16LE(off + 28);
    const extraLen = buf.readUInt16LE(off + 30);
    const commentLen = buf.readUInt16LE(off + 32);
    const localOff = buf.readUInt32LE(off + 42);
    const ename = buf.toString('utf8', off + 46, off + 46 + nameLen);
    const lNameLen = buf.readUInt16LE(localOff + 26);
    const lExtraLen = buf.readUInt16LE(localOff + 28);
    const dataOff = localOff + 30 + lNameLen + lExtraLen;
    src.push({
      name: ename, method,
      comp: Buffer.from(buf.subarray(dataOff, dataOff + compSize)),
    });
    off += 46 + nameLen + extraLen + commentLen;
  }
  const parts = [];
  const central = [];
  let offset = 0;
  for (const en of src) {
    let method = en.method;
    let comp = en.comp;
    let uncompLen;
    let crc;
    if (en.name === name) {
      method = 8;
      uncompLen = newContent.length;
      crc = crc32(newContent);
      comp = zlib.deflateRawSync(newContent);
    } else {
      crc = null; // 沿用源内容重算（源可信任——它是健康 zip 的拷贝注入对象）
      const plain = en.method === 0 ? en.comp : zlib.inflateRawSync(en.comp);
      uncompLen = plain.length;
      crc = crc32(plain);
    }
    const nameBuf = Buffer.from(en.name, 'utf8');
    const lh = Buffer.alloc(30);
    lh.writeUInt32LE(0x04034b50, 0);
    lh.writeUInt16LE(20, 4);       // version needed
    lh.writeUInt16LE(0, 6);        // flags
    lh.writeUInt16LE(method, 8);
    lh.writeUInt16LE(0, 10);      // time
    lh.writeUInt16LE(0, 12);      // date
    lh.writeUInt32LE(crc, 14);
    lh.writeUInt32LE(comp.length, 18);
    lh.writeUInt32LE(uncompLen, 22);
    lh.writeUInt16LE(nameBuf.length, 26);
    lh.writeUInt16LE(0, 28);       // extra len
    parts.push(lh, nameBuf, comp);
    const cd = Buffer.alloc(46);
    cd.writeUInt32LE(0x02014b50, 0);
    cd.writeUInt16LE(20, 4);       // version made by
    cd.writeUInt16LE(20, 6);       // version needed
    cd.writeUInt16LE(0, 8);        // flags
    cd.writeUInt16LE(method, 10);
    cd.writeUInt16LE(0, 12);       // time
    cd.writeUInt16LE(0, 14);       // date
    cd.writeUInt32LE(crc, 16);
    cd.writeUInt32LE(comp.length, 20);
    cd.writeUInt32LE(uncompLen, 24);
    cd.writeUInt16LE(nameBuf.length, 28);
    cd.writeUInt16LE(0, 30);       // extra len
    cd.writeUInt16LE(0, 32);       // comment len
    cd.writeUInt16LE(0, 34);       // disk
    cd.writeUInt16LE(0, 36);       // internal attrs
    cd.writeUInt32LE(0, 38);       // external attrs
    cd.writeUInt32LE(offset, 42);
    central.push(Buffer.concat([cd, nameBuf]));
    offset += 30 + nameBuf.length + comp.length;
  }
  const cdBuf = Buffer.concat(central);
  const eocdBuf = Buffer.alloc(22);
  eocdBuf.writeUInt32LE(0x06054b50, 0);
  eocdBuf.writeUInt16LE(0, 4);
  eocdBuf.writeUInt16LE(0, 6);
  eocdBuf.writeUInt16LE(src.length, 8);
  eocdBuf.writeUInt16LE(src.length, 10);
  eocdBuf.writeUInt32LE(cdBuf.length, 12);
  eocdBuf.writeUInt32LE(offset, 16);
  eocdBuf.writeUInt16LE(0, 20);
  fs.writeFileSync(zipPath, Buffer.concat([...parts, cdBuf, eocdBuf]));
}

// 在 zip 字节流里翻 name 条目压缩数据的第一个字节（CRC 层腐蚀：inflate
// 要么失败要么产出 CRC 不符的内容——①容器/CRC 关的实证命中形态）。
export function corruptZipStreamByte(zipPath, name) {
  const buf = fs.readFileSync(zipPath);
  let eocd = -1;
  for (let i = buf.length - 22; i >= Math.max(0, buf.length - 22 - 65536); i--) {
    if (buf.readUInt32LE(i) === 0x06054b50) { eocd = i; break; }
  }
  const count = buf.readUInt16LE(eocd + 10);
  let off = buf.readUInt32LE(eocd + 16);
  for (let e = 0; e < count; e++) {
    const compSize = buf.readUInt32LE(off + 20);
    const nameLen = buf.readUInt16LE(off + 28);
    const extraLen = buf.readUInt16LE(off + 30);
    const commentLen = buf.readUInt16LE(off + 32);
    const localOff = buf.readUInt32LE(off + 42);
    const ename = buf.toString('utf8', off + 46, off + 46 + nameLen);
    if (ename === name) {
      const lNameLen = buf.readUInt16LE(localOff + 26);
      const lExtraLen = buf.readUInt16LE(localOff + 28);
      const dataOff = localOff + 30 + lNameLen + lExtraLen;
      if (compSize < 4) throw new Error('corruptZipStreamByte: 条目太小');
      buf[dataOff + 2] ^= 0xFF; // 避开 deflate 头两字节，命中块体
      fs.writeFileSync(zipPath, buf);
      return;
    }
    off += 46 + nameLen + extraLen + commentLen;
  }
  throw new Error(`corruptZipStreamByte: zip 里没有 ${name}`);
}

// ---- #428 自检夹具：convtmp 临时件卫生（命名/清残两形态/真转换机制）----
// 全在 os.tmpdir 临时目录里跑，不动 export 真树；真转换一节依赖 neko +
// assets/legacy（本仓容器与 CI 同款环境都有；缺则响亮红，不静默跳）。
async function zipGateSelfTest() {
  const fails = [];
  const fail = (msg) => fails.push(msg);

  // —— 1. convTmpDir 命名约定：目录形态、不带 .zip、pid+随机段、同目录 ——
  const formal = path.join('/repo/export/html5/bin/lib', 'main3_v_221.zip');
  const t1 = convTmpDir(formal);
  const t2 = convTmpDir(formal);
  if (t1.endsWith('.zip')) fail(`convtmp 名不得以 .zip 结尾（bin 面扁平 glob 取得到）：${t1}`);
  if (!t1.includes('.convtmp-')) fail(`convtmp 名应含 .convtmp- 段：${t1}`);
  if (!t1.includes(`-${process.pid}-`)) fail(`convtmp 名应含本进程 pid 段：${t1}`);
  if (t1 === t2) fail('两次调用应得不同名（随机段防 pid 复用撞名）');
  if (path.dirname(t1) !== path.dirname(formal)) fail('convtmp 应与正式件同目录（rename 同文件系统才原子）');
  if (!path.basename(t1).startsWith(path.basename(formal, '.zip') + '.convtmp-')) {
    fail(`convtmp 名应从正式件 stem 派生（清残按 stem 前缀扫得到）：${t1}`);
  }

  // —— 2. 清残两形态通吃：新目录形态 + #428 前老 .zip 文件形态兼容 ——
  const sweepDir = fs.mkdtempSync(path.join(os.tmpdir(), 'zipgate-selftest.'));
  const stem = 'probeid';
  const formalZip = path.join(sweepDir, `${stem}.zip`);
  fs.writeFileSync(formalZip, 'formal');
  // 新形态：被杀/超时转换留下的目录（内含半成品 zip——zip 藏在目录里）
  const resDir = path.join(sweepDir, `${stem}.convtmp-111-aaaa1111`);
  fs.mkdirSync(resDir);
  fs.writeFileSync(path.join(resDir, 'inner.zip'), 'half-product');
  // #428 前老形态：`.zip` 结尾的文件残骸（兼容照扫——升级当天磁盘上可能就有）
  const oldResFile = path.join(sweepDir, `${stem}.convtmp-222-bbbb2222.zip`);
  fs.writeFileSync(oldResFile, 'old-residue');
  // 别的资产的残骸与正式件：不属本次清残范围，必须原样存活
  const otherRes = path.join(sweepDir, `otherid.convtmp-333-cccc3333`);
  fs.mkdirSync(otherRes);
  const otherZip = path.join(sweepDir, 'otherid.zip');
  fs.writeFileSync(otherZip, 'formal-other');
  const swept = sweepConvTmpResidue(formalZip);
  if (swept !== 2) fail(`清残应恰好扫掉本 stem 的 2 个残骸（新目录+老文件），实得 ${swept}`);
  if (!fs.existsSync(formalZip)) fail('清残误删本资产正式件');
  if (fs.existsSync(resDir)) fail('新形态（目录）残骸没扫掉');
  if (fs.existsSync(oldResFile)) fail('老形态（.zip 文件）残骸没扫掉——升级兼容面破了');
  if (!fs.existsSync(otherZip) || !fs.existsSync(otherRes)) fail('清残越界：动了别的资产的件');
  // 扁平 glob 视角复验：新形态（目录）残骸对 bin 面 `*.zip` glob 不可见——
  // 老形态（.zip 结尾的文件）正是漏进 glob 视野的形状，#428 消灭的就是它
  const resDir2 = path.join(sweepDir, `${stem}.convtmp-444-dddd4444`);
  fs.mkdirSync(resDir2);
  fs.writeFileSync(path.join(resDir2, 'inner.zip'), 'half-product');
  const globVisible = fs.readdirSync(sweepDir).filter((n) => n.endsWith('.zip'));
  if (globVisible.includes(path.basename(resDir2))) fail('新形态（目录）残骸对 bin 面 *.zip glob 可见——形状错了');
  if (!globVisible.includes(`${stem}.zip`) || !globVisible.includes('otherid.zip')) fail('glob 可见性检查把正式件弄丢了');
  if (sweepConvTmpResidue(formalZip) !== 1) fail('复验残骸应被清残再扫掉');
  fs.rmSync(sweepDir, { recursive: true, force: true });

  // —— 3. 真转换机制（neko + 真资产，最小 swf）：临时目录内件 rename 落位，
  //    成功路径零残骸、产物过三关 ——
  const asset = 'source/core/module/ui/allcrops/Crop_350_1.swf';
  const swf = path.join(REPO, 'assets/legacy', asset);
  if (!fs.existsSync(swf)) {
    fail(`真转换前置缺 ${swf}（先 bash scripts/sync-legacy-assets.sh）`);
  } else {
    const binFixture = fs.mkdtempSync(path.join(os.tmpdir(), 'zipgate-selftest-bin.'));
    const target = path.join(binFixture, 'Crop_350_1.zip');
    const conv = await convertZip(asset, target);
    if (!conv.ok) {
      fail(`真转换应成功却失败：${conv.detail}`);
    } else {
      const insp = inspectZip(target);
      if (!insp.valid) fail(`真转换产物应过三关：${insp.reason}`);
    }
    const left = fs.readdirSync(binFixture);
    if (!left.includes('Crop_350_1.zip')) fail('真转换后正式件应落位');
    const residue = left.filter((n) => n.includes('.convtmp-'));
    if (residue.length > 0) fail(`成功路径不应留 convtmp 残骸：${residue.join('、')}`);
    const visible = left.filter((n) => n.endsWith('.zip'));
    if (visible.length !== 1 || visible[0] !== 'Crop_350_1.zip') {
      fail(`bin 面扁平 glob 应只见正式件：${visible.join('、')}`);
    }
    fs.rmSync(binFixture, { recursive: true, force: true });
  }

  if (fails.length > 0) {
    console.error('zip 闸 self-test 失败：');
    for (const f of fails) console.error(`  ✗ ${f}`);
    process.exit(1);
  }
  console.log('zip 闸 self-test 全绿（#428：convtmp 目录形态无 .zip 名/清残两形态'
    + '兼容/真转换机制内件 rename/成功零残骸）');
}

if (process.argv[1] != null && import.meta.url === pathToFileURL(process.argv[1]).href) {
  if (process.argv.includes('--self-test')) {
    await zipGateSelfTest();
  } else {
    console.error('ZipGate.mjs 是共享模块（RenderGate/TimelineGate import 消费）；'
      + 'convtmp 卫生自检跑：node tools/ZipGate.mjs --self-test');
    process.exit(2);
  }
}
