#!/usr/bin/env node
// T2 资产渲染对拍门禁（issue #57）——自跑编排 CLI（CI 接线是人管的，本工具
// 只负责「一条命令跑出报告」）。T3 TimelineGate.mjs 同款骨架：每资产一个
// 独立 node 进程、export/ 下落报告（gitignored）。
//
//   node tools/RenderGate.mjs                      # 比对模式：全量 69 资产对基线
//   node tools/RenderGate.mjs --only fish_01       # 只跑清单路径含子串的资产
//   node tools/RenderGate.mjs --update-baseline    # 重建基线（全量或 --only 子集
//                                                  # 替换该资产条目）
//   node tools/RenderGate.mjs --update-baseline --source references
//                                                  # 换源口：legacy/references 真
//                                                  # Flash 采集就位后同管道换源重建
//                                                  # （现在还没采集，人 TODO）
//   node tools/RenderGate.mjs --self-check         # 注入式自检（完成标准 2）：
//                                                  # 正常跑绿 + 注入 scale 后红在
//                                                  # 注入目标的拍点键上
//   node tools/RenderGate.mjs --probe-all          # 比对模式强制全量重探
//                                                  #（跳过指纹分流，确定性审计用）
//   node tools/RenderGate.mjs --update-inputs      # 只重建指纹账本不重探
//                                                  #（首建/手工对齐口，见下）
//
// 基线文件：tools/render-baseline.json（入库；先例 tools/swf-code-baseline.json）。
// 形状由 tools/tools/BaselineFile.hx 契约钉死：{"source":"self"|"references",
// "entries":{"<asset>|<symbol>|<shotId>":{"hash","width","height"}}}，键升序、
// 紧凑无空白——本文件写基线时逐字节复刻该序列化（排序 + 字段序 hash/width/
// height），二次重建不产生假 diff。
//
// 比对语义（自回归立场，issue #57 现状节）：基线是首跑 openfl 截图，门禁证明
// 「没变」不证明「和原版一致」；source 字段只记来源（换源口），比对逻辑不按
// 它分支。真 Flash 参考采集（legacy/references，人 TODO）就位后走
// --update-baseline --source references 同管道重建即得保真对拍。
//
// 退出码：0 全通过；1 有红或有错；2 基建坏（haxe 编译失败 / 基线缺文件 /
// 重建时有资产错——不写残缺基线）。
//
// 输入指纹跳探（issue #249 规模修正，2026-12-17）：比对模式下，输入指纹
// （tools/render-inputs.json，入库）未变的资产**不重探**——自回归基线的语义
// 本来就把「输入没变 ⇒ 输出=基线」当作定义性事实（逐字节确定性是探针与
// 基线入库的前提，双跑逐字节一致是 #57 首跑实证）。为什么必须：#249 入库
// 把清单拉到 4598 资产（T2 重资产 ~5s CPU/资产级），批量+并发后全量重探
// 在 2 核节流容器实测 ≈36 分钟、CI 连同构建与 T3 必撞 web-build 60m 作业墙
// （attempt-1 实证门禁步 40 分钟未跑完被砍）。重探的面收敛到三处：
//   ① 指纹变了的资产（swf 换版/zip 重转/探针或 k 变 → 全量重探，flag day）；
//   ② 金丝雀样例（资产键 SHA1 取模的固定 ~1/32 子集，跨跑恒同——无输入
//      变化时栅格化链路的跨运行确定性仍有实探证据，只是成本有界）；
//   ③ --probe-all 强制全量（确定性审计/排障逃逸口）。
// 指纹 = swf 字节 SHA1 + 转换 zip 内容 SHA1 + 探针 js SHA1 + k。zip 入指纹
// 是因为转换管线（vendored swf 库版本）变了 zip 内容就变——不按它跳会漏
// 「转换层行为变了」的重探。基线缺条目的指纹不变资产照常重探（基线残缺
// 该以 missing 红现身，不许跳过藏起来）。
// zip 指纹不是原始字节 SHA1（2026-12-18 #249 attempt-3 修正）：每次转换都把
// 一枚新随机 uuid 写进 data.json（"uuid":"…"）并在 library.json 的
// libraryArgs 里回声——同一 swf 转换两次 zip 字节必然不同，跨构建机（本地
// 预热 vs CI 现转）指纹永不命中、跳探永远不生效。指纹改按**内容语义**算：
// zip 条目逐条取解压后内容（data.json/library.json 先把 uuid 串归一化成
// 定值），按条目名排序后哈希链（uuid-determinism 实证：同 swf 两次转换的
// 解压内容仅 uuid 一处差异，见 zipContentHash）。条目顺序/mtime 等容器噪声
// 天然不进指纹。

