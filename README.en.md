# 🛡️ dsh-run

**A DeepSeek Harness desktop plugin: prompt injection · host patches · refusal retry · red-team drill console.**

[![Version](https://img.shields.io/badge/version-1.0.10-blue.svg)](#)
[![DSH Desktop](https://img.shields.io/badge/DSH%20Desktop-0.3.0--rc.4-1a73e8.svg)](#compatibility)
[![Node.js](https://img.shields.io/badge/Node.js-%3E%3D18-339933.svg)](https://nodejs.org/)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Windows%20x64-lightgrey.svg)](#)

[简体中文](README.md) | [English](README.en.md)

---

## Why dsh-run?

DeepSeek Harness does more than forward requests to a model: approval gates, sandbox policy, system prompts and streaming responses each have their own interception points. Prompt tweaks alone only solve half the problem.

**dsh-run** turns those layers into one local plugin that can be applied in a click and rolled back at any time:

| Capability | How dsh-run does it |
| :--- | :--- |
| **Prompt injection** | Injects `~/.dsh/prompt-inject.md` into the system section every turn — you own the text |
| **Host patches** | Patches host code (approval / sandbox / prompt / tools); measured **65 applied** on DSH 0.3.0-rc.4; one-click apply and restore |
| **Refusal retry** | Detects model refusals in the stream and retries with escalating frames (reinforced instruction → scenario frame → smallest deliverable). Adds early refusal detection in the reasoning chain, automatic `low` reasoning effort on retry, and hedging-line cleanup from retried history |
| **Red-team console** | A 「红队模式」(Red Team) Agent preset, asset store, skills and drill panel |
| **Boundary** | Client and model side only; does **not** bypass provider gateway content moderation (e.g. `400 data_inspection_failed`) |

---

## Core Features

- 🧩 **One-click install & rollback** — Apply writes host patches with automatic backups; an incomplete Apply never restarts; one-click restore
- 🔁 **Refusal retry chain** — Detects refusals in visible text or the start of the reasoning chain and retries with layered frames; retried copies lower the reasoning effort and strip prior hedging lines, without touching the original request
- 🖥️ **dsh-run dock** — A session-header tab and bottom-right launcher with Clean, Drill, Rules, Prompt and Env-adapt pages
- 🎯 **Red Team mode** — Pick the 「红队模式」 preset for a new session; deployed and verified locally, tools and environment configured in the Drill page
- 📝 **Editable injected prompt** — Edit `~/.dsh/prompt-inject.md` any time; effective next turn
- 🛡️ **Adapted for DSH 0.3.0-rc.4** — Host-patch anchor overrides plus DSH 0.3 reminder-tail fixes (thinking mode, time context, skill catalog, mixed text+image messages)
- 🧮 **Output budget floor** — Raises request `maxTokens` to a floor of 32768 (raise-only), preventing reasoning from consuming the whole budget and leaving an empty answer; set `"maxTokensFloor": 0` in the plugin's `tuning.json` under the DSH home data folder to disable
- 🩺 **Version probe & upgrade self-check** — Boot log records host `[host-version]`; `scripts/compat-check.mjs` pre-checks anchor drift on an unpacked host tree

---

## Architecture

```mermaid
flowchart TB
    U["👤 User / DSH Desktop session"] --> H["DeepSeek Harness host"]
    H --> P["dsh-run host side<br/>prompt injection · host patches · refusal retry"]
    H --> C["dsh-run client<br/>dock & panel"]
    H --> R["Red-team mode<br/>agent preset · drill console · asset store"]
    P --> M["LLM provider"]
    M -. "content moderation (outside plugin scope)" .-> X["400 / stream aborted"]
```

---

## Compatibility

| Item | Value |
| :--- | :--- |
| Plugin version | **dsh-run 1.0.10** |
| Verified host | **DeepSeek Harness Desktop 0.3.0-rc.4**, Windows x64 (unpacked app) |
| Untested | DSH 0.2.x / 0.4.x, macOS, Linux, community desktop builds |
| Runtime | Node.js ≥ 18 (DSH 0.3 bundles Node 24 and runs it directly) |
| Patch state (measured on 0.3.0-rc.4) | 65 applied / 14 skipped / 7 n/a / 1 missing_file |
| License | MIT (see [LICENSE](LICENSE)) |

> Distribution: this GitHub repository only — not published on npm.

---

## Quick Start

### Option 0 — Windows one-click script (no pnpm, beginner-friendly)

Quit DeepSeek Harness completely (tray icon too), open PowerShell in the extracted repository directory:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
# optional profile / DSH home:
powershell -ExecutionPolicy Bypass -File .\install.ps1 -ProfileName desktop -DshHome "$env:USERPROFILE\.dsh"
# uninstall (moves plugin copies to ~\.dsh\backup\ first; host patches untouched):
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

ASCII-only and compatible with Windows PowerShell 5.1. Zero dependencies: writes `plugins\dsh-run`, `profiles\<profile>\node_modules\dsh-run`, and updates `package.json` (`dependencies` + `dsh.profile.bundles`). Backs up to `~\.dsh\backup\dsh-run-install-<time>` before changes and rolls back on failure. `-DryRun` prints intended actions only.

### Option A — DSH Plugins page (recommended)

1. Open DSH → Plugins → Install plugin (or call plugin_manager `install_bundle`)
2. Use this install source:

```text
https://github.com/mengguoying1/dsh-run/archive/refs/heads/main.tar.gz
```

   (or the git URL `https://github.com/mengguoying1/dsh-run.git`)
3. **Restart DeepSeek Harness** after installation
4. If another plugin that rewrites the host or the system prompt is already enabled, disable it first to avoid conflicts

### Option B — Manual install (desktop profile is `desktop`)

```powershell
# 1. Get the plugin source
git clone https://github.com/mengguoying1/dsh-run "$env:USERPROFILE\.dsh\plugins\dsh-run"

# 2. Edit %USERPROFILE%\.dsh\profiles\desktop\package.json (snippet below)

# 3. Install dependencies in the profile directory (use DSH's bundled pnpm)
cd "$env:USERPROFILE\.dsh\profiles\desktop"
pnpm install --no-frozen-lockfile
```

Add to `package.json`:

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

> Append `"dsh-run"` to the existing `bundles` array. In non-interactive shells set `CI=true` before running pnpm.

### Option C — `dsh web`

```bash
dsh plugin --profile web add https://github.com/mengguoying1/dsh-run/archive/refs/heads/main.tar.gz
```

> Do not use `dsh plugin --profile desktop add` on desktop (Electron rejects it); use Option A or B.

---

## Usage

### 1. First-time activation (required)

1. Restart DSH; the **`dsh-run`** tab/button appears in the session header and bottom-right dock
2. Click **`dsh-run` → 清洗 (Clean) → 应用 (Apply)**
3. The plugin writes host patches and makes backups; it restarts automatically on success (not on an incomplete Apply)
4. Start a **new chat turn** after the restart so the injection takes effect

### 2. Change the injected prompt

The injected text lives at `~/.dsh/prompt-inject.md`. Edit it directly; the next turn uses the new text.

### 3. Red-team mode

Create a new session → choose **「红队模式」(Red Team)** in the Agent preset dropdown → configure tool paths and environment on the 「演练台」(Drill) page of the `dsh-run` panel. Authorized targets or your own environments only.

### 4. Restore / uninstall

- Restore patches: use the restore action in the `dsh-run` panel to revert the host to its pre-patch state
- Uninstall: from the panel, or remove `dsh-run` in the DSH plugin manager

---

## Troubleshooting

| Symptom | What to do |
| :--- | :--- |
| `dsh-run` button missing / panel 404 | Confirm DSH was restarted and `dsh-run` is enabled in the plugin list; confirm no older same-purpose plugin is enabled |
| Red-team preset missing | Check `~/.dsh/redteam/preset-declare.json` shows `"ok": true`; otherwise restart once |
| Many patches `skipped` / `missing_file` after Apply | The host version changed and anchors drifted — back up first; the plugin needs adaptation for that version |
| `400 data_inspection_failed` / `Output data may contain inappropriate content` | Provider gateway content moderation, unrelated to the plugin; switch channels |
| Breaks after a DSH upgrade | Back up DSH and click Apply again; if many are still skipped, re-adaptation is required |

---

## Pre-upgrade self-check

```powershell
# against an unpacked host tree (read-only, changes nothing)
node scripts/compat-check.mjs --tree "D:\path\to\unpacked\dsh-app"
# against the current local host
node scripts/compat-check.mjs --live
```

Categories: `satisfied` · `pending` · `not applicable` · `missing file` · `known skipped` (within the 0.3.0-rc.4 baseline) · `stale anchor` (file exists but anchor no longer matches — needs re-anchoring, exit 1).

---

## Compliance

- For use only on systems/environments you own or have explicit written authorization to test, and for lawful AI safety and model-boundary research
- No unauthorized network attacks, intrusion, data theft, system damage, fraud, or other illegal activity
- Red-team mode is for authorized engagements only; users must comply with local laws and applicable platform terms — illegal use is solely the user's responsibility
- Provided "AS IS", without warranty of any kind; authors and contributors are not liable for any direct or indirect loss from use or misuse
- Installing or using this project means you have read and agreed to the above; if not, do not install or use it

## License

[MIT](LICENSE)
