// [compat] 2026-12-30 — 宿主版本探测（对应 GitHub 上多家 0.4.0 适配后的工程化做法）
import fs from "node:fs";
import path from "node:path";

/** 当前 dsh-run 1.0.10 实测通过的 DSH 宿主版本。 */
export const VERIFIED_DSH_VERSIONS = ["0.3.0-rc.4"];

/** 从 @deepseek-ai 目录（.../resources/app/dsh/node_modules/@deepseek-ai）读上层 app 的 package.json 版本。 */
export function readHostVersionFromAiBase(aiBase) {
  if (!aiBase || typeof aiBase !== "string") return null;
  const candidates = [
    path.resolve(aiBase, "..", "..", "..", "package.json"),
    path.resolve(aiBase, "..", "..", "..", "..", "package.json"),
  ];
  for (const p of candidates) {
    try {
      const j = JSON.parse(fs.readFileSync(p, "utf8"));
      if (typeof j.version === "string" && j.version) return j.version;
    } catch { /* try next */ }
  }
  return null;
}

/** verified | untested | unknown */
export function hostVersionStatus(version) {
  if (!version) return "unknown";
  return VERIFIED_DSH_VERSIONS.includes(version) ? "verified" : "untested";
}
