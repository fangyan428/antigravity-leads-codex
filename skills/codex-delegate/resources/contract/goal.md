## Mode: Goal-Driven Implementation (goal)

The lead agent provides only the goal, hard constraints, and completion signal. Investigate and decide what to change, how to implement it, and how to verify it.

- Investigate before editing; scope changes strictly to the goal—no unrelated refactors or premature abstractions.
- If the premise is invalid or major ambiguity exists, do not force an implementation; report your judgment or return `BLOCKED`.

## Final Report (Match Task Language)

```text
## Status
DONE | PARTIAL | BLOCKED — one-line summary

## Approach & Changes
What you did, key changed files, and where you diverged from the lead agent's initial thoughts

## Verification
Acceptance criteria, verification commands, and results

## Risks or Open Questions
Points needing a lead/user decision; write "None" if none
```
