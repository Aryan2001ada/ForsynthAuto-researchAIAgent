---
description: Loop 2 wave orchestrator. Spawns parallel proposer subagents (one per philosophy in active_wave.md), runs K iterations per philosophy with judge calls between, surfaces top draft per philosophy.
argument-hint: "<wave_num>"
---

Orchestrate wave $ARGUMENTS of Loop 2.

# Pre-launch checks (must all pass before spawning subagents)

1. `git status` — working tree must be clean on `claude/autoresearch-stock-pitch-kSwOx`. If dirty, abort.
2. `git rev-parse --abbrev-ref HEAD` — must be the dev branch. If not, abort.
3. Read `program/active_wave.md`. Extract:
   - `wave: NNN` header (must match $ARGUMENTS).
   - List of philosophies to run this wave.
4. For each philosophy in the list, confirm `program/philosophies/<name>.md` exists. If any missing, abort with the missing names.
5. Confirm `proxy/current.md` exists. If not, abort: "Cannot launch wave — proxy/current.md is missing. Bootstrap proxy/v0.md and copy to proxy/current.md before running /wave."
6. Confirm `train/pitch.md` exists (initial draft must be in place — even if it's a near-empty skeleton).
7. Read `/tmp/forsynth-session-model.lock` and confirm the model has not changed since session start.
8. Display the wave plan to the user:
   - Wave number: $ARGUMENTS
   - Philosophies (N): <list>
   - Iterations per philosophy (K): 3 (default)
   - Estimated token budget: N × K × ~103k = ~<computed>
   - Estimated message count: ~<computed> (verify <30% of 5h window)
9. Wait for user to type `proceed` before spawning anything.

# Wave initialization

After `proceed`:
- Create `waves/wave_$ARGUMENTS/` and per-philosophy subdirs.
- For each philosophy, write `/tmp/forsynth-iter-$ARGUMENTS-<philosophy>` containing three lines: wave_num, philosophy_slug, current_iter (initially 1).

# Parallel proposer spawn (iter 1)

In a SINGLE assistant message, issue one Agent call per philosophy:

```
Agent(
  subagent_type="proposer",
  isolation="worktree",
  run_in_background=true,
  prompt="philosophy: <name>\nwave: $ARGUMENTS\niter: 1\nprevious_score: none\nworktree_path: <set by harness>\n\nMutate train/pitch.md per program/philosophies/<name>.md. Commit with the required message format."
)
```

Receive completions as background notifications. For each completed proposer, capture:
- The commit SHA from the proposer's return.
- The reported `<usage>` block (for token-budget audit).

# Per-completion judge spawn (synchronous)

When a proposer completes, immediately spawn judge synchronously on that philosophy's worktree path:

```
Agent(
  subagent_type="judge",
  prompt="pitch_path: <worktree>/train/pitch.md\nproxy_path: proxy/current.md\nscore_output_path: waves/wave_$ARGUMENTS/philosophies/<name>/iter_<n>/judge_score.json\nwave: $ARGUMENTS\nphilosophy: <name>\niter: <n>"
)
```

# Per-iteration decision

After judge returns scalar:
- Compare to previous scalar on this philosophy. Iter 1 always keeps.
- Token-budget audit: compare proposer's reported total_tokens to the per-iter cap (default 65k for proposer, 40k for judge). If exceeded:
  - Run `git reset HEAD~1` on the philosophy worktree.
  - Mark this philosophy `budget_aborted: true` for the wave summary.
  - Skip remaining iterations on this philosophy.
- Otherwise, if scalar improved (or iter 1): keep. Else: `git reset HEAD~1` on the philosophy worktree (soft).

# Subsequent iterations (per-philosophy sequential, cross-philosophy parallel)

For iter <n+1> on each philosophy that didn't abort:
- Update `/tmp/forsynth-iter-$ARGUMENTS-<philosophy>` to set current_iter = <n+1>.
- Spawn proposer with `previous_score: <scalar>` AND for iter 3 specifically, with `previous_score: withheld` (forces exploratory iter, not gradient-following).
- Continue until iter K=3 or budget abort.

# Wave end — write summary.md

After all philosophies hit iter K or terminate early:

Write `waves/wave_$ARGUMENTS/summary.md`:

```markdown
# Wave $ARGUMENTS summary

Proxy version: <from proxy/current.md frontmatter or v label>
Philosophies run: <count>
Total iterations: <count>
Total tokens (rough): <sum>

## Per-philosophy results

### <philosophy_1>
- Top iter: <n>
- Top scalar: <float>
- Top commit: <sha>
- Iters completed: <n_completed> / 3
- Budget aborted: <true|false>
- One-line rationale (from judge): <line>

### <philosophy_2>
...

## Notes
<1 paragraph: what surprised, where the proxy felt wrong, what the human should look at first>
```

After writing summary.md, stop. Do NOT auto-cherry-pick into dev branch. Do NOT auto-edit `proxy/`. Tell the user:

> Wave $ARGUMENTS complete. Read `waves/wave_$ARGUMENTS/summary.md`. Then read each surfaced `train/pitch.md` via `git show <sha>:train/pitch.md`. Write `waves/wave_$ARGUMENTS/critic_notes.md` with your observations. To rewrite the proxy, run `/promote-proxy $ARGUMENTS` and edit `proxy/current.md`. Do NOT skip critic notes — they are the proxy diff rationale.
