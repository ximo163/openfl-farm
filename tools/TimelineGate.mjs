#!/usr/bin/env node
// T3 时间轴行为对拍门禁（issue #56）——自跑编排 CLI（CI 接线是人管的，本工具
// 只负责「能一条命令跑出报告」）：
//
//   node tools/TimelineGate.mjs                 # 全量 69 资产：逐个探针 → 汇总大报告
//   node tools/TimelineGate.mjs --only fish_01  # 只跑清单路径含子串的资产（调试用）
//   node tools/TimelineGate.mjs --self-check    # 注入式自检（完成标准 2）：正常跑须
//                                               # 通过 + 注入 skip-frame 后须红在第 2 步
//                                               # currentFrame——门禁有牙齿的证明
//
// 流水线（每资产一个独立 node 进程，互不串状态）：
//   1. 先把 tools/TimelineProbe.hx 编到 export/timeline-gate/timeline-probe.js
//      （export/ 在 .gitignore，产物不进库）；
//   2. assets/legacy-assets.txt（跳 # 注释）逐行 → swf 路径；
//   3. libraries.xml 的 <library path id> 反查库 id → export/html5/bin/lib/<id>.zip
//      （先跑过 haxelib run openfl build html5 才有这些 zip）；
//   4. 消费前 zip 腐蚀闸门（#358，tools/ZipGate.mjs——T2 RenderGate 同源机制）：
//      选中资产逐只过三关（CRC/双 JSON 真 parse），腐蚀的进并发重转换修复池，
//      4 轮不收敛响亮红错误行。为什么 T3 也要自己修：CI 跑序 T3 在 T2 之前
//      （ci-gates.sh [2/5]），只有 T2 会修的话沾染同族腐蚀时 T3 先全量红在
//      **不可豁免**的错误行（judge 判式钉死），且 T2 修复步跑序在后永远
//      轮不到救；#304 容器实证转换腐蚀率 ~4.4%（570/4655），不是理论风险。
//      自检模式同款前置（目标资产单只先修）；
//   5. node tools/run-openfl-node.js <探针> <swf> <zip>，stdout 末行 = 单行 JSON
//      （探针已把库侧日志拦进 JSON 的 scriptLog）；
//   6. 聚合：通过/红/错误、降级（盲区）剪辑与资产数、via=raw（走查 fallback）数，
//      大报告打到 stdout 并落 export/timeline-gate/report.txt（贴 issue 评论用，
//      不提交）。
//
// 退出码：0 全通过；1 有红或有错；2 基建坏（haxe 编译失败 / lib zip 整体缺失）。

import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
// zip 腐蚀防护机制本体（#263 → #358 两闸共享；行为参数 env 覆写
// ZIP_CONVERT_TIMEOUT_MS / ZIP_CONVERT_MAX_ROUNDS 见该模块文件头）
import {
  ZIP_CONVERT_MAX_ROUNDS, spawnCapture, runPool,
  inspectZip, repairZip, validateRepairZips,
} from './ZipGate.mjs';

const REPO = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const PROBE_JS = path.join(REPO, 'export/timeline-gate/timeline-probe.js');
const PROBE_TIMEOUT_MS = 120_000;

const argv = process.argv.slice(2);
const only = flagValue('--only');
const selfCheck = argv.includes('--self-check');
const outFile = flagValue('--out') || path.join(REPO, 'export/timeline-gate/report.txt');
// 探针并发度（issue #249 入库把清单拉到 4598 资产，串行逐探针在 CI 撞
// web-build 60m 墙——2026-12-17 attempt-1 实证：门禁步 40m 未跑完被作业级
// 超时砍掉，同批 RenderGate 同款处理）。每资产一个独立 node 进程的隔离
// 语义不变，只是把「逐个 spawn 等死」换成限宽并发池；结果数组按清单序
// 聚合，报告逐字节同构。缺省 availableParallelism（cgroup 感知），--jobs N
// 手调。
const jobs = Math.max(1, parseInt(flagValue('--jobs') || '0', 10) || defaultJobs());
function defaultJobs() {
  const n = typeof os.availableParallelism === 'function' ? os.availableParallelism() : os.cpus().length;
  return Math.max(1, n);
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
    '-js', PROBE_JS, '-main', 'TimelineProbe',
  ], { cwd: REPO, stdio: ['ignore', 'pipe', 'pipe'] });
} catch (e) {
  console.error('探针编译失败（haxe）:\n' + e.stderr + e.stdout);
  process.exit(2);
}

