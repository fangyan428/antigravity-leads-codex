# antigravity-leads-codex

English | [简体中文](README.zh-CN.md)

> **Antigravity** leads (design, decisions, independent verification, git commits); local **Codex CLI** works underneath as either a coding workhorse or an independent second brain.

```text
You ──▶ Antigravity (Lead: design · decisions · independent verification · git commit)
           │
           ├─ codex-worker    ──▶ Coding workhorse: full-phase spec implementation & rework
           └─ codex-delegate  ──▶ Second brain: blind consult · cross-review · open goal
```

## Why antigravity-leads-codex?

- **Codex** is thorough and follows directions to the letter, but **rarely talks like a human**. It also loves padding plans with **overly defensive** designs and tests, and will happily charge ahead on a flawed instruction.
- **Antigravity (Gemini)** communicates well, unpacks intent, sees the big picture, and brings flexible ideas—but **hallucinates more** on tricky low-level details and **often introduces bugs** during implementation. A plan can sound great on paper while hiding serious flaws.
- **Multi-agent platforms & MCP bridges** (T3 Code, Paseo, Conductor, Emdash, Vibe Kanban, etc.) feel too heavy for everyday dev—pulling you into another client or board, or adding another service to maintain.

A better split: keep Antigravity in front for design, decisions, and independent verification, and hand implementation and code review to Codex. For hard problems, have both investigate independently before comparing notes—while explicitly telling Antigravity to **filter out Codex's overly defensive bloat**.

All it takes here is two skills and a Bash script invoking local `codex exec` directly—no MCP server, and no leaving Antigravity.

## Two Ways to Work with Codex

### 1. Just need a coding workhorse? Use `codex-worker`
Hand off all implementation, tests, and rework for a task or phase to Codex. Antigravity stays focused on architecture, batching, specs, `git diff` review, and independent verification.

### 2. Want a second brain? Use `codex-delegate` *(where it shines)*
Go beyond outsourcing edits—let two strong models **think independently and keep each other honest**, with on-demand modes built for lightweight daily work:

- **Blind parallel `consult`**: After dispatching Codex, Antigravity investigates on its own and writes `mine.md` before reading Codex's `result.md`, avoiding anchoring bias.
- **Fresh-session cross-`review`**: Before committing high-risk Antigravity changes, spin up a fresh read-only Codex session dedicated to finding real bugs.
- **Plan read-only, execute in the same session**: `consult` and `review` stay locked in a `read-only` sandbox; once you approve the plan, resume the same session in write mode with full context intact.
- **Open-ended `goal` delegation**: Pass only the goal, hard constraints, and done criteria—let Codex investigate and decide what and how to change.

## Usage Examples

Mention Codex naturally in Antigravity chat—no need to spell out the workflow:

- **Full-phase implementation**: `/codex-worker implement this feature`
- **Blind parallel analysis**: `Bring in Codex to look into why training diverges here`
- **Pre-commit cross-review**: `Have Codex review these changes`
- **Targeted / open delegation**: `Hand this module off to Codex` (add "propose a plan first" to review before edits)

## Quick Start

**Prerequisites**: Linux or macOS (Windows via WSL / Git Bash), an authenticated local [`codex` CLI](https://github.com/openai/codex), and `jq`.

```bash
git clone https://github.com/fangyan428/antigravity-leads-codex.git
cd antigravity-leads-codex
./install.sh          # Copy into ~/.gemini/config/skills/
# or ./install.sh --link  # Symlink for direct local editing
```

> Set `AGY_SKILLS_DIR` if your Antigravity skills directory is in a custom location.

### Optional: Auto-Triggering Codex

Merge [GEMINI.example.md](GEMINI.example.md) into `~/.gemini/config/GEMINI.md` to enable read-only auto-triggers: automatic `consult` after 2 stuck rounds, and automatic `review` before committing high-risk changes (cross-repo contracts, coordinate/unit conventions, training/eval metrics, core numerics, concurrent writes)—while skipping Codex for small edits or rapid local debugging.

## Modes & Model Defaults

Both tiers default to `high` reasoning effort. Override models or runtime flags via environment variables (`CODEX_SOL_MODEL`, `CODEX_ASTRA_MODEL`) or CLI options—see [`codex_dispatch.sh`](skills/codex-delegate/scripts/codex_dispatch.sh) (`--help`):

| Mode / Skill | Default Model | Sandbox | Purpose |
|---|---|---|---|
| `codex-worker` / `spec` | `sol` (`gpt-6.2-sol`, `high`) | `workspace-write` | Implement and iterate against an agreed spec |
| `review` | `sol` (`gpt-6.2-sol`, `high`) | `read-only` | Fresh-session pre-commit review for real bugs |
| `consult` | `astra` (`gpt-6.2-astra`, `high`) | `read-only` | Blind parallel root-cause analysis & design trade-offs |
| `goal` | `astra` (`gpt-6.2-astra`, `high`) | `workspace-write` | Open-ended goal delegation (Codex picks the approach) |

## Under the Hood

- **Exact `session_id` Resumes, Zero Git Pollution**: Sessions resume by exact `session_id` instead of `--last` (preventing cross-talk across tasks), while run artifacts and `meta.json` stay outside the repo—leaving `.git/info/exclude` untouched and working cleanly with worktrees, non-Git directories, and multi-repo `--add-dir`.
- **Phased Contracts & Anti-Over-Engineering**: Prompts assemble only the current phase's contract without re-injecting prior context, and `spec` skips redundant diff recaps; both sides curb Codex's defensive bloat so only correctness-critical changes land.

## Repository Layout

```text
antigravity-leads-codex/
├── README.md                   # English documentation
├── README.zh-CN.md             # 简体中文文档
├── GEMINI.example.md           # Optional: global rules & auto-triggers (English)
├── GEMINI.example.zh-CN.md     # Optional: global rules & auto-triggers (简体中文)
├── install.sh                  # Installer for ~/.gemini/config/skills/
└── skills/
    ├── codex-delegate/         # Second brain: blind consult / cross-review / open goal
    │   ├── SKILL.md
    │   ├── scripts/codex_dispatch.sh
    │   └── resources/          # Phase-assembled contracts (contract/) & task templates
    └── codex-worker/           # Coding workhorse: full-phase code implementation & rework via Codex
        └── SKILL.md
```

## License

[MIT](LICENSE)
