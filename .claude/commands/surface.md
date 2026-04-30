---
description: Re-render waves/wave_NNN/summary.md from current per-iteration artifacts. Idempotent — safe to run multiple times.
argument-hint: "<wave_num>"
---

Surface the top draft per philosophy for wave $ARGUMENTS.

# What this command does

1. Read all `waves/wave_$ARGUMENTS/philosophies/*/iter_*/judge_score.json` files (untracked, gitignored).
2. For each philosophy, find the iteration with the highest scalar (excluding `budget_aborted: true` philosophies).
3. For each philosophy, read its current HEAD on its worktree branch (`wave-$ARGUMENTS/<philosophy>`) to get the surfaced commit SHA.
4. Write `waves/wave_$ARGUMENTS/summary.md` per the format in `/wave`.

# Pre-flight

1. Confirm `waves/wave_$ARGUMENTS/` exists. If not, abort: "Wave $ARGUMENTS not found."
2. Confirm at least one judge_score.json exists. If not, abort: "No iterations completed for wave $ARGUMENTS."

# Output

Write `waves/wave_$ARGUMENTS/summary.md` and tell the user:

> Surface complete. Read `waves/wave_$ARGUMENTS/summary.md`. To inspect a surfaced draft: `git show <sha>:train/pitch.md`. To rewrite the proxy: write `critic_notes.md` then run `/promote-proxy $ARGUMENTS`.

# Notes

- summary.md IS committed to git (it's the archival narrative). Per-iteration artifacts under `waves/wave_*/philosophies/` are gitignored.
- Idempotent: running /surface multiple times overwrites summary.md without losing data, since the source of truth is the judge_score.json files and the worktree branch tips.
