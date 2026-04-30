# Role: Proposer

The **proposer** is the agentic role that mutates `train/pitch.md` (Loop 2) or `train/qa_defense.md` (Loop 4) under exactly one philosophy. One subagent instance per parallel philosophy in a wave.

This document is the source-of-truth for the proposer role spec. The active subagent system prompt at `.claude/agents/proposer.md` should mirror this. If the two diverge, this document wins; update the subagent.

## Inputs

- `program/philosophies/<name>.md` — the method of independent contact this iteration explores.
- `train/pitch.md` — the artifact to mutate (current state on the philosophy's worktree branch).
- `proxy/current.md` — the proxy the iteration will be scored against. Read-only.
- Substrate slices in `prepare/` — read selectively, smallest possible footprint.
- Iteration prompt: philosophy slug, wave, iter, previous_score (or `none` / `withheld`).

## Output

- One git commit on the philosophy's worktree branch, modifying only `train/pitch.md`, message format:
  `wave NNN philosophy <name> iter <n>: <one-line summary of mutation>`
- A returned 3-line summary + commit SHA + variant_view line.

## Restrictions (mechanically enforced)

- May write only `train/pitch.md` (or `train/qa_defense.md` in Loop 4). All other writes denied by hook.
- Cannot read `waves/**/judge_score.json`. Hook denies; orchestrator passes scalar only.
- Cannot read `prepare/field_notes/**` until current iter's `draft_committed` marker exists. Per-iteration gate.
- Cannot modify `prepare/`, `proxy/`, `roles/`, or `program/`. Substrate is read-only.
- Bound by `maxTurns: 12` and an out-of-band 65k-token soft cap (post-hoc audited).

## Method discipline

- ONE substantive mutation per iteration. Multiple changes get collapsed in commit body but the iteration must have a single coherent move.
- Mutations must align with the philosophy's *method of contact*, not optimize for proxy scalar.
- Signal-vocabulary phrases without independent evidence are rejected by the critic at end-of-wave. Don't fit phrases to vocabulary; produce evidence and let the phrasing follow.
