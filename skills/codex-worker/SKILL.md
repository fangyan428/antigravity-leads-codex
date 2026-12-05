---
name: codex-worker
description: >-
  Delegate all code implementation and rework for a task or phase to the local Codex CLI,
  while Antigravity owns architecture, batching, specifications, diff review, and independent
  verification. Trigger when the user invokes /codex-worker or asks to hand off full coding
  execution to Codex. For standalone consult, review, goal, or targeted delegation, use
  codex-delegate instead.
---

# Codex Worker (Full-Phase Implementation)

For the designated task or phase, Codex writes all production and test code (including small fixes found during verification); Antigravity owns design, batching, specifications, diff review, independent verification, and delivery. Always respond to the user in the user's language.

Resolve `../codex-delegate/scripts/codex_dispatch.sh` relative to the directory containing this `SKILL.md`. Use the resulting absolute path for `DISPATCH` below.

1. **Design & batch**: Read relevant code and tests, then lock down interfaces, scope, and acceptance behavior. Split large tasks into serial, independently verifiable batches; pause other edits to the same repo while Codex is writing.
2. **Write the task spec**: Create `<Artifact Directory Path>/codex/<YYYYMMDD-HHMM>-<slug>/` (`RUN`) outside the repo and write `RUN/task.md` (for simple batches: Changes / Scope / Verification; for complex batches, follow [spec_template.md](../codex-delegate/resources/spec_template.md)). Write in the user's language so Codex reports in the same language.
3. **Dispatch execution** (`run_command` with `WaitMsBeforeAsync: 10000`, `NotificationTimeoutSeconds: 1800`; wait for background notification):
   - New batch: `DISPATCH start RUN --cd REPO_ROOT --mode spec` (defaults to **`sol/high`**; pass `--tier astra` for exceptionally complex implementation). If the next batch tightly depends on just-verified interfaces and the session is still clean (no multi-round rework), you may write the next batch's scope and verification to `RUN/next.md` and run `DISPATCH resume RUN RUN/next.md`.
   - From a settled `consult`: `DISPATCH resume RUN RUN/impl.md --execute spec --tier sol` to carry over exploration context.
4. **Independent verification & rework**: Follow the [Verification Checklist](../codex-delegate/SKILL.md#verification-checklist) to inspect `git status` / `git diff HEAD`, new files, and independently re-run checks.
   - If verification fails, write evidence and expected behavior to `RUN/feedback-N.md` and run `DISPATCH resume RUN RUN/feedback-N.md` (up to 3 rounds; if still failing, report blockers rather than silently rewriting code yourself).
   - If Codex reports `PARTIAL` or `BLOCKED`, verify the claim and revise the spec (escalate behavior/metric trade-offs to the user).
5. **Delivery**: Report deliverables per batch, independent verification results, rework rounds, and open items, then commit per project conventions (never commit out-of-repo `RUN` artifacts).
