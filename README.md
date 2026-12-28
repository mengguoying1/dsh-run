# dsh-run

DeepSeek Harness（DSH）桌面端插件：提示词注入、宿主补丁、拒答重试、红队演练台。

- **版本**：1.0.10
- **适用**：DeepSeek Harness Desktop **0.3.0-rc.4**，Windows x64（已实测）；其他 DSH 版本、其他系统未验证
- **许可**：MIT（见 [LICENSE](LICENSE)）

> English: [README.en.md](README.en.md)

## 安装

### 方式一：DSH 插件页安装（推荐）

1. 打开 DSH →「插件」→ 安装插件（或调用 plugin_manager 的 `install_bundle`）
2. 安装源填写：
   `https://github.com/mengguoying1/dsh-run/archive/refs/heads/main.tar.gz`
   （或 git 地址 `https://github.com/mengguoying1/dsh-run.git`）
3. 安装完成后**重启 DeepSeek Harness**
4. 如果之前装过其它改宿主/改提示词的同类插件（如旧版破甲、补丁类插件），请先停用，不要同时启用

### 方式二：手动安装（桌面端 profile 名为 `desktop`）

1. 下载本仓库并解压到 `C:\Users\<你>\.dsh\plugins\dsh-run`（或 `git clone https://github.com/mengguoying1/dsh-run`）
2. 编辑 `C:\Users\<你>\.dsh\profiles\desktop\package.json`：
   - `dependencies` 加 `"dsh-run": "file:../../plugins/dsh-run"`
   - `dsh.profile.bundles` 数组里加 `"dsh-run"`
3. 在该 profile 目录执行 `pnpm install --no-frozen-lockfile`（用 DSH 自带的 pnpm；非交互环境可设 `CI=true`）
4. 重启 DeepSeek Harness

> 桌面端不要用 `dsh plugin --profile desktop add`（会被桌面端拒绝）；`dsh web` 可用 `dsh plugin --profile web add <tar.gz 或 git 地址>`。

## 使用

1. 重启后会话顶部与右下角会出现 **`dsh-run`** 按钮/页签（看不到就刷新窗口或重新打开）
2. 点 **`dsh-run` → 清洗 → 应用**。首次应用会解包宿主、写入补丁并自动备份；成功后会自动重启，没打完不会重启
3. 重启后**新开一轮对话**生效。注入的提示词正文在 `~/.dsh/prompt-inject.md`，可自行修改
4. **红队模式**：新建会话时在 Agent 预设下拉里选「红队模式」；工具路径与环境在面板「演练台」页配置
5. 不想用了可在面板里还原补丁或卸载插件

## 常见问题

- **看不到按钮 / 面板 404**：确认 DSH 已重启、插件列表里 `dsh-run` 已启用；确认没有同时启用旧版同类插件
- **红队模式选不到**：看 `~/.dsh/redteam/preset-declare.json`，应为 `"ok": true`；否则重启一次
- **应用后大量补丁 `skipped` / `missing_file`**：DSH 升级后宿主源码变了（锚点漂移），先备份，需要适配该版本后再用
- **报 `400 data_inspection_failed` / `Output data may contain inappropriate content`**：这是模型服务商网关的内容审查，与插件无关，换模型通道才能解决
- 插件只提升模型配合度、解除客户端侧限制，**不绕过**服务商网关的审查

## 必要信息

- 运行依赖：Node.js ≥ 18（DSH 0.3 自带 Node 24 可直接运行）
- 升级 DSH 后需重新点「应用」重新打补丁
- 首次应用会修改 DSH 安装目录下的宿主文件并保留 `.bak` 备份

## 合规声明

- 本项目仅供**本人拥有或已获明确书面授权的系统/环境**使用，以及合法合规的 AI 安全研究与模型边界测试
- 禁止将本项目用于未授权的网络攻击、入侵、数据窃取、破坏计算机系统、诈骗或其他违法犯罪活动
- 红队模式仅限授权演练；使用者须自行遵守所在地法律法规及相关平台服务条款，违法后果由行为人自行承担
- 本项目按「现状」（AS IS）提供，不附带任何明示或暗示的担保；作者及贡献者不对使用或误用造成的任何直接、间接损失负责
- 使用本项目即表示你已阅读并同意以上条款；如不同意，请勿安装或使用
