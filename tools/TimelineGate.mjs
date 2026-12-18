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
//   4. node tools/run-openfl-node.js <探针> <swf> <zip>，stdout 末行 = 单行 JSON
//      （探针已把库侧日志拦进 JSON 的 scriptLog）；
//   5. 聚合：通过/红/错误、降级（盲区）剪辑与资产数、via=raw（走查 fallback）数，
//      大报告打到 stdout 并落 export/timeline-gate/report.txt（贴 issue 评论用，
//      不提交）。
//
// 退出码：0 全通过；1 有红或有错；2 基建坏（haxe 编译失败 / lib zip 整体缺失）。

import { execFileSync, spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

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

// ---- 4. 跑探针 ----
// spawnSync → 异步 spawn 的等价物（并发池的底座，RenderGate 同款，
// 2026-12-17 #249）：返回 spawnSync 同款形状 {status, stdout, stderr, error}，
// 下游解析逻辑逐字不变。timeout/maxBuffer 手实现：node 20 的 spawn 超时只杀
// 进程不发 error 事件（实验实测 close(null, SIGTERM)），不额外标记的话超时
// 会被误读成「探针正常退出但 stdout 不是 JSON」；maxBuffer 同理。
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
// 与 items 同序（聚合按原始下标回填——并发只改墙钟不改报告内容）。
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

// ---- 5. 自检模式 ----
if (selfCheck) {
  const target = assets[0];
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

// ---- 5'. 全量模式 ----
// 批量编排（BATCH_SIZE 资产一进程摊掉 boot；自检仍是单资产跑——注入语义
// 按「第一个记录目标」定义，天然单资产）。结果与串行逐资产逐字节同构。
const results = await runBatched(assets, jobs);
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
