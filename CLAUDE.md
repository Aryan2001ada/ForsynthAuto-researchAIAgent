# Forsyth Barr × UAIC Stock Pitch — Autoresearch System

This repository is an autoresearch system for the Forsyth Barr × UAIC Stock Pitch Competition (UoA, May 2026), modelled on Andrej Karpathy's autoresearch (github.com/karpathy/autoresearch). Read this file before doing anything in this repo.

## The frozen contract (from Karpathy, do not break)

1. **Single mutable artifact per iteration.** For Loop 2, that's `train/pitch.md`. For Loop 4, `train/qa_defense.md`.
2. **One mutation per iteration. Diffs reviewable.** Each proposer iteration produces exactly one git commit modifying the artifact, with a one-line summary in the commit message.
3. **Per-iteration budget is TOKENS, not wall-clock.** `maxTurns` cap on subagents is the primary mechanical limit. A 10-minute wall-clock ceiling is a runaway-loop safety net only.
4. **Git as memory.** Every iteration commits to its own per-philosophy branch on a worktree. Keep via leaving the commit; discard via `git reset HEAD~1`.
5. **Substrate (`prepare/`) is read-only.** The agent never modifies it. Hooks and settings deny rules enforce this.

## The departure from Karpathy

Karpathy's `val_bpb` is a closed-form true metric. Our judges' tacit pattern recognition cannot be reverse-engineered from outside, so the judge runs a **mutable proxy** (`proxy/current.md`) refined between waves by a human critic. The substrate and iteration contract are frozen; the proxy and the role topology above the contract are mutable.

## Roles (mechanically separated, never collapsed)

- **Proposer** (`.claude/agents/proposer.md`) — mutates `train/pitch.md` under one philosophy. One subagent instance per parallel philosophy in a wave.
- **Judge** (`.claude/agents/judge.md`) — runs `proxy/current.md` against `train/pitch.md`, outputs scalar + signal breakdown JSON. Never mutates the proxy.
- **Critic** — **HUMAN ROLE.** The human runs `/promote-proxy <wave_num>`, then edits `proxy/current.md` directly. Only role with authority to mutate the proxy. Mechanically enforced by PreToolUse hook + one-shot `/tmp` token.
- **Screener** (`.claude/agents/screener.md`) — Loop 1 only. One-shot. Surfaces 5–10 NZX candidates.

## Philosophies are METHODS OF INDEPENDENT CONTACT, not valuation styles

This is the most important conceptual point in the system. Read it twice.

A philosophy in `program/philosophies/<name>.md` names a *method of independent contact with the business that produces variant view*, NOT a valuation framework or style.

Right shape:
- `track_the_operating_metric_no_one_publishes`
- `read_the_footnote_everyone_skips`
- `find_the_management_language_that_shifted`
- `price_the_bear_case_with_a_number`
- `imagine_holding_the_position_six_months`

Wrong shape (do NOT propose these):
- `dcf_heavy`, `comps_first`, `growth_at_reasonable_price`, `value_with_catalyst`, `momentum_overlay`

The loop's job is to compress mechanical substrate (DCF, comps, deck assembly, formatting) so the human's hours go into work that produces variant view: transcripts, footnotes, operating-metric discovery, field contact. Philosophies name the contact methods; valuation flows from the contact, not the other way around.

## Proxy weights

`proxy/v0.md` is bootstrapped from a human-supplied passage that names SIGNALS but NOT WEIGHTS. v0 is **equal-weight (1.0) across all named signals.** The critic calibrates weights between waves via `/promote-proxy`. **Do not invent weights at scaffold time.**

## UAIC templates

The UAIC DCF.xlsx and Comps.xlsx in `prepare/templates/` are ONE OPTION in the substrate, not the spine. The proposer's default system prompt does NOT mention them. Only philosophy specs surface them when a philosophy explicitly wants them. Default mutation space stays open.

## Locked model + tools per session

- Lock model and tools at session start. Do not switch mid-session. The session_start hook records the model in `/tmp/forsynth-session-model.lock`.
- One chat session per wave. New session per wave to reset cache cleanly.
- Cache prefix: `prepare/` contents. Don't change `prepare/` files mid-wave.
- Note: Claude Code on subscription does not expose prompt-cache controls. The "lock prefix" guidance reduces in practice to: don't switch model mid-session, don't add tools mid-session, keep `prepare/` byte-stable across iterations.

## Branch and push rules

- Develop on branch `claude/autoresearch-stock-pitch-kSwOx`. Push only this branch. Never push to a different branch without explicit user permission.
- Per-philosophy wave branches are `wave-NNN/<philosophy>`, created via `isolation: "worktree"` on Agent invocations.
- Direct `git push` is denied for agent contexts in `.claude/settings.json`. Push happens at wave end via the orchestrator's scripted step or a manual human action.

## What you do NOT do

- Do not invent philosophies. The human provides them.
- Do not write `proxy/v0.md` until the human pastes the bootstrap passage.
- Do not let the agent modify the proxy. Only the human critic does, gated by the one-shot `/tmp/forsynth-promote-token-*` mechanism.
- Do not let the proposer read `prepare/field_notes/**` before producing a draft in the current iteration. Each iteration has its own gate; prior-iter `draft_committed` markers do not unlock.
- Do not let the proposer read `waves/**/judge_score.json`. Hook denies it. Orchestrator passes only the scalar to the next-iter prompt.
- Do not collapse proposer/judge/critic into one prompt. Separation is structural.
- Do not run philosophies sequentially. Parallel waves only (or the wave is too slow).
- Do not use the Anthropic API. Subscription only.
- Do not break the Karpathy contract.
- Do not lock to UAIC's DCF/Comps templates as the spine. Treat them as one option in the substrate.
- Do not infer the competition page (uaic.co.nz blocks scrapers); use the CONFIG section the human provided.

## Commands

- `/screen` — Loop 1 candidate screening (one-shot).
- `/wave <wave_num>` — Loop 2 wave orchestrator.
- `/qa-wave <wave_num>` — Loop 4 wave orchestrator (NOT YET IMPLEMENTED — stub returns error).
- `/promote-proxy <wave_num>` — Human-only critic write authorization. Writes one-shot `/tmp` token.
- `/surface <wave_num>` — Re-render `waves/wave_NNN/summary.md` from current iter artifacts.
- `/token-audit <wave_num>` — Post-hoc per-iteration token usage audit.

## Plan reference

The full plan is at `/root/.claude/plans/you-are-building-an-soft-clarke.md` (out of repo). Refer to it for the complete contract, risks, and verification steps.