// ---- 2/3. 清单 + libraries.xml 反查 ----
const libIdOf = new Map();
{
  const xml = fs.readFileSync(path.join(REPO, 'libraries.xml'), 'utf8');
  for (const m of xml.matchAll(/<library\s+path="([^"]+)"\s+id="([^"]+)"[^>]*\/>/g)) {
    // path 形如 assets/legacy/<清单路径>——键统一成清单路径形态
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

// ---- 5. 跑探针 ----

// 探针输出 JSON 行 → 资产结果（spawn 与解析分离，2026-12-17 #249：批量模式
// 的逐行解析与单跑的末行解析共用同一套判定，报告逐字节同构的前提）。
function analyzeJson(asset, d) {
  if (d == null) return null;
  if (d.error) {
    return { asset, kind: 'error', detail: String(d.error).split('\n').slice(0, 3).join(' ') };
  }
  return {
    asset, kind: d.pass ? 'pass' : 'red',
    steps: d.steps, clips: d.recordedClips, downgraded: d.downgraded,
    via: d.via, inject: d.inject || null, render: d.render,
    scriptLog: (d.scriptLog || []).length,
  };
}

// spawn 结果 → 资产结果（单资产模式：stdout 末行是 JSON）
function analyzeRun(asset, r) {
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
    // stdout 尾若是截断的 JSON 碎片，里面塞满库日志噪音（frameScript 求值错
    // 的多行堆栈，2026-11-28 #89 farmui2 实证整段 detail 全是「btn is not
    // defined」复读、真因一字没有）——识别出来就标注「截断的 JSON」，体积与
    // 首尾入 detail，别把噪音当 detail 搬进步日志。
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
  return analyzeJson(asset, d);
}

async function runProbe(asset, inject) {
  const swf = path.join(REPO, 'assets/legacy', asset);
  const zip = zipOf(asset);
  if (zip == null) return zipError(asset);
  const args = [path.join(REPO, 'tools/run-openfl-node.js'), PROBE_JS, swf, zip];
  if (inject) args.push('--inject', 'skip-frame');
  const r = await spawnCapture('node', args, {
    cwd: REPO, timeout: PROBE_TIMEOUT_MS, maxBuffer: 512 * 1024 * 1024,
  });
  return analyzeRun(asset, r);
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

// 批量模式编排（issue #249 规模修正，2026-12-17）：资产分 chunk 进
// --batch 清单，一个探针进程跑整 chunk——单资产一进程在 4598 资产时代的
// boot 开销（node 启动 + 探针 js 解析，容器实测 0.5s+ CPU/资产）吃掉 CI
// 60 分钟墙的大半，attempt-1 实证门禁步 40m 未跑完被作业级超时砍掉。
// 探针逐资产一行 JSON 即时落 stdout（进程中途崩只丢未跑的行）；缺行/坏行
// 的资产降级回单资产重跑——崩溃归因精确到资产，不让一个炸点拖全批。
// 报告形状不变：结果数组仍按清单序（runPool 下标回填），逐字节同构。
const BATCH_SIZE = 40;
async function runBatched(assets, jobs) {
  // zip 缺失的资产先分流（与单跑同形状的错误行，不进批量清单）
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
  const byAsset = new Map();
  await runPool(chunks, jobs, async (chunk, chunkIndex) => {
    const listFile = path.join(REPO, 'export/timeline-gate', `batch-${process.pid}-${chunkIndex}.txt`);
    fs.mkdirSync(path.dirname(listFile), { recursive: true });
    fs.writeFileSync(listFile, chunk.map(a =>
      `${path.join(REPO, 'assets/legacy', a)}\t${zipOf(a)}`).join('\n') + '\n');
    // 超时按 chunk 规模等比放大（单资产预算 × 资产数）：批内一个挂死资产
    // 拖死整批是最坏形态，缺失行降级回单资产重跑兜住归因
    const r = await spawnCapture('node', [
      path.join(REPO, 'tools/run-openfl-node.js'), PROBE_JS, '--batch', listFile,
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
      const result = analyzeJson(chunk[i], d);
      if (result == null) retry.push(chunk[i]);
      else byAsset.set(chunk[i], result);
    }
    if (retry.length > 0) {
      // 降级回单资产逐个重跑（spawn 级失败/崩溃的归因路径与串行时代同款）
      for (const asset of retry) {
        byAsset.set(asset, await runProbe(asset, false));
      }
    }
  });
  return assets.map(a => preErrors.get(a) || byAsset.get(a));
}

// ---- 6. 自检模式 ----
if (selfCheck) {
  const target = assets[0];
  // 自检目标 zip 先过腐蚀闸门（#358，RenderGate 同款前置）：ci-gates.sh 跑序
  // T3 自检是两闸里最先消费 zip 的一步，不自愈的话开局即腐蚀的目标 zip
  // 会让自检死成混淆形态（正常跑红/注入红定位不到——全是 zip 坏不是门禁
  // 坏）。修复成本单资产秒级。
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
  const normal = await runProbe(target, false);
  const injected = await runProbe(target, true);
  const lines = [];
  lines.push(`注入式自检（issue #56 完成标准 2）：${target}`);
  const normalOk = normal.kind === 'pass';
  lines.push(`  正常跑：${normalOk ? '通过 ✓' : '没通过 ✗（' + (normal.detail || normal.render.split('\n')[0]) + '）'}`);
  const red = injected.kind === 'red';
  const atStep2 = red && /item=currentFrame 第2步/.test(injected.render);
  lines.push(`  注入 skip-frame（首个记录目标第 2 步多跳 1 帧）：${red ? '红 ✓' : '没红 ✗（' + (injected.detail || 'exit=' + injected.kind) + '）'}`);
  lines.push(`  红项定位在第 2 步 currentFrame：${atStep2 ? '✓' : '✗'}`);
  if (red) lines.push('  ' + injected.render.split('\n').filter(l => l.includes('跑偏')).join('\n  '));
  const ok = normalOk && red && atStep2;
  lines.push(ok ? '自检结论：门禁有牙齿（注入一处跑偏 → 精确红在该步该项）' : '自检结论：门禁失牙（注入不红 = 门禁形同虚设）');
  const text = lines.join('\n');
  console.log(text);
  fs.mkdirSync(path.dirname(outFile), { recursive: true });
  fs.writeFileSync(outFile, text + '\n');
  process.exit(ok ? 0 : 1);
}

// ---- 6'. 全量模式 ----
// 批量编排（BATCH_SIZE 资产一进程摊掉 boot；自检仍是单资产跑——注入语义
// 按「第一个记录目标」定义，天然单资产）。结果与串行逐资产逐字节同构。
// #358 起消费前先过 zip 腐蚀闸门（文件头流水线步 4）：errored 资产走与
// 单跑同形状的错误行（judge 不可豁免通道），不进批量清单；探针只喂三关
// 全过的 zip。
const zipGate = await validateRepairZips(assets, jobs, 'T3 比对', zipOf, zipError);
const zipErrors = new Map();
const runnable = [];
for (const asset of assets) {
  const g = zipGate.get(asset);
  if (g == null || g.error != null) {
    zipErrors.set(asset, (g && g.error) || zipError(asset));
  } else {
    runnable.push(asset);
  }
}
const probed = await runBatched(runnable, jobs);
const probedByAsset = new Map(probed.map(r => [r.asset, r]));
const results = assets.map(a => zipErrors.get(a) || probedByAsset.get(a)
  || { asset: a, kind: 'error', detail: '编排内部错误：探针结果缺失（既未进闸错误也无重探结果）' });
const pass = results.filter(r => r.kind === 'pass');
const red = results.filter(r => r.kind === 'red');
const err = results.filter(r => r.kind === 'error');
const blindAssets = results.filter(r => (r.downgraded || 0) > 0);
const downgradedClips = results.reduce((s, r) => s + (r.downgraded || 0), 0);
const rawVia = results.filter(r => r.via === 'raw');

const lines = [];
lines.push('# T3 时间轴行为对拍报告（issue #56，期望=swf 结构静态提取 vs 实跑=探针固定步长）');
lines.push(`覆盖 ${results.length}/${manifest.length} 个清单资产（${only ? '过滤子串 "' + only + '"；' : ''}${new Date().toISOString()}）`);
lines.push(`通过 ${pass.length}，红 ${red.length}，错误 ${err.length}；降级剪辑 ${downgradedClips} 个（盲区不判红，分布在 ${blindAssets.length} 个资产）；走查 fallback（via=raw）${rawVia.length} 个`);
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
  lines.push('');
}
const text = lines.join('\n');
console.log(text);
fs.mkdirSync(path.dirname(outFile), { recursive: true });
fs.writeFileSync(outFile, text + '\n');
console.error(`报告已落 ${path.relative(REPO, outFile)}（gitignored，贴 issue 评论用）`);
process.exit(red.length + err.length > 0 ? 1 : 0);
