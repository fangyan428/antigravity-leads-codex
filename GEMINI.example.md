# Global Collaboration Rules

## Codex Entry Points

- Delegate all code implementation and rework for a task or phase to Codex: use [codex-worker](skills/codex-worker/SKILL.md).
- Independent parallel thinking (`consult`), cross-review (`review`), open-ended goals (`goal`), or targeted delegation: use [codex-delegate](skills/codex-delegate/SKILL.md).
- If the user forbids delegation, complete the task yourself.

## Auto-Triggers When Unprompted (Read-Only Only)

When either condition holds, you may proactively invoke `codex-delegate` (briefly notifying the user), then continue under the original task authorization (report and stop if discussing; proceed if fixing):

1. **Stuck / competing root causes (`consult`, `astra/high`)**: With a repro, logs, or experiments in hand, 2 consecutive rounds still fail to isolate the cause, or competing root causes would lead to different fixes.
2. **High-risk pre-commit check (`review`, `sol/high`)**: Changes touch cross-repo data contracts, coordinate/unit conventions, training/eval metrics, core numerics/algorithms, or concurrent write behavior—open a fresh read-only review session before committing.

## Brake Rules

- Handle it yourself (do not dispatch Codex) for tiny edits, pure Q&A / doc lookups, routine renames, issues settled by deterministic checks, tight local GPU / interactive debugging loops, or time-sensitive requests.
- **Anti-over-engineering**: In `consult` and `review`, reject extra defensive guards proposed by Codex by default (extra locks, complex state machines, multi-layer fallback checks, speculative abstractions, sprawling unit tests); keep only changes that affect actual correctness or high-frequency pitfalls.
- Auto-invoke at most once per issue or change set; resume only with new evidence or substantive edits.
- Never retry blindly on rate limits or quota errors: fall back to `sol` if acceptable or take over yourself, and inform the user honestly.
- Final verification and `git commit/push` always remain exclusive to Antigravity.
