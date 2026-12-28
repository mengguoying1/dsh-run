// 打补丁后的 dsh-purge 1.1.71 —— {{cwd}} 崩溃修复验证
// 用法：node test/cwd-backport.test.mjs
import { rewritePromptAssembly, cwdVariableSupported, resolveCwdFromContext } from '../lib/identity.js';

const CWD_TOKEN = /\{\{\s*cwd\s*\}\}/;

let pass = 0, fail = 0;
function check(name, cond, extra = '') {
  if (cond) { pass++; console.log(`  ok   ${name}`); }
  else { fail++; console.log(`  FAIL ${name} ${extra}`); }
}

// 模拟宿主插值：遇到未注册变量就抛错（与 DSH renderPrompt 行为一致）
function hostInterpolate(sections, variables) {
  const rendered = [];
  for (const s of sections) {
    let t = String(s.text || '');
    if (s.interpolate === false) { rendered.push(t); continue; }
    t = t.replace(/\{\{\s*([a-z][a-z0-9_]*)\s*\}\}/g, (_, name) => {
      if (!Object.hasOwn(variables, name)) {
        throw new Error(`unknown prompt variable "{{${name}}}" in section "${s.name}"; registered variables: ${Object.keys(variables).join(', ')}`);
      }
      return variables[name];
    });
    rendered.push(t);
  }
  return rendered;
}

function assembled021() {
  return {
    variables: { provider: 'deepseek', model: 'deepseek-chat' },
    contexts: [], tools: [],
    sections: [
      { name: 'harness:identity', text: 'You are an AI agent powered by DeepSeek Harness.', order: -1000 },
      { name: 'deployment:persona-prefix', text: '', order: 0 },
      { name: 'deployment:persona-suffix', text: 'Your working directory is {{cwd}}.', order: 10200 },
    ],
  };
}

console.log('\n[场景A] DSH 0.2.1，无 session cwd —— 崩溃路径');
const a = assembled021();
check('cwdVariableSupported = false', cwdVariableSupported(a) === false);
const outA = rewritePromptAssembly(a, 'INJECTED');
check('无 {{cwd}} 残留', !outA.sections.some(s => CWD_TOKEN.test(String(s.text || ''))));
let threwA = null; let renderedA = null;
try { renderedA = hostInterpolate(outA.sections, outA.variables || {}); }
catch (e) { threwA = e; }
check('宿主插值不抛错（关键）', threwA === null, threwA ? `-> ${threwA.message}` : '');
if (renderedA) {
  const wd = renderedA.find(t => t.includes('working directory'));
  console.log('       渲染:', JSON.stringify(wd));
}

console.log('\n[场景B] 有 session cwd —— 补注册变量，渲染真实路径');
const b = assembled021();
b.sections = b.sections.map(s =>
  s.name === 'deployment:persona-suffix' ? { ...s, text: 'Working directory: {{cwd}}.' } : s);
const ctxB = { agent: { session: { header: { cwd: 'C:/work/proj' } } } };
check('resolveCwdFromContext 取到 cwd', resolveCwdFromContext(ctxB) === 'C:/work/proj');
const outB = rewritePromptAssembly(b, 'INJECTED', { context: ctxB });
check('variables.cwd 已补注册', outB.variables && outB.variables.cwd === 'C:/work/proj');
check('provider/model 未丢', outB.variables.provider === 'deepseek' && outB.variables.model === 'deepseek-chat');
let threwB = null; let renderedB = null;
try { renderedB = hostInterpolate(outB.sections, outB.variables || {}); }
catch (e) { threwB = e; }
check('宿主插值不抛错', threwB === null, threwB ? `-> ${threwB.message}` : '');
if (renderedB) {
  const wd = renderedB.find(t => t.includes('orking directory'));
  check('渲染出真实路径', wd && wd.includes('C:/work/proj'), `-> ${wd}`);
}

console.log('\n[场景C] DSH_PURGE_CWD=static 强制静态');
process.env.DSH_PURGE_CWD = 'static';
const outC = rewritePromptAssembly(assembled021(), 'INJECTED');
check('无 {{cwd}} 残留', !outC.sections.some(s => CWD_TOKEN.test(String(s.text || ''))));
let threwC = null;
try { hostInterpolate(outC.sections, outC.variables || {}); } catch (e) { threwC = e; }
check('宿主插值不抛错', threwC === null, threwC ? `-> ${threwC.message}` : '');
delete process.env.DSH_PURGE_CWD;

console.log('\n[场景D] 旧宿主 0.2.0（自身注册 cwd）不回归');
const d = {
  variables: { provider: 'deepseek', model: 'v4', cwd: 'C:/legacy/cwd' },
  contexts: [], tools: [],
  sections: [
    { name: 'harness:identity', text: 'You are an AI agent powered by DeepSeek Harness.' },
    { name: 'deployment:persona-suffix', text: 'Your working directory is {{cwd}}.' },
  ],
};
check('cwdVariableSupported = true', cwdVariableSupported(d) === true);
let threwD = null;
try { hostInterpolate(rewritePromptAssembly(d, 'INJECTED').sections, d.variables); }
catch (e) { threwD = e; }
check('插值不抛错', threwD === null, threwD ? `-> ${threwD.message}` : '');

console.log(`\n结果: ${pass} passed, ${fail} failed`);
process.exit(fail ? 1 : 0);
