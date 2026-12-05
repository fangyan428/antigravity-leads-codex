---
name: codex-delegate
description: >-
  Use the local Codex CLI for independent parallel thinking (consult), cross-review (review),
  open-ended goals (goal), full-lifecycle collaboration, or targeted delegation. Trigger when
  the user asks to involve Codex, sol, or astra in these workflows, or when GEMINI.md
  auto-trigger rules apply. For delegating all code implementation and rework of a task or
  phase to Codex, use codex-worker instead.
---

# Codex Collaboration (Antigravity-Led)

Division of roles: **Antigravity aligns user intent, sets boundaries, makes trade-off calls, runs independent verification, and owns commits; Codex handles independent analysis, review, or delegated implementation.** Separation of duties: the implementer is not the reviewer. Always respond to the user in the user's language.

Resolve `scripts/codex_dispatch.sh` relative to the directory containing this `SKILL.md`. Use the resulting absolute path for `DISPATCH` below.

## Model Defaults

Both tiers default to `high` reasoning effort (user preference overrides; configurable via `--tier` / `--model` / `--effort`):
- **`sol` (`gpt-6.2-sol`, `high`)**: default for `spec` and `review`.
- **`astra` (`gpt-6.2-astra`, `high`)**: default for `consult` and `goal`.

## Standard Dispatch

1. Create a run directory outside all participating Git repositories at `<Artifact Directory Path>/codex/<YYYYMMDD-HHMM>-<slug>/` (`RUN`), and write `RUN/task.md` (Codex cannot see this conversation—include background, hard constraints, and entry points; write in the user's language so Codex replies in the same language). The script attaches [contracts](resources/contract/) automatically.
2. Common commands (run `DISPATCH --help` for full options):
   ```bash
   DISPATCH start RUN [--cd DIR] [--mode consult|review|spec|goal] [--propose] [--tier sol|astra] [--search] [--fast]
   DISPATCH resume RUN [PROMPT_FILE] [--execute spec|goal] [--tier sol|astra]
   ```
3. Run via `run_command` (`WaitMsBeforeAsync: 10000`, `NotificationTimeoutSeconds: 1800`) and wait for background notification. Pause other edits to the same repo while a write task is running.
4. `consult`, `review`, and `--propose` stay read-only; pass `resume ... --execute spec|goal` explicitly to authorize writes. On rate-limit or quota errors, do not retry blindly—fall back to `sol` or take over yourself and inform the user.

## Four Modes (Invoke on Demand—No Forced Full Pipeline)

- **A. `consult` (blind parallel thinking, read-only, default `astra/high`)**
  1. Write `task.md` following [consult_template.md](resources/consult_template.md); **omit your own leaning or conclusion**.
  2. After dispatching, **do not sit idle**—investigate independently and write `RUN/mine.md` first; **read Codex's `result.md` only after finishing `mine.md`**.
  3. Compare notes: when aligned, check for shared unverified assumptions; on substantive disagreement, settle with evidence first, or run a read-only `resume` debate (up to 2 rounds). **Filter out Codex's defensive over-engineering when synthesizing a plan (see below).** For pure discussions, report and stop.
- **B. `review` (cross-review, read-only, default `sol/high`)**
  1. After you implement and self-test—and before committing—write `task.md` following [review_template.md](resources/review_template.md) and dispatch `--mode review` in a **fresh session**.
  2. Verify every finding: fix real bugs, filter out false positives and defensive bloat (mention briefly at delivery), and run at most 1 read-only `resume` round on disputed points.
- **C. `spec` / `goal` (delegated implementation: `spec` defaults to `sol/high`, `goal` defaults to `astra/high`)**
  - `spec` ([spec_template.md](resources/spec_template.md)) defines scope, requirements, and verification commands; `goal` ([goal_template.md](resources/goal_template.md)) specifies only the outcome, hard constraints, and completion signal.
  - When design/scope choices remain open or the user asks to see a plan first, add `--propose` for a read-only proposal, then run `resume ... --execute spec|goal` once approved (`PROMPT_FILE` may be omitted when approving as-is, e.g., `resume RUN --execute spec`); otherwise execute directly within settled scope.
  - Fix trivial issues yourself; for substantive issues, write evidence and expected behavior and `resume` for rework (up to 3 rounds, then take over or report blockers).
- **D. Full lifecycle (only for complex unsettled tasks)**: `align goal -> (if needed) consult -> decision gate (pause for user on API/metric/scope trade-offs or unresolved splits) -> implement (Codex or self; hand full-phase work to codex-worker) -> cross-review by the other party -> deliver`.

## Verification Checklist

1. Check `round-N/summary.txt` exit code and status to confirm the run stayed on track.
2. Inspect `git status`, `git diff HEAD`, and any new untracked files—watch for weakened tests, hardcoding, swallowed exceptions, unintended default changes, and unrelated refactors.
3. Re-run key verifications independently (run outside sandbox when local GPU/network is required per project rules).

## Anti-Over-Engineering & Delivery

- **Reject unnecessary defensive bloat by default**: In `consult` and `review`, Codex frequently proposes extra file locks, complex state machines, multi-layer fallback checks, speculative abstractions, or sprawling tests. **Do not adopt them by default**—keep only changes that affect actual correctness, data/eval metrics, or high-frequency pitfalls; ask yourself "will anything actually break if we drop this guard?"
- **Decisions & delivery**: Escalate user-visible behavior/API, data/eval metric, or ownership trade-offs before committing. Lead delivery with the conclusion, briefly summarize changes, disagreements/trade-offs, who wrote vs. reviewed, and independent verification results. Never commit out-of-repo `RUN` artifacts.
