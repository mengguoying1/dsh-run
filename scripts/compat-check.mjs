#!/usr/bin/env node
// [compat-check] 2026-12-30 — 对照「未打补丁的宿主解包树」预检补丁锚点，升级 DSH 前先跑这个。
// 用法:
//   node scripts/compat-check.mjs --tree <解包后的 DSH app 目录 或 @deepseek-ai 目录>
//   node scripts/compat-check.mjs --live
// 输出:  satisfied(satisfied/applied) · pending · not applicable(na/off) · missing file · stale anchor(unmatched/skipped)
// 有 stale anchor 时 exit 1；其余 exit 0。
import fs from "node:fs";
import path from "node:path";
import * as core from "../lib/core.js";
import { readHostVersionFromAiBase, hostVersionStatus, VERIFIED_DSH_VERSIONS } from "../lib/host-version.js";

const args = process.argv.slice(2);
let tree = null;
let live = false;
for (let i = 0; i < args.length; i += 1) {
  if (args[i] === "--tree") { tree = args[i + 1]; i += 1; }
  else if (args[i] === "--live") live = true;
  else if (args[i] === "--help" || args[i] === "-h") {
    console.log("Usage: node scripts/compat-check.mjs --tree <unpacked DSH tree | @deepseek-ai dir> | --live");
    process.exit(0);
  }
}

function existsDir(p) { try { return fs.statSync(p).isDirectory(); } catch { return false; } }

function resolveAiBaseFromTree(root) {
  const abs = path.resolve(root);
  const candidates = [
    path.join(abs, "dsh", "node_modules", "@deepseek-ai"),
    path.join(abs, "node_modules", "@deepseek-ai"),
    path.join(abs, "resources", "app", "dsh", "node_modules", "@deepseek-ai"),
  ];
  if (path.basename(abs) === "@deepseek-ai") candidates.unshift(abs);
  for (const c of candidates) if (existsDir(c)) return c;
  return null;
}

let aiBase = null;
if (live) aiBase = core.findAiBase();
else if (tree) aiBase = resolveAiBaseFromTree(tree);
else { console.error("Usage: node scripts/compat-check.mjs --tree <unpacked DSH tree | @deepseek-ai dir> | --live"); process.exit(2); }

if (!aiBase || !existsDir(aiBase)) { console.error("ERROR: @deepseek-ai directory not found. Pass --tree <unpacked app dir or @deepseek-ai dir>."); process.exit(2); }

// 0.3.0-rc.4 baseline: these 14 are known legacy/optional skips, not fresh anchor drift.
const BASELINE_SKIPPED_030RC4 = new Set([13, 14, 32, 35, 53, 56, 60, 62, 72, 77, 80, 87, 88, 91]);
const version = readHostVersionFromAiBase(aiBase);
const vstatus = hostVersionStatus(version);
const status = await core.patchStatus(aiBase, core.ALL_PATCHES);
const counts = { satisfied: 0, pending: 0, notApplicable: 0, missingFile: 0, knownSkipped: 0, staleAnchor: 0, other: 0 };
const stale = [];
const other = [];
for (const p of core.ALL_PATCHES) {
  const s = status[p.id] || "unknown";
  if (s === "applied" || s === "already") counts.satisfied += 1;
  else if (s === "pending") counts.pending += 1;
  else if (s === "na" || s === "off") counts.notApplicable += 1;
  else if (s === "missing_file") counts.missingFile += 1;
  else if (s === "unmatched" || s === "skipped") {
    if (version === "0.3.0-rc.4" && BASELINE_SKIPPED_030RC4.has(p.id)) counts.knownSkipped += 1;
    else { counts.staleAnchor += 1; stale.push({ id: p.id, name: p.name || "", status: s }); }
  }
  else { counts.other += 1; other.push({ id: p.id, name: p.name || "", status: s }); }
}

console.log(`Compat check: DSH ${version || "unknown"} (${vstatus}) · tree ${aiBase}`);
if (vstatus === "untested") console.log(`WARNING: host version ${version || "unknown"} is not in the verified list [${VERIFIED_DSH_VERSIONS.join(", ")}].`);
console.log(`${core.ALL_PATCHES.length} patches: satisfied ${counts.satisfied} · pending ${counts.pending} · not applicable ${counts.notApplicable} · missing file ${counts.missingFile}${version === "0.3.0-rc.4" ? " · known skipped(0.3 baseline) " + counts.knownSkipped : ""} · stale anchor ${counts.staleAnchor}${counts.other ? " · other " + counts.other : ""}`);
if (stale.length) {
  console.log("Stale anchors (need re-anchoring before applying on this host):");
  for (const s of stale) console.log(`  #${s.id} ${s.name} (${s.status})`);
}
if (other.length) {
  console.log("Other statuses:");
  for (const s of other) console.log(`  #${s.id} ${s.name} (${s.status})`);
}
process.exitCode = counts.staleAnchor > 0 ? 1 : 0;
