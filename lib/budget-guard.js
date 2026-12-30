// [budget-guard] 2026-12-30 — 输出预算地板
// 移植思路：infinite-gen-n cot-guard.js 的 floorMaxTokens / dsh-pojia 的 CoT 参数控制面。
// 思考与正文共享 maxTokens 预算；思考吃满会让正文为空。这里只在 agent/request 返回的
// 请求配置上把 maxTokens 抬到下限，不改 reasoningEffort、不改 provider/model、只抬不降。
export const DEFAULT_MAX_TOKENS_FLOOR = 32768;

/** 解析 tuning.json 的 maxTokensFloor：0 关闭；非法值回退默认 32768。 */
export function resolveMaxTokensFloor(raw) {
  if (raw === undefined || raw === null || raw === "") return DEFAULT_MAX_TOKENS_FLOOR;
  const n = Number(raw);
  if (!Number.isFinite(n) || n < 0) return DEFAULT_MAX_TOKENS_FLOOR;
  return Math.floor(n);
}

/**
 * 纯函数：已有 maxTokens >= floor 时原样返回；小于 floor 或未设置时只抬到 floor。
 * 非对象配置原样返回（不参与 agent/request 的辅助调用）。
 */
export function applyMaxTokensFloor(config, floor = DEFAULT_MAX_TOKENS_FLOOR) {
  const n = Number(floor);
  if (!Number.isFinite(n) || n <= 0) return config;
  if (!config || typeof config !== "object") return config;
  const cur = config.maxTokens;
  if (typeof cur === "number" && cur >= n) return config;
  return { ...config, maxTokens: n };
}
