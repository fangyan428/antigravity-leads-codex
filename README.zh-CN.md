# antigravity-leads-codex

[English](README.md) | 简体中文

> 让 **Antigravity** 当主控大脑（设计 / 拍板 / 独立验收 / 提交），本地 **Codex CLI** 既可以当纯苦力，也可以当独立的第二大脑。

```text
你 ──▶ Antigravity（主控：设计 · 拍板 · 独立验收 · git commit）
          │
          ├─ codex-worker    ──▶ 纯苦力：整阶段按规格实现与返工
          └─ codex-delegate  ──▶ 第二大脑：盲评 consult · 反向 review · 开放 goal
```

## 为什么用 antigravity-leads-codex？

- **Codex** 执行力强，指哪打哪，做事严谨，但**不说人话**；写方案爱塞一堆**过度防御**的设计和测试，也容易照着你的错误指令直接干。
- **Antigravity（Gemini）** 沟通顺畅、擅长拆解意图和把控全局，思路灵活有启发，但碰到复杂底层细节时**幻觉偏高**，动手时经常**出 bug**；有时候方案吹得很漂亮，细看却有严重错误。
- **多 Agent 编排平台与 MCP 方案**（如 T3 Code、Paseo、Conductor、Emdash、Vibe Kanban 等）对日常轻量开发来说都偏重——要么得切到新的客户端或看板，要么要多维护一层服务。

真正舒服的工作流：让 Antigravity 面向你做设计、拍板和独立验收，把代码执行和 review 交给 Codex；难题让两边各自排查再讨论——同时明确要求 Antigravity **过滤掉 Codex 的过度防御建议**。

所以这里只用两个 `SKILL.md` 加一个 Bash 脚本直接调用本地 `codex exec`——不用装 MCP，也不用离开 Antigravity。

## 两种用法

### 1. 只把 Codex 当苦力？直接用 `codex-worker`
把整个任务或阶段的业务代码、测试与返工全部交给 Codex；Antigravity 只管架构设计、拆批、写规格、审 diff 和独立验收。

### 2. 想把 Codex 当“第二大脑”？用 `codex-delegate`（核心优势）
不止于外包写代码，而是让两个强模型**独立思考、互相把关**——每个模式都能按需单点调用，符合日常轻量化开发需求：

- **盲评并行 `consult`**：Antigravity 派发 Codex 后先独立调研、写完 `mine.md`，再对照 Codex 的 `result.md`，避免互相影响。
- **新会话反向 `review`**：Antigravity 改完高风险代码提交前，新开只读会话让 Codex 专找 bug。
- **先只读看方案，拍板后同会话开工**：`consult`、`review` 都是锁在 `read-only` 沙盒；确认方案后，再带着上下文切到 write 模式开工。
- **开放目标 `goal` 委派**：只给目标、硬约束和完成信号，具体改哪、怎么改交给 Codex 调研决定。

## 日常用法示例

在 Antigravity 对话中直接自然语言说一句即可，无需复述流程或分工：

- **整阶段实现**：`/codex-worker 实现这个功能`
- **盲评并行讨论**：`叫 Codex 一起看看这个训练为什么会崩`
- **提交前交叉审查**：`让 Codex review 这版改动`
- **局部 / 开放委派**：`这个模块交给 Codex 改`（想先看方案可补一句“先出方案”）

## 快速开始

**前置依赖**：Linux / macOS（Windows 暂需通过 WSL 或 Git Bash 运行）、本地已登录的 [`codex` CLI](https://github.com/openai/codex) 与 `jq`。

```bash
git clone https://github.com/fangyan428/antigravity-leads-codex.git
cd antigravity-leads-codex
./install.sh          # 复制安装到 ~/.gemini/config/skills/
# 或 ./install.sh --link  # 软链安装，便于本地直接修改
```

> 如需安装到自定义目录，可通过环境变量 `AGY_SKILLS_DIR` 指定。

### 可选：自动触发 Codex

将 [GEMINI.example.zh-CN.md](GEMINI.example.zh-CN.md)（英文版见 [GEMINI.example.md](GEMINI.example.md)）合并到 `~/.gemini/config/GEMINI.md`，可启用只读自动触发——连续 2 轮卡壳自动 `consult`、高风险改动（跨仓数据契约、坐标/单位约定、训练/评估口径、核心数值、并发写入）提交前自动 `review`——小改或紧急本地调试不乱派 Codex。

## 模式与默认模型

两档默认均为 `high` 推理，模型和运行参数均可通过环境变量（如 `CODEX_SOL_MODEL` / `CODEX_ASTRA_MODEL`）或脚本参数覆盖，详见 [`codex_dispatch.sh`](skills/codex-delegate/scripts/codex_dispatch.sh)（`--help`）：

| 模式 / Skill | 默认模型 | 权限 | 用途 |
|---|---|---|---|
| `codex-worker` / `spec` | `sol` (`gpt-6.2-sol`, `high`) | `workspace-write` | 方案已定，codex执行与返工 |
| `review` | `sol` (`gpt-6.2-sol`, `high`) | `read-only` | 提交前新开会话交叉审查，专找实际bug |
| `consult` | `astra` (`gpt-6.2-astra`, `high`) | `read-only` | 难题根因分析、方案并行思考 |
| `goal` | `astra` (`gpt-6.2-astra`, `high`) | `workspace-write` | 开放目标委派（具体做法由 Codex 决定） |

## 机制细节

- **按 `session_id` 精准续跑，不碰 Git**：每次任务单与 `meta.json` 全落在仓库外，按精确 `session_id` 续跑（不用 `--last`，避免多任务串会话），也不改 `.git/info/exclude`，天然兼容 worktree、非 Git 目录与跨仓 `--add-dir`。
- **分阶段契约 + 双端防过度设计**：契约按当前阶段拼装、不反复注入上下文，`spec` 不复述 diff；两端一起压制 Codex 偏爱的过度防御，只参考实际影响正确性的改动。

## 目录结构

```text
antigravity-leads-codex/
├── README.md                   # English documentation
├── README.zh-CN.md             # 简体中文文档
├── GEMINI.example.md           # 可选：全局协作规则与自动触发（English）
├── GEMINI.example.zh-CN.md     # 可选：全局协作规则与自动触发（简体中文）
├── install.sh                  # 一键安装到 ~/.gemini/config/skills/
└── skills/
    ├── codex-delegate/         # 第二大脑：盲评 consult / 反向 review / 开放 goal
    │   ├── SKILL.md
    │   ├── scripts/codex_dispatch.sh
    │   └── resources/          # 分阶段拼装契约（contract/）与任务模板
    └── codex-worker/           # 纯苦力：整阶段代码实现与返工全交 Codex
        └── SKILL.md
```

## License

[MIT](LICENSE)
