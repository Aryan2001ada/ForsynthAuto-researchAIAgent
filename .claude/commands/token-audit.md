---
description: Post-hoc per-iteration token usage audit for wave $ARGUMENTS. Reports any iteration that exceeded the per-iter budget cap.
argument-hint: "<wave_num>"
---

Audit token usage for wave $ARGUMENTS.

# What this command does

1. Read all `waves/wave_$ARGUMENTS/philosophies/*/iter_*/proposer_notes.md` and `*.usage.json` files (the orchestrator should have written usage metadata per iter during /wave).
2. Compare each iter's reported total_tokens to the per-iter cap:
   - Proposer iter cap: 65k tokens (50k input + 15k output)
   - Judge iter cap: 40k tokens
3. List any iter that exceeded its cap, with: philosophy, iter, role, actual_tokens, overage.
4. List any iter that hit `maxTurns` (proposer 12, judge 6) — these may have been truncated.
5. List any iter where `budget_aborted: true` was recorded in the wave summary.

# Output

Print a plain-text report to the user:

```
Wave $ARGUMENTS token audit
===========================

Total iterations: <n>
Iterations within budget: <n>
Iterations over budget: <n>

Over-budget iterations:
  - <philosophy>/iter_<n> [<role>]: <actual> tokens (cap <cap>, +<over>)
  - ...

maxTurns-truncated iterations:
  - <philosophy>/iter_<n> [<role>]: hit <cap> turns
  - ...

Budget-aborted philosophies:
  - <philosophy>: aborted at iter <n>
  - ...

Recommendation:
  <one paragraph: should the per-iter cap be raised, should N or K be reduced, was a particular philosophy unusually expensive>
```

# Notes

- Run after `/wave $ARGUMENTS` completes. Do not run mid-wave (the data isn't all written yet).
- If `*.usage.json` files are missing, that means /wave didn't capture metadata properly. Inspect /wave's orchestrator output for raw usage and re-record manually.
