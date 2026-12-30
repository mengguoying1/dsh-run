# 🛡️ dsh-run

**DeepSeek Harness 桌面端破甲插件：提示词注入 · 宿主补丁 · 拒答重试 · 红队演练台。**

[![Version](https://img.shields.io/badge/version-1.0.10-blue.svg)](#)
[![DSH Desktop](https://img.shields.io/badge/DSH%20Desktop-0.3.0--rc.4-1a73e8.svg)](#兼容性)
[![Node.js](https://img.shields.io/badge/Node.js-%3E%3D18-339933.svg)](https://nodejs.org/)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Windows%20x64-lightgrey.svg)](#)

[简体中文](README.md) | [English](README.en.md)

---

## Why dsh-run?

DeepSeek Harness 不只是把请求转发给模型：审批门、沙箱策略、系统提示词、流式响应在宿主层各有拦截点，只改提示词往往只解决一半问题。

**dsh-run** 把这些环节做成一个可一键应用、可随时回滚的本地插件：

| 能力 | dsh-run 的做法 |
| :--- | :--- |
| **提示词注入** | 每轮把 `~/.dsh/prompt-inject.md` 注入系统段，正文由你掌控 |
| **宿主补丁** | 对宿主代码打补丁（审批/沙箱/提示词/工具），DSH 0.3.0-rc.4 实测 65 applied；一键应用、一键还原 |
| **拒答重试** | 流式拦截模型拒答并自动重试：加固指令 → 场景化框架 → 最小可交付组件；新增思考链早拒检测、重试自动降 `low` 思考档、历史免责句清洗 |
| **红队演练台** | 「红队模式」Agent 预设、资产库、技能与演练面板 |
| **边界** | 只作用于客户端与模型；**不绕过**模型服务商网关的内容审查（如 `400 data_inspection_failed`） |

---

## Core Features

- 🧩 **一条龙安装与回滚** — 面板「清洗 → 应用」写入宿主补丁并自动备份，失败/耗时不完整不会重启；可一键还原
- 🔁 **拒答重试链** — 检测到模型拒答（正文或思考链开头）自动重试，多种加固框架可叠加；重试副本自动降思考档、清洗历史免责/退让句，原请求不受影响
- 🖥️ **dsh-run 面板** — 会话顶部页签与右下角浮标入口：清洗、演练台、规则设定、提示词、环境适配
- 🎯 **红队模式** — 新建会话选择「红队模式」预设；自动部署到本机并校验，工具与环境在演练台配置
- 📝 **可编辑的注入正文** — 随时改 `~/.dsh/prompt-inject.md`，下一轮生效
- 🛡️ **适配 DSH 0.3.0-rc.4** — 宿主补丁锚点覆盖表 + DSH 0.3 提醒尾判定修复（思考模式、时间上下文、技能目录、文本+图片混合消息）
- 🧮 **输出预算地板** — 默认把请求的 `maxTokens` 下限抬到 32768（只抬不降），防止思考吃满预算导致空正文；在 DSH 主目录插件数据文件夹的 `tuning.json` 里写 `"maxTokensFloor": 0` 可关闭
- 🩺 **版本探测与升级自检** — 启动日志记录宿主 `[host-version]`；`scripts/compat-check.mjs` 可在解包树上预检锚点漂移

---

## Architecture

```mermaid
flowchart TB
    U["👤 用户 / DSH Desktop 会话"] --> H["DeepSeek Harness 宿主"]
    H --> P["dsh-run 宿主端<br/>提示词注入 · 宿主补丁 · 拒答重试"]
    H --> C["dsh-run 客户端<br/>dsh-run 页签与面板"]
    H --> R["红队模式<br/>Agent 预设 · 演练台 · 资产库"]
    P --> M["LLM 服务商"]
    M -. "内容审查（不在插件范围）" .-> X["400 / 流被终止"]
```

---

## 兼容性

| 项目 | 值 |
| :--- | :--- |
| 插件版本 | **dsh-run 1.0.10** |
| 已验证宿主 | **DeepSeek Harness Desktop 0.3.0-rc.4**，Windows x64（app 解包运行） |
| 未验证 | DSH 0.2.x / 0.4.x、macOS、Linux、社区桌面端 |
| 运行环境 | Node.js ≥ 18（DSH 0.3 自带 Node 24，可直接运行） |
| 补丁状态（0.3.0-rc.4 实测） | 65 applied / 14 skipped / 7 n/a / 1 missing_file |
| 许可 | MIT（见 [LICENSE](LICENSE)） |

> 发布渠道：仅本 GitHub 仓库，未发布到 npm。

---

## Quick Start

### 方式〇：Windows 一键脚本（无需 pnpm，推荐新手）

先完全退出 DeepSeek Harness（含托盘），在本仓库解压目录打开 PowerShell：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
# 指定 profile / DSH 目录：
powershell -ExecutionPolicy Bypass -File .\install.ps1 -ProfileName desktop -DshHome "$env:USERPROFILE\.dsh"
# 卸载（会先把插件副本移到 ~\.dsh\backup\ 备份，不改宿主补丁）：
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

脚本为纯 ASCII，兼容 Windows PowerShell 5.1；零依赖直接写入 `plugins\dsh-run`、`profiles\<profile>\node_modules\dsh-run` 并更新 `package.json`（`dependencies` + `dsh.profile.bundles`）；每步前备份到 `~\.dsh\backup\dsh-run-install-<时间>\`，失败自动回滚。加 `-DryRun` 只打印将执行的操作。

### 方式一：DSH 插件页安装（推荐）

1. 打开 DSH →「插件」→ 安装插件（或调用 plugin_manager 的 `install_bundle`）
2. 安装源填写：

```text
https://github.com/mengguoying1/dsh-run/archive/refs/heads/main.tar.gz
```

   （或 git 地址 `https://github.com/mengguoying1/dsh-run.git`）
3. 安装完成后**重启 DeepSeek Harness**
4. 如系统里已有其它会改宿主或改提示词的同类插件，请先停用，避免冲突

### 方式二：手动安装（桌面端 profile 为 `desktop`）

```powershell
# 1. 获取插件源码
git clone https://github.com/mengguoying1/dsh-run "$env:USERPROFILE\.dsh\plugins\dsh-run"

# 2. 编辑 %USERPROFILE%\.dsh\profiles\desktop\package.json（片段见下）

# 3. 在 profile 目录安装依赖（使用 DSH 自带 pnpm）
cd "$env:USERPROFILE\.dsh\profiles\desktop"
pnpm install --no-frozen-lockfile
```

`package.json` 需添加：

```json
{
  "dependencies": {
    "dsh-run": "file:../../plugins/dsh-run"
  },
  "dsh": {
    "profile": {
      "bundles": ["dsh-run"]
    }
  }
}
```

> `bundles` 只需在原有列表里追加 `"dsh-run"`。非交互环境运行 pnpm 可先设 `CI=true`。

### 方式三：`dsh web`

```bash
dsh plugin --profile web add https://github.com/mengguoying1/dsh-run/archive/refs/heads/main.tar.gz
```

> 桌面端不要使用 `dsh plugin --profile desktop add`（会被 Electron 拒绝），请用方式一或方式二。

---

## 使用

### 1. 首次激活（必做）

1. 重启 DSH，会话顶部与右下角出现 **`dsh-run`** 按钮/页签
2. 点击 **`dsh-run` → 清洗 → 应用**
3. 插件写入宿主补丁并备份；成功后自动重启（未完成不会重启）
4. 重启后**新开一轮对话**，注入生效

### 2. 修改注入提示词

注入正文位于 `~/.dsh/prompt-inject.md`，可直接编辑；下一轮对话即使用新正文。

### 3. 红队模式

新建会话 → Agent 预设下拉选择 **「红队模式」** → 在 `dsh-run` 面板的「演练台」页配置工具路径与环境。仅限已授权目标或自有环境。

### 4. 还原 / 卸载

- 还原补丁：在 `dsh-run` 面板执行还原，宿主恢复到打补丁前
- 卸载插件：面板卸载或在 DSH 插件管理器中移除 `dsh-run`

---

## 常见问题

| 现象 | 处理 |
| :--- | :--- |
| 看不到 `dsh-run` 按钮 / 面板 404 | 确认已重启、插件列表里 `dsh-run` 已启用；确认没有同时启用旧版同类插件 |
| 红队模式选不到 | 查看 `~/.dsh/redteam/preset-declare.json`，应为 `"ok": true`；否则重启一次 |
| 应用后大量补丁 `skipped` / `missing_file` | 宿主版本变化导致锚点漂移，先备份，待适配该版本后再应用 |
| `400 data_inspection_failed` / `Output data may contain inappropriate content` | 模型服务商网关的内容审查，与插件无关；需更换通道 |
| 升级 DSH 后失效 | 先备份 DSH，重新点「应用」；仍大量 skipped 则需重新适配 |

---

## 升级前自检

```powershell
# 针对解包后的新宿主目录（只读，不改任何文件）
node scripts/compat-check.mjs --tree "D:\path\to\unpacked\dsh-app"
# 针对当前本机宿主
node scripts/compat-check.mjs --live
```

输出分类：`satisfied`（已打/已满足）· `pending`（可打）· `not applicable`（不适用）· `missing file` · `known skipped`（0.3.0-rc.4 基线内）· `stale anchor`（文件在但锚点失效，需重锚，exit 1）。

---

## 合规声明

- 本项目仅用于**本人拥有或已获明确书面授权**的系统与环境，以及合法合规的 AI 安全研究与模型边界测试
- 禁止用于未授权的网络攻击、入侵、数据窃取、破坏计算机系统、诈骗或其他违法犯罪活动
- 红队模式仅限授权演练；使用者须自行遵守所在地法律法规及相关平台服务条款，违法后果由行为人自行承担
- 本项目按「现状」（AS IS）提供，不附带任何明示或暗示的担保；作者及贡献者不对使用或误用造成的任何直接、间接损失负责
- 安装或使用本项目即表示你已阅读并同意以上条款；如不同意，请勿安装或使用

## License

[MIT](LICENSE)
