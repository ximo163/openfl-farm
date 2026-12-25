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
//
// zip 腐蚀防护（issue #263，2026-12-24 #358 起机制本体在 tools/ZipGate.mjs
// ——T3 TimelineGate 同源复用同一批 zip 的校验/重转换收敛）：三关校验
// （CRC + 解压长度 + data.json/library.json 真 JSON.parse 非空对象）、
// 重转换收敛、自检注入件、超时/轮数的行为参数入口（env 覆写
// ZIP_CONVERT_TIMEOUT_MS / ZIP_CONVERT_MAX_ROUNDS，缺省 300s/4 轮——
// 120s 是按重资产 7s×17 倍定的，#304 实证病型 diy/1.swf 150KB 轻件无争用
// 单转 73.4s、并行争 CPU 下 >120s，缺省抬到 300s 与 microbuild.py 同源）
// 都在该模块文件头。本闸三种模式（比对/重建基线/重建指纹）开跑前仍对
// 选中资产逐只过闸（validateRepairZips），语义与 #263 落地时一致。
// 边界（issue 划定）：不修 AnimateLibraryExporter 本体（haxelib 只读层，
// FD 泄漏归上游，lessons 已记）。

import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';
// zip 腐蚀防护机制本体（#263 → #358 共享，文件头「zip 腐蚀防护」节）
import {
  ZIP_CONVERT_MAX_ROUNDS, spawnCapture, runPool,
  inspectZip, repairZip, validateRepairZips,
  rewriteZipEntry, corruptZipStreamByte,
} from './ZipGate.mjs';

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
// 解析失败（zip 截断/结构坏）返回 null——调用侧按指纹不匹配照常重探。
// #263 起哈希由 inspectZip 的同一趟解压产出（一趟解压同时出三关校验与指纹，
// 不重复 inflate）；健康 zip 的哈希与 #249 语义逐字节一致（hash 链与 uuid
// 归一化逻辑一字未动）。
function zipContentHash(zipPath) {
  const insp = inspectZip(zipPath);
  return insp.contentHash;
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

// ---- 4'. 指纹账本重建（--update-inputs）：入库账本的首建与手工对齐口。
// 只算指纹不重探——成立的前提正是「输出=基线」的定义性事实：调用者用这
// 条命令即是在断言「本轮探针/zip/资产与基线条目同源」（首次入库与换源
// 重建同满足；探针改了但验证过行为逐字节不变时，它是免重探对齐的手工口，
// 风险自担——常规路径永远是 --update-baseline 同程更新）。
if (updateInputs) {
  // 腐蚀防护（issue #263）：指纹必须采自三关全过的 zip——坏 zip 的哈希入库
  // 会让账本记进腐败态指纹（永远不再匹配健康重转，跳探永久失效于该资产）
  const zipGate = await validateRepairZips(assets, jobs, '指纹重建', zipOf, zipError);
  const inputs = readInputs() || { global: {}, assets: {} };
  inputs.global = { probe: probeFp, k };
  let n = 0;
  for (const asset of assets) {
    const g = zipGate.get(asset);
    if (g == null || g.error != null) {
      console.error(`指纹重建中止：${asset} ${g && g.error ? 'zip 腐蚀不收敛（' + g.error.detail + '）' : '缺 zip（libraries.xml 无行或 export/html5/bin/lib 未构建）'}`);
      process.exit(2);
    }
    inputs.assets[asset] = {
      swf: fs.existsSync(path.join(REPO, 'assets/legacy', asset)) ? sha1File(path.join(REPO, 'assets/legacy', asset)) : null,
      zip: g.inspect ? g.inspect.contentHash : zipContentHash(zipOf(asset)),
    };
    n++;
  }
  writeInputs(inputs);
  console.log(`输入指纹已重建：${path.relative(REPO, INPUTS)}（${n} 资产，probe=${probeFp.slice(0, 12)}…，k=${k}）`);
  process.exit(0);
}

// ---- 5. 自检模式（完成标准 2 + issue #263 完成标准 3）----
if (selfCheck) {
  const target = assets[0];
  const baseline = readBaseline();
  if (!baseline) {
    console.error(`自检须先有基线（${path.relative(REPO, BASELINE)} 不存在，先 --update-baseline）`);
    process.exit(2);
  }
  // 自检目标 zip 先过腐蚀闸门（ci-gates.sh 跑序自检在全量对拍之前——不
  // 自愈的话开局即腐蚀的目标 zip 会让自检死成混淆形态：正常跑红/注入
  // 选不出目标全是 zip 坏不是门禁坏）。修复成本单资产秒级。
  {
    const zp = zipOf(target);
    if (zp != null && !inspectZip(zp).valid) {
      const rep = await repairZip(target, zp);
      if (!rep.ok) {
        console.error(`自检前置失败：${target} zip 腐蚀且 ${ZIP_CONVERT_MAX_ROUNDS} 轮重转换不收敛——${rep.detail}`);
        process.exit(1);
      }
      console.error(`自检前置：${target} zip 腐蚀已修复（${rep.rounds} 轮收敛）`);
    }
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

  // ---- issue #263 完成标准 3：zip 腐蚀防护的牙齿证明 ----
  // 三组注入（同一资产，zip 字节在 try/finally 里逐字节备份恢复——自检
  // 腐蚀的是真构建产物的就地副本，不恢复的话下次跑就是真腐蚀）：
  //   正例 A：CRC 层腐蚀（deflate 流翻字节）→ 校验必须红 + 修复路径必须
  //     收敛（重转产物健康）；
  //   正例 B：JSON 层腐蚀（重写 zip，data.json 换成 CRC 合法的非空坏内容
  //     ——"CRC 合法但内容串味"的实证形态）→ 必须红在 data.json 的 JSON
  //     关 + 修复收敛；
  //   反例 C：注入件在每次重转换后重新腐蚀（afterConvert 试验缝）→ 必须
  //     恰走 ZIP_CONVERT_MAX_ROUNDS 轮转换后响亮失败：失败详情点名资产、
  //     轮次、最后一轮错误形态。
  lines.push('');
  lines.push(`zip 腐蚀防护自检（issue #263 完成标准 3）：${target}`);
  const zipPath = zipOf(target);
  let zipOk = false;
  let zipWhy = '前置不满足';
  if (zipPath == null) {
    zipWhy = '缺 zip（先 haxelib run openfl build Project.xml html5），腐蚀自检跳过';
    lines.push(`  腐蚀自检：跳过 ✗（${zipWhy}）`);
  } else {
    const backup = fs.readFileSync(zipPath);
    let healthyHash = null;
    {
      const insp0 = inspectZip(zipPath);
      healthyHash = insp0.valid ? insp0.contentHash : null;
    }
    const subA = { detect: false, heal: false, rounds: 0, detail: '' };
    const subB = { detect: false, heal: false, rounds: 0, detail: '' };
    const subC = { attempts: 0, loud: false, names: false, detail: '' };
    try {
      if (healthyHash == null) {
        zipWhy = '自检目标 zip 本身就腐蚀（先跑主流程修复再自检）';
      } else {
        // 正例 A：CRC 层腐蚀（data.json 的 deflate 流翻字节）
        corruptZipStreamByte(zipPath, 'data.json');
        const inspA = inspectZip(zipPath);
        subA.detect = !inspA.valid;
        subA.detail = inspA.valid ? '校验绿（检出失败）' : inspA.reason;
        const repA = await repairZip(target, zipPath);
        subA.rounds = repA.rounds;
        // 修复产物的内容指纹必须等于腐蚀前健康值——uuid 归一化语义的端到端
        // 证据（重转换了新 uuid，容器字节必变，内容语义必须不变；#263 不动
        // 正常面的验收在 zip 层面落在这里）
        subA.heal = repA.ok && repA.inspect != null && repA.inspect.contentHash === healthyHash;
        // 正例 B：JSON 层腐蚀（重写 zip：data.json 内容换成 CRC 合法垃圾——
        // JSON.parse 必挂的形态，复刻 #249 实证的内容畸形族）
        rewriteZipEntry(zipPath, 'data.json', Buffer.from('7,,132 [corrupt-injection-not-json', 'utf8'));
        const inspB = inspectZip(zipPath);
        subB.detect = !inspB.valid && /data\.json JSON\.parse/.test(inspB.reason || '');
        subB.detail = inspB.valid ? '校验绿（检出失败）' : inspB.reason;
        const repB = await repairZip(target, zipPath);
        subB.rounds = repB.rounds;
        subB.heal = repB.ok && repB.inspect != null && repB.inspect.contentHash === healthyHash;
        // 反例 C：持续腐蚀（每次重转换后再注入）→ 恰 ZIP_CONVERT_MAX_ROUNDS
        // 轮转换后响亮失败，详情点名资产/轮次/最后一轮错误形态
        corruptZipStreamByte(zipPath, 'data.json'); // 先腐蚀进场（修复循环的触发条件）
        const repC = await repairZip(target, zipPath, () => {
          subC.attempts++;
          rewriteZipEntry(zipPath, 'data.json', Buffer.from(`{"corrupt":${subC.attempts}`, 'utf8'));
        });
        subC.loud = !repC.ok && subC.attempts === ZIP_CONVERT_MAX_ROUNDS;
        subC.detail = repC.detail || '（意外修复成功）';
        // 轮数模板跟 ZIP_CONVERT_MAX_ROUNDS 走（#358 起 env 可覆写，硬编码
        // 的「4」在覆写轮数时会把自己人的响亮红误判成失牙）
        const roundsRe = new RegExp(`zip 腐蚀修复 ${ZIP_CONVERT_MAX_ROUNDS} 轮不收敛`);
        subC.names = !repC.ok && roundsRe.test(repC.detail)
          && new RegExp(`第 ${ZIP_CONVERT_MAX_ROUNDS} 轮`).test(repC.detail) && /data\.json JSON\.parse/.test(repC.detail);
      }
    } finally {
      // 恢复语义用写回备份字节（不是重转）：重转产物内容与原件 uuid 不同
      // 但语义等价，而写回原字节连容器噪声都不留——自检对磁盘零净效应
      fs.writeFileSync(zipPath, backup);
    }
    zipOk = healthyHash != null && subA.detect && subA.heal && subB.detect && subB.heal
      && subC.loud && subC.names;
    lines.push(`  正例 A（CRC 层腐蚀：data.json deflate 流翻字节）：检出 ${subA.detect ? '✓' : '✗'}，修复收敛 ${subA.heal ? `✓（${subA.rounds} 轮）` : '✗'}——${subA.detail}`);
    lines.push(`  正例 B（JSON 层腐蚀：data.json 换成 CRC 合法垃圾）：检出 ${subB.detect ? '✓' : '✗（须红在 data.json JSON.parse 关）'}，修复收敛 ${subB.heal ? `✓（${subB.rounds} 轮）` : '✗'}——${subB.detail}`);
    lines.push(`  反例 C（持续腐蚀：每次重转换后重新注入）：恰 ${ZIP_CONVERT_MAX_ROUNDS} 轮转换后响亮失败 ${subC.loud ? '✓' : '✗'}，详情点名轮次与错误形态 ${subC.names ? '✓' : '✗'}`);
    lines.push(`    反例 C 失败详情：${subC.detail}`);
    lines.push(`  zip 已逐字节恢复原样（写回备份字节，自检对磁盘零净效应）`);
    lines.push(zipOk
      ? `自检结论：zip 腐蚀防护有牙齿（校验三关两族腐败都检出、重转换收敛、${ZIP_CONVERT_MAX_ROUNDS} 轮上限响亮红且点名资产/轮次/错误形态）`
      : `自检结论：zip 腐蚀防护失牙（${zipWhy}）`);
  }
  const allOk = ok && zipOk;
  const text = lines.join('\n');
  console.log(text);
  fs.mkdirSync(path.dirname(outFile), { recursive: true });
  fs.writeFileSync(outFile, text + '\n');
  process.exit(allOk ? 0 : 1);
}

// ---- 5'. 重建基线模式（换源口在 --source）----
if (update) {
  const existing = readBaseline();
  const doc = { source: source !== null ? source : (existing ? existing.source : 'self'), entries: {} };
  if (existing) Object.assign(doc.entries, existing.entries);
  // 腐蚀防护（issue #263）：基线必须采自三关全过的 zip——坏 zip 采出的拍点
  // 是脏捕获，且下面「有资产错就不写残缺基线」的保全语义不变（腐蚀不收敛
  // 的资产就是错误资产：整体中止、响亮点名、绝不静默跳过）
  const zipGate = await validateRepairZips(assets, jobs, '基线重建', zipOf, zipError);
  const zipBad = [];
  const zipGood = [];
  for (const a of assets) {
    const g = zipGate.get(a);
    if (!g || g.error != null) zipBad.push({ asset: a, error: g && g.error ? g.error : zipError(a) });
    else zipGood.push(a);
  }
  const goodResults = await runBatched(zipGood, jobs, 'update');
  const goodByAsset = new Map(goodResults.map(r => [r.asset, r]));
  const badByAsset = new Map(zipBad.map(b => [b.asset, b.error]));
  const results = assets.map(a => badByAsset.get(a) || goodByAsset.get(a));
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
// #263 腐蚀防护前置：跳探与否之前每只 zip 先过三关（CRC+双 JSON 真 parse）、
// 腐蚀即修复——指纹必须采自修复后的健康 zip，否则坏 zip 的内容哈希入库/
// 对账全在腐败态上打转；腐蚀 4 轮不收敛走响亮红错误行（点名资产+轮次+
// 错误形态），绝不静默缺行。
const zipGate = await validateRepairZips(assets, jobs, '比对', zipOf, zipError);
const baselineAssets = new Set();
for (const key of Object.keys(baseline.entries)) {
  const bar = key.indexOf('|');
  if (bar > 0) baselineAssets.add(key.substring(0, bar));
}
const inputsDoc = readInputs();
const probeSet = [];
const skipped = new Map();
const zipErrors = new Map();
let canaryCount = 0;
for (const asset of assets) {
  const g = zipGate.get(asset);
  if (g == null || g.error != null) {
    zipErrors.set(asset, (g && g.error) || zipError(asset));
    continue;
  }
  const fp = {
    swf: fs.existsSync(path.join(REPO, 'assets/legacy', asset))
      ? sha1File(path.join(REPO, 'assets/legacy', asset)) : null,
    zip: g.inspect ? g.inspect.contentHash : null,
  };
  const canary = isCanary(asset);
  if (canary) canaryCount++;
  const skip = !probeAll && !canary && fingerprintMatch(inputsDoc, asset, probeFp, fp)
    && baselineAssets.has(asset);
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
const results = assets.map(a => zipErrors.get(a) || skipped.get(a) || probedByAsset.get(a)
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