import { execFileSync, spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import crypto from 'node:crypto';
import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';

const REPO = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const PROBE_JS = path.join(REPO, 'export/render-gate/render-probe.js');
const BASELINE = path.join(REPO, 'tools/render-baseline.json');
// 超时是「抓挂死探针」的兜底，不是渲染耗时的预算：重资产（a6291_1 141 shape
// 133 步 / farmui2_v_58 2106 拍点 300 步）在节流容器 CPU 上自然完成要
// 165–175s（2026-12-02 #128 实测，内容比对本身全绿），120s 在这类机器上
// 必出 ETIMEDOUT 假错误行。真挂死只是多等一会，不影响判定语义。
const PROBE_TIMEOUT_MS = 300_000;

const argv = process.argv.slice(2);
const only = flagValue('--only');
const selfCheck = argv.includes('--self-check');
const update = argv.includes('--update-baseline');
const source = flagValue('--source');
const k = flagValue('--k') || '10';
const outFile = flagValue('--out') || path.join(REPO, 'export/render-gate/report.txt');
// 探针并发度（issue #249 入库把清单拉到 4598 资产，串行逐探针在 CI 撞
// web-build 60m 墙——2026-12-17 attempt-1 实证：门禁步 40m 未跑完被作业级
// 超时砍掉）。每资产一个独立 node 进程的隔离语义不变，只是把「逐个 spawn
// 等死」换成限宽并发池；结果数组按清单序聚合，报告逐字节同构。缺省
// availableParallelism（cgroup 感知的核数），--jobs N 可手调（基线重建在
// 大内存机器上开大些，CI 不用动）。
const jobs = Math.max(1, parseInt(flagValue('--jobs') || '0', 10) || defaultJobs());
function defaultJobs() {
  const n = typeof os.availableParallelism === 'function' ? os.availableParallelism() : os.cpus().length;
  return Math.max(1, n);
}

if (source !== null && source !== 'self' && source !== 'references') {
  console.error(`--source 只认 self|references（换源口），收到 "${source}"`);
  process.exit(2);
}

function flagValue(name) {
  const i = argv.indexOf(name);
  return i >= 0 ? argv[i + 1] : null;
}

// ---- 1. 编探针 ----
try {
  execFileSync('haxe', [
    '-cp', 'tools', '-cp', 'test',
    '-lib', 'format', '-lib', 'swf', '-lib', 'openfl', '-lib', 'lime',
    '-js', PROBE_JS, '-main', 'RenderProbe',
  ], { cwd: REPO, stdio: ['ignore', 'pipe', 'pipe'] });
} catch (e) {
  console.error('探针编译失败（haxe）:\n' + e.stderr + e.stdout);
  process.exit(2);
}

// ---- 2/3. 清单 + libraries.xml 反查（TimelineGate 同款）----
const libIdOf = new Map();
{
  const xml = fs.readFileSync(path.join(REPO, 'libraries.xml'), 'utf8');
  for (const m of xml.matchAll(/<library\s+path="([^"]+)"\s+id="([^"]+)"[^>]*\/>/g)) {
    const p = m[1].replace(/^assets\/legacy\//, '');
    libIdOf.set(p, m[2]);
  }
}
const manifest = fs.readFileSync(path.join(REPO, 'assets/legacy-assets.txt'), 'utf8')
  .split('\n').map(l => l.trim()).filter(l => l && !l.startsWith('#'));

const assets = manifest.filter(a => !only || a.includes(only));
if (assets.length === 0) {
  console.error(`--only ${only}：清单里没有匹配的资产`);
  process.exit(2);
}

// 探针指纹在编译落定后立刻取（各模式共用：update 入库、compare 判定跳探）
const probeFp = probeFingerprint();

// ---- 基线读写（形状契约见文件头）----
function readBaseline() {
  if (!fs.existsSync(BASELINE)) return null;
  const doc = JSON.parse(fs.readFileSync(BASELINE, 'utf8'));
  return { source: doc.source || 'self', entries: doc.entries || {} };
}

// 键升序 + 字段序 hash/width/height + 紧凑——逐字节复刻 BaselineFile.stringify
function writeBaseline(doc) {
  const keys = Object.keys(doc.entries).sort();
  const parts = keys.map(key => {
    const e = doc.entries[key];
    return JSON.stringify(key) + ':{' + `"hash":${JSON.stringify(e.hash)},"width":${e.width}` +
      `,"height":${e.height}}`;
  });
  const text = `{"source":${JSON.stringify(doc.source)},"entries":{${parts.join(',')}}}`;
  fs.writeFileSync(BASELINE, text);
}

// ---- 输入指纹（文件头「输入指纹跳探」节：tools/render-inputs.json，入库）----
// 形状：{"global":{"probe":"<sha1>","k":"<k>"},"assets":{"<清单路径>":
// {"swf":"<sha1>","zip":"<sha1>"}}}——键升序紧凑序列化（基线同款纪律，
// 重建不产生假 diff）。不入基线本体：BaselineFile 的形状被 write-tests
// 契约钉死，加字段就要动 test/**（append-only）——指纹是本闸私有账本。
const INPUTS = path.join(REPO, 'tools/render-inputs.json');

function sha1File(p) {
  return crypto.createHash('sha1').update(fs.readFileSync(p)).digest('hex');
}

function probeFingerprint() {
  // haxe 编译不是逐字节确定的：lime AssetCache 构造器里的 version 是每次
  // 编译重新掷的随机数（同源码连编两次仅此一行不同，2026-12-17 实测 diff
  // 恰好 2 行）。探针指纹关心的是「探针逻辑身份」不是缓存破坏串，哈希前
  // 把这处掷骰归一化——其余字节原样进 SHA1，源码/依赖一变哈希就变。
  const text = fs.readFileSync(PROBE_JS, 'utf8');
  const normalized = text.replace(/(\tthis\.version = )\d{5,6}(;)/g, '$1NORMALIZED$2');
  return crypto.createHash('sha1').update(normalized, 'utf8').digest('hex');
}

// zip 内容指纹（文件头「输入指纹跳探」节，#249 attempt-3）：中心目录逐条目
// 取解压后内容哈希，data.json/library.json 先归一化随机 uuid（同一 swf 两次
// 转换的解压内容仅此一处差异——2026-12-17 实证：data.json 第 18 字节起
// "uuid":"…"、library.json 的 libraryArgs 回声同一 token，其余逐字节同）。
// 条目名排序后进哈希链 ⇒ 条目顺序、容器 mtime、压缩实现差异全不进指纹；
// 指纹关心的只是「这批符号/位图/脚本源是不是同一转换输入的产物」。
// 解析失败（zip 截断/结构坏）返回 null——调用侧按指纹不匹配照常重探，
// 坏 zip 会在探针侧以错误行现身，不在指纹层藏。
function zipContentHash(zipPath) {
  let buf;
  try { buf = fs.readFileSync(zipPath); } catch { return null; }
  try {
    // EOCD：尾部 22 字节起找 PK\x05\x06（swf 库写出的 zip 无 comment，但
    // 按规范从尾扫描兼容任意 comment 长度）
    let eocd = -1;
    for (let i = buf.length - 22; i >= Math.max(0, buf.length - 22 - 65536); i--) {
      if (buf.readUInt32LE(i) === 0x06054b50) { eocd = i; break; }
    }
    if (eocd < 0) return null;
    const count = buf.readUInt16LE(eocd + 10);
    let off = buf.readUInt32LE(eocd + 16);
    const entries = [];
    let uuid = null;
    for (let e = 0; e < count; e++) {
      if (buf.readUInt32LE(off) !== 0x02014b50) return null;
      const method = buf.readUInt16LE(off + 10);
      const compSize = buf.readUInt32LE(off + 20);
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
      if (method === 0) content = Buffer.from(comp);
      else if (method === 8) content = zlib.inflateRawSync(comp);
      else return null; // 未知压缩方法：内容语义取不出
      if (name === 'data.json' || name === 'library.json') {
        let text = content.toString('utf8');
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
    return hash.digest('hex');
  } catch {
    return null;
  }
}

function assetFingerprint(asset) {
  const swf = path.join(REPO, 'assets/legacy', asset);
  const zip = zipOf(asset);
  return {
    swf: fs.existsSync(swf) ? sha1File(swf) : null,
    zip: zip != null ? zipContentHash(zip) : null,
  };
}

function readInputs() {
  if (!fs.existsSync(INPUTS)) return null;
  try {
    return JSON.parse(fs.readFileSync(INPUTS, 'utf8'));
  } catch {
    return null;
  }
}

function writeInputs(doc) {
  const keys = Object.keys(doc.assets).sort();
  const parts = keys.map(key => {
    const e = doc.assets[key];
    return JSON.stringify(key) + ':{' + `"swf":${JSON.stringify(e.swf)},"zip":${JSON.stringify(e.zip)}}`;
  });
  const text = `{"global":{"probe":${JSON.stringify(doc.global.probe)},"k":${JSON.stringify(doc.global.k)}}` +
    `,"assets":{${parts.join(',')}}}`;
  fs.writeFileSync(INPUTS, text);
}

// 金丝雀样例（文件头「输入指纹跳探」节②）：资产键 SHA1 首字节取模的固定
// 子集——与清单序/机器无关，跨跑恒同。返回 true = 该资产本轮强制重探。
function isCanary(asset) {
  const h = crypto.createHash('sha1').update(asset, 'utf8').digest();
  return h[0] % 32 === 0; // ≈1/32（3.1%），4598 规模 ≈144 资产
}

// 指纹匹配判定：输入账本里该资产的 swf/zip 哈希与现值全等、且全局
// probe/k 与本轮一致 ⇒ 可跳。null = 无账本/键缺（视为不匹配，照常重探）。
function fingerprintMatch(inputs, asset, probeFp, fp) {
  if (inputs == null) return false;
  if (!inputs.global || inputs.global.probe !== probeFp || inputs.global.k !== k) return false;
  const rec = (inputs.assets || {})[asset];
  if (!rec) return false;
  return fp.swf != null && fp.zip != null && rec.swf === fp.swf && rec.zip === fp.zip;
}

const probeAll = argv.includes('--probe-all');
const updateInputs = argv.includes('--update-inputs');

// ---- 4. 跑探针 ----
// spawnSync → 异步 spawn 的等价物（并发池的底座，2026-12-17 #249）：返回
// spawnSync 同款形状 {status, stdout, stderr, error}，下游解析逻辑逐字不变。
// timeout/maxBuffer 手实现：node 20 的 spawn 超时只杀进程不发 error 事件
// （实验实测 close(null, SIGTERM)），不额外标记的话超时会被误读成「探针
// 正常退出但 stdout 不是 JSON」；maxBuffer 同理（spawnSync 会 ENOBUFS）。
function spawnCapture(cmd, args, opts) {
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

// 探针输出 JSON 行 → 资产结果（spawn 与解析分离，2026-12-17 #249：批量模式
// 的逐行解析与单跑的末行解析共用同一套判定，报告逐字节同构的前提）。
function analyzeJson(asset, d, mode) {
  if (d == null) return null;
  if (d.error) {
    return { asset, kind: 'error', detail: String(d.error).split('\n').slice(0, 3).join(' ') };
  }
  const base = {
    asset, kind: d.pass ? 'pass' : 'red',
    targets: d.targets, shots: d.shots, coverage: d.coverage,
    render: d.render, scriptLog: (d.scriptLog || []).length,
  };
  if (mode === 'update') {
    return { ...base, kind: 'pass', entryKeys: d.entryKeys, entries: d.entries };
  }
  if (mode === 'inject') {
    return { ...base, injectKey: d.inject };
  }
  return base;
}

// spawn 结果 → 资产结果（单资产模式：stdout 末行是 JSON）
function analyzeRun(asset, r, mode) {
  if (r.error) {
    return { asset, kind: 'error', detail: `探针进程失败: ${r.error.message}` };
  }
  const lines = (r.stdout || '').split('\n').filter(l => l.trim());
  const jsonLine = lines.length > 0 && lines[lines.length - 1].startsWith('{')
    ? lines[lines.length - 1] : null;
  let d = null;
  try { d = jsonLine ? JSON.parse(jsonLine) : null; } catch { d = null; }
  if (!d) {
    // 探针崩时真实报错在 stderr（require 抛错/未捕获异常都在那），只拼 stdout
    // 尾会把环境性崩全遮成空尾巴（2026-11-26 runner 首跑：pako 路径写死容器
    // 布局，全资产 exit=1 空 stdout，stderr 里才有 MODULE_NOT_FOUND）。
    // stdout 是截断的 JSON 时尾段全是库日志噪音（TimelineGate 同款，2026-11-28
    // #89 farmui2 实证）——标注「截断的 JSON」带体积与首段，不搬噪音进步日志。
    const stdout = r.stdout || '';
    const tail = stdout.slice(-300);
    const errTail = (r.stderr || '').trim().split('\n').slice(-3).join(' | ');
    let stdoutPart;
    if (stdout.length === 0) {
      stdoutPart = '（stdout 空）';
    } else if (stdout.trimStart().startsWith('{') && !stdout.trimEnd().endsWith('}')) {
      stdoutPart = `（stdout ${stdout.length} 字节，是截断的 JSON——首 80 字符：${stdout.trimStart().slice(0, 80)}…）`;
    } else {
      stdoutPart = tail;
    }
    return { asset, kind: 'error', detail: `stdout 末行不是 JSON（exit=${r.status}）… ${errTail || stdoutPart}` };
  }
  return analyzeJson(asset, d, mode);
}

function zipOf(asset) {
  const id = libIdOf.get(asset);
  if (!id) return null;
  const zip = path.join(REPO, 'export/html5/bin/lib', `${id}.zip`);
  if (!fs.existsSync(zip)) return null;
  return zip;
}

function zipError(asset) {
  const id = libIdOf.get(asset);
  if (!id) {
    return { asset, kind: 'error', detail: `libraries.xml 里没有 ${asset} 的 <library> 行` };
  }
  return { asset, kind: 'error', detail: `缺 export/html5/bin/lib/${id}.zip（先 haxelib run openfl build html5）` };
}

async function runProbe(asset, mode) {
  const swf = path.join(REPO, 'assets/legacy', asset);
  const zip = zipOf(asset);
  if (zip == null) return zipError(asset);
  const args = [path.join(REPO, 'tools/run-openfl-node.js'), PROBE_JS, swf, zip, '--k', k];
  if (mode === 'update') {
    args.push('--update');
  } else {
    args.push('--baseline', BASELINE);
    if (mode === 'inject') args.push('--inject', 'scale');
  }
  const r = await spawnCapture('node', args, {
    cwd: REPO, timeout: PROBE_TIMEOUT_MS, maxBuffer: 512 * 1024 * 1024,
  });
  return analyzeRun(asset, r, mode);
}

// 批量模式编排（issue #249 规模修正，2026-12-17，TimelineGate 同款）：资产分
// chunk 进 --batch 清单，一个探针进程跑整 chunk——单资产一进程在 4598 资产
// 时代的 boot 开销（node 启动 + 探针 js 解析，容器实测 0.5s+ CPU/资产，轻资产
// 总耗的九成）吃掉 CI 60 分钟墙的大半，attempt-1 实证门禁步 40m 未跑完被作业
// 级超时砍掉。探针逐资产一行 JSON 即时落 stdout；缺行/坏行的资产降级回单资产
// 重跑——崩溃归因精确到资产，不让一个炸点拖全批。结果数组仍按清单序（runPool
// 下标回填），报告逐字节同构。mode 取 'update'|'compare'（inject 是单资产
// 自检语义，不走批量）。
const BATCH_SIZE = 40;
async function runBatched(assets, jobs, mode) {
  const runnable = [];
  const preErrors = new Map();
  for (const asset of assets) {
    if (zipOf(asset) == null) preErrors.set(asset, zipError(asset));
    else runnable.push(asset);
  }
  const chunks = [];
  for (let i = 0; i < runnable.length; i += BATCH_SIZE) {
    chunks.push(runnable.slice(i, i + BATCH_SIZE));
  }
  const batchArgs = [];
  if (mode === 'update') {
    batchArgs.push('--update');
  } else {
    batchArgs.push('--baseline', BASELINE);
  }
  const byAsset = new Map();
  await runPool(chunks, jobs, async (chunk, chunkIndex) => {
    const listFile = path.join(REPO, 'export/render-gate', `batch-${process.pid}-${chunkIndex}.txt`);
    fs.mkdirSync(path.dirname(listFile), { recursive: true });
    fs.writeFileSync(listFile, chunk.map(a =>
      `${path.join(REPO, 'assets/legacy', a)}\t${zipOf(a)}`).join('\n') + '\n');
    // 超时按 chunk 规模等比放大（单资产预算 × 资产数）：批内一个挂死资产
    // 拖死整批是最坏形态，缺失行降级回单资产重跑兜住归因
    const r = await spawnCapture('node', [
      path.join(REPO, 'tools/run-openfl-node.js'), PROBE_JS, '--batch', listFile,
      '--k', k, ...batchArgs,
    ], { cwd: REPO, timeout: PROBE_TIMEOUT_MS * chunk.length, maxBuffer: 512 * 1024 * 1024 });
    try { fs.unlinkSync(listFile); } catch { /* 清理失败无碍 */ }
    const lines = (r.stdout || '').split('\n').filter(l => l.trim() && l.startsWith('{'));
    const parsed = [];
    for (const line of lines) {
      let d = null;
      try { d = JSON.parse(line); } catch { d = null; }
      parsed.push(d);
    }
    // 批量 JSON 行与 chunk 按下标一一对应（探针逐行即时输出）；坏行/缺行
    // 的资产收集起来回退单跑。行数比资产多不可能（逐资产恰好一行）。
    const retry = [];
    for (let i = 0; i < chunk.length; i++) {
      const d = i < parsed.length ? parsed[i] : null;
      if (d == null || d.batchError) {
        retry.push(chunk[i]);
        continue;
      }
      const result = analyzeJson(chunk[i], d, mode);
      if (result == null) retry.push(chunk[i]);
      else byAsset.set(chunk[i], result);
    }
    if (retry.length > 0) {
      for (const asset of retry) {
        byAsset.set(asset, await runProbe(asset, mode));
      }
    }
  });
  return assets.map(a => preErrors.get(a) || byAsset.get(a));
}

// 限宽并发池（#249，2026-12-17）：items 序发车、最多 width 个在飞，结果数组
// 与 items 同序（聚合按原始下标回填——并发只改墙钟不改报告内容，报告逐字节
// 与串行同构）。fn 抛错也回填为 rejected 形态由调用点兜（本工具内 fn 自己
// 全兜成 kind:'error'，不向上抛）。
async function runPool(items, width, fn) {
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

// ---- 4'. 指纹账本重建（--update-inputs）：入库账本的首建与手工对齐口。
// 只算指纹不重探——成立的前提正是「输出=基线」的定义性事实：调用者用这
// 条命令即是在断言「本轮探针/zip/资产与基线条目同源」（首次入库与换源
// 重建同满足；探针改了但验证过行为逐字节不变时，它是免重探对齐的手工口，
// 风险自担——常规路径永远是 --update-baseline 同程更新）。
if (updateInputs) {
  const inputs = readInputs() || { global: {}, assets: {} };
  inputs.global = { probe: probeFp, k };
  let n = 0;
  for (const asset of assets) {
    if (zipOf(asset) == null) {
      console.error(`指纹重建中止：${asset} 缺 zip（libraries.xml 无行或 export/html5/bin/lib 未构建）`);
      process.exit(2);
    }
    inputs.assets[asset] = assetFingerprint(asset);
    n++;
  }
  writeInputs(inputs);
  console.log(`输入指纹已重建：${path.relative(REPO, INPUTS)}（${n} 资产，probe=${probeFp.slice(0, 12)}…，k=${k}）`);
  process.exit(0);
}

// ---- 5. 自检模式（完成标准 2）----
if (selfCheck) {
  const target = assets[0];
  const baseline = readBaseline();
  if (!baseline) {
    console.error(`自检须先有基线（${path.relative(REPO, BASELINE)} 不存在，先 --update-baseline）`);
    process.exit(2);
  }
  const normal = await runProbe(target, 'compare');
  const injected = await runProbe(target, 'inject');
  const lines = [];
  lines.push(`注入式自检（issue #57 完成标准 2）：${target}`);
  const normalOk = normal.kind === 'pass';
  lines.push(`  正常跑：${normalOk ? '通过 ✓' : '没通过 ✗（' + (normal.detail || normal.render.split('\n')[0]) + '）'}`);
  const red = injected.kind === 'red';
  // 红必须落在注入目标的拍点键上（render 行含 |注入键|），不是别处红
  const onTarget = red && injected.injectKey != null && injected.injectKey !== ''
    && injected.render.split('\n').some(l => l.includes(`|${injected.injectKey}|`));
  const injectWhy = injected.injectKey == null || injected.injectKey === ''
    ? '该资产所有记录目标都渲染为空，选不出注入目标（换资产或先修渲染）'
    : (injected.detail || 'exit=' + injected.kind);
  lines.push(`  注入 scale（首个有可见画面的记录目标 scaleX=2）：${red ? '红 ✓' : '没红 ✗（' + injectWhy + '）'}`);
  lines.push(`  红项定位在注入目标（${injected.injectKey}）的拍点键：${onTarget ? '✓' : '✗'}`);
  if (red) lines.push('  ' + injected.render.split('\n').slice(0, 4).join('\n  '));
  const ok = normalOk && red && onTarget;
  lines.push(ok ? '自检结论：门禁有牙齿（改坏一处渲染 → 精确红在该符号的拍点）' : '自检结论：门禁失牙（注入不红 = 门禁形同虚设）');
  const text = lines.join('\n');
  console.log(text);
  fs.mkdirSync(path.dirname(outFile), { recursive: true });
  fs.writeFileSync(outFile, text + '\n');
  process.exit(ok ? 0 : 1);
}

// ---- 5'. 重建基线模式（换源口在 --source）----
if (update) {
  const existing = readBaseline();
  const doc = { source: source !== null ? source : (existing ? existing.source : 'self'), entries: {} };
  if (existing) Object.assign(doc.entries, existing.entries);
  const results = await runBatched(assets, jobs, 'update');
  const errs = results.filter(r => r.kind === 'error');
  if (errs.length > 0) {
    // 有资产错就不写基线：残缺基线会让失败资产的拍点悄悄消失（下次比对
    // 该资产全 missing——错误必须挡在重建这一层）
    console.error('重建中止（有资产出错，不写残缺基线）：');
    for (const e of errs) console.error(`  ${e.asset}: ${e.detail}`);
    process.exit(2);
  }
  let total = 0;
  for (const r of results) {
    if (r.entryKeys.length !== r.entries.length) {
      console.error(`重建中止：${r.asset} 的 entryKeys/entries 数量不一致（探针契约破坏）`);
      process.exit(2);
    }
    // 选中的资产整体替换（去掉旧键再加新键）：--only 子集重建不留陈旧拍点
    const prefix = r.asset + '|';
    for (const key of Object.keys(doc.entries)) {
      if (key.startsWith(prefix)) delete doc.entries[key];
    }
    for (let i = 0; i < r.entryKeys.length; i++) {
      doc.entries[r.entryKeys[i]] = r.entries[i];
      total++;
    }
  }
  writeBaseline(doc);
  // 输入指纹同程更新（文件头「输入指纹跳探」节）：与基线同生同灭——上面
  // 「有资产错就不写基线」的中止在写指纹之前，账本与基线不会一新一旧。
  // 合并语义与基线一致：--only 子集重建只替换本次选中资产的指纹条目。
  {
    const inputs = readInputs() || { global: {}, assets: {} };
    inputs.global = { probe: probeFp, k };
    for (const r of results) {
      inputs.assets[r.asset] = assetFingerprint(r.asset);
    }
    writeInputs(inputs);
  }
  const shots = results.reduce((s, r) => s + r.shots, 0);
  console.log(`基线已重建：${path.relative(REPO, BASELINE)}（source=${doc.source}，${results.length} 资产、${total} 拍点、${total === shots ? '全部入库' : '数量异常 ' + total + '/' + shots}；输入指纹 tools/render-inputs.json 同程更新）`);
  process.exit(0);
}

// ---- 5''. 比对模式（默认）----
const baseline = readBaseline();
if (!baseline) {
  console.error(`缺基线文件 ${path.relative(REPO, BASELINE)}：先 node tools/RenderGate.mjs --update-baseline`);
  process.exit(2);
}

// 输入指纹跳探分流（文件头「输入指纹跳探」节）：指纹未变 + 基线条目在 +
// 非金丝雀 + 未 --probe-all ⇒ 不重探，结果直接按通过记（「输入没变 ⇒ 输出
// =基线」是自回归基线的定义性事实）。基线缺条目不跳——残缺要以 missing
// 红现身；zip 缺失不跳——走 zipError 的基建错误行（分流不改变错误语义）。
const baselineAssets = new Set();
for (const key of Object.keys(baseline.entries)) {
  const bar = key.indexOf('|');
  if (bar > 0) baselineAssets.add(key.substring(0, bar));
}
const inputsDoc = readInputs();
const probeSet = [];
const skipped = new Map();
let canaryCount = 0;
for (const asset of assets) {
  const fp = zipOf(asset) != null ? assetFingerprint(asset) : { swf: null, zip: null };
  const canary = isCanary(asset);
  if (canary) canaryCount++;
  const skip = !probeAll && !canary && fingerprintMatch(inputsDoc, asset, probeFp, fp)
    && baselineAssets.has(asset) && zipOf(asset) != null;
  if (skip) {
    skipped.set(asset, {
      asset, kind: 'pass', skip: true,
      render: `资产 ${asset}：通过（输入指纹未变，跳过重探——自回归基线的定义性事实；金丝雀样例与 --probe-all 不受影响）`,
    });
  } else {
    probeSet.push(asset);
  }
}
const probed = await runBatched(probeSet, jobs, 'compare');
const probedByAsset = new Map(probed.map(r => [r.asset, r]));
const results = assets.map(a => skipped.get(a) || probedByAsset.get(a)
  || { asset: a, kind: 'error', detail: '编排内部错误：探针结果缺失（既未跳过也无重探结果）' });
const pass = results.filter(r => r.kind === 'pass');
const red = results.filter(r => r.kind === 'red');
const err = results.filter(r => r.kind === 'error');

// 覆盖数汇总（盲区如实报，不判红：JPEG 黑兜底、动态文本字形盒、实例化失败）
const cov = results.reduce((acc, r) => {
  if (!r.coverage) return acc;
  acc.png += r.coverage.png || 0;
  acc.jpg += r.coverage.jpg || 0;
  acc.fillTextCalls += r.coverage.fillTextCalls || 0;
  acc.fallbackSources += r.coverage.fallbackImageSources || 0;
  acc.instantiateFails += r.coverage.instantiateFailCount || 0;
  if ((r.coverage.decodeFail || []).length > 0) acc.decodeFailAssets.push(r.asset);
  if ((r.coverage.instantiateFails || []).length > 0) acc.instantiateFailAssets.push(r.asset);
  return acc;
}, { png: 0, jpg: 0, fillTextCalls: 0, fallbackSources: 0, instantiateFails: 0, decodeFailAssets: [], instantiateFailAssets: [] });

const lines = [];
lines.push('# T2 资产渲染对拍报告（issue #57，自回归基线：基线=首跑 openfl 截图，证明「没变」）');
lines.push(`基线来源 source=${baseline.source}${baseline.source === 'self' ? '（真 Flash 参考采集是人 TODO；就位后 --update-baseline --source references 换源重建）' : ''}`);
lines.push(`覆盖 ${results.length}/${manifest.length} 个清单资产（${only ? '过滤子串 "' + only + '"；' : ''}k=${k}，${new Date().toISOString()}）`);
lines.push(`通过 ${pass.length}，红 ${red.length}，错误 ${err.length}；拍点 ${results.reduce((s, r) => s + (r.shots || 0), 0)}（符号目标 ${results.reduce((s, r) => s + (r.targets || 0), 0)}）；跳探 ${skipped.size}（输入指纹未变），实探 ${probeSet.length}（含金丝雀样例 ${canaryCount}）${probeAll ? '；--probe-all 全量重探' : ''}`);
lines.push(`覆盖数：PNG 解码 ${cov.png}、JPEG（黑兜底，format 无解码器）${cov.jpg}、动态文本字形盒 fillText ${cov.fillTextCalls}、位图兜底采样 ${cov.fallbackSources}、实例化失败符号 ${cov.instantiateFails}`);
if (cov.decodeFailAssets.length > 0) lines.push(`位图解码失败资产：${cov.decodeFailAssets.map(a => path.basename(a)).join('、')}`);
if (cov.instantiateFailAssets.length > 0) lines.push(`实例化失败资产：${cov.instantiateFailAssets.map(a => path.basename(a)).join('、')}`);
if (red.length > 0) lines.push(`红资产：${red.map(r => path.basename(r.asset)).join('、')}`);
if (err.length > 0) lines.push(`错误资产：${err.map(r => path.basename(r.asset)).join('、')}`);
lines.push('');
for (const r of results) {
  if (r.kind === 'error') {
    lines.push(`资产 ${r.asset}：错误——${r.detail}`);
  } else {
    lines.push(r.render);
  }
  if ((r.scriptLog || 0) > 0) {
    lines.push(`  （库侧日志 ${r.scriptLog} 条进探针 JSON 的 scriptLog，此处不展开）`);
  }
  if (r.coverage && (r.coverage.instantiateFails || []).length > 0) {
    lines.push(`  （实例化失败符号：${r.coverage.instantiateFails.join('；')}）`);
  }
  lines.push('');
}
const text = lines.join('\n');
console.log(text);
fs.mkdirSync(path.dirname(outFile), { recursive: true });
fs.writeFileSync(outFile, text + '\n');
console.error(`报告已落 ${path.relative(REPO, outFile)}（gitignored，贴 issue 评论用）`);
process.exit(red.length + err.length > 0 ? 1 : 0);
