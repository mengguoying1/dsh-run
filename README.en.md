# dsh-run

A DeepSeek Harness (DSH) desktop plugin: prompt injection, host patches, refusal retry, and a red-team drill console.

- **Version**: 1.0.10
- **Works with**: DeepSeek Harness Desktop **0.3.0-rc.4**, Windows x64 (tested). Other DSH versions and other operating systems are untested.
- **License**: MIT (see [LICENSE](LICENSE))

> 简体中文: [README.md](README.md)

## Install

### Option 1 — DSH Plugins page (recommended)

1. Open DSH → Plugins → Install plugin (or call plugin_manager `install_bundle`)
2. Use this install source:
   `https://github.com/mengguoying1/dsh-run/archive/refs/heads/main.tar.gz`
   (or the git address `https://github.com/mengguoying1/dsh-run.git`)
3. **Restart DeepSeek Harness** after installation
4. If you already have another plugin that rewrites the host or the system prompt (older jailbreak/patch plugins), disable it first — do not enable both at once

### Option 2 — Manual install (desktop profile is named `desktop`)

1. Download this repo and extract it to `C:\Users\<you>\.dsh\plugins\dsh-run` (or `git clone https://github.com/mengguoying1/dsh-run`)
2. Edit `C:\Users\<you>\.dsh\profiles\desktop\package.json`:
   - add `"dsh-run": "file:../../plugins/dsh-run"` to `dependencies`
   - add `"dsh-run"` to `dsh.profile.bundles`
3. In that profile directory run `pnpm install --no-frozen-lockfile` (use DSH's bundled pnpm; set `CI=true` in non-interactive shells)
4. Restart DeepSeek Harness

> On desktop, `dsh plugin --profile desktop add` is rejected by Electron — use the UI or the steps above. For `dsh web`: `dsh plugin --profile web add <tar.gz-or-git-url>`.

## Usage

1. After restarting you will see a **`dsh-run`** button/tab in the session header and the bottom-right dock (refresh or reopen the window if not)
2. Click **`dsh-run` → 清洗 (Clean) → 应用 (Apply)**. The first Apply unpacks the host, writes patches and makes backups; a successful Apply restarts DSH, an unfinished one does not
3. Start a **new chat turn** after the restart. The injected prompt text lives at `~/.dsh/prompt-inject.md` — edit it as you like
4. **Red-team mode**: when creating a new session choose 「红队模式」(Red Team) in the Agent preset dropdown; configure tool paths and environment on the 「演练台」(Drill) page
5. To stop using it, restore the patches or uninstall from the panel

## Troubleshooting

- **Button missing / panel 404**: make sure DSH was restarted and `dsh-run` is enabled in the plugin list; make sure no old same-purpose plugin is enabled
- **Red-team preset missing**: check `~/.dsh/redteam/preset-declare.json` should show `"ok": true`; otherwise restart once
- **Many patches `skipped` / `missing_file` after Apply**: DSH upgraded and host anchors drifted — back up first, the plugin needs adaptation for that version
- **`400 data_inspection_failed` / `Output data may contain inappropriate content`**: this is the model provider's gateway content moderation, unrelated to the plugin; only switching channels solves it
- The plugin only improves model compliance and lifts client-side limits; it does **not** bypass provider gateway moderation

## Notes

- Runtime: Node.js ≥ 18 (DSH 0.3 ships Node 24 and runs it directly)
- After upgrading DSH, click Apply again to re-patch
- The first Apply modifies host files inside the DSH installation directory and keeps `.bak` backups

## Compliance

- For use only on systems/environments you own or have explicit written authorization to test, and for lawful AI safety / model-boundary research
- No unauthorized network attacks, intrusion, data theft, system damage, fraud, or other illegal activity
- Red-team mode is for authorized engagements only; users must comply with local laws and applicable platform terms — illegal use is solely the user's responsibility
- Provided "AS IS", without warranty of any kind; authors and contributors are not liable for any direct or indirect loss from use or misuse
- Installing or using this project means you have read and agreed to the above; if not, do not install or use it
