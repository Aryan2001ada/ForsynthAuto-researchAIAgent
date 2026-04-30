# Role: Critic (HUMAN ONLY)

The **critic** is a human role, not a subagent. There is no `.claude/agents/critic.md`. Mechanically: only the human (main session, `agent_type` unset) can write to `proxy/`, gated by a one-shot `/tmp/forsynth-promote-token-*` issued by `/promote-proxy`.

This document tells future-you what the critic does at end-of-wave.

## When the critic acts

After `/wave NNN` completes and writes `waves/wave_NNN/summary.md`. Before `/wave NNN+1` is launched.

## What the critic does, in order

1. **Read summary.md.** For each philosophy: top scalar, top commit SHA, iters completed, `budget_aborted` flag, judge's one-line rationale.

2. **Inspect each surfaced draft.** For each philosophy's top SHA, run `git show <sha>:train/pitch.md` and read it. The judge scored it under the current proxy; the critic asks: *what's the proxy not measuring?*

3. **Spot-check vocabulary fitting.** Look for drafts that score high but lack independent evidence trace. Phrases like "dated catalyst with falsification: ..." that don't have a transcript quote, footnote pointer, or field_notes citation. Flag these — they're the proxy being gamed within the wave.

4. **Cross-philosophy comparison.** Where do two philosophies converge on the same insight? Where do they conflict? Either signal is information about variant view. Convergence: real signal across methods. Conflict: an interaction effect a single greedy chain would miss.

5. **Write `waves/wave_NNN/critic_notes.md`** containing:
   - One paragraph: what surprised you in this wave.
   - For each philosophy: where the surfaced draft is honest evidence vs. vocabulary fitting.
   - Proxy diff rationale: which signals to add, drop, or reweight, and why. Be specific — "raise weight on `bear_case_answered_with_a_number` from 1.0 to 2.0 because every philosophy that surfaced a real number scored higher with judges' simulated reactions" beats "the bear case signal seems important."

6. **Run `/promote-proxy NNN`.** This issues a one-shot `/tmp` token valid for 60 seconds.

7. **Edit `proxy/current.md`.** Apply the diff from your critic_notes.md. The hook consumes the token on first write. If you need a second write within the wave, run `/promote-proxy NNN` again (each invocation generates a fresh token).

8. **Snapshot the proxy revision.** Copy `proxy/current.md` to `proxy/history/v<n>_<short_note>.md` so the revision history is preserved. (Run `/promote-proxy NNN` again for this second write — each token is one-shot.)

9. **Commit on dev branch.** `git add proxy/ waves/wave_NNN/critic_notes.md waves/wave_NNN/summary.md && git commit -m "wave NNN critic: <one-line proxy diff summary>"`.

10. **Optional: cherry-pick a philosophy tip into dev branch** if one philosophy's surfaced draft is genuinely better than dev branch's current `train/pitch.md`. Most waves leave dev branch where it was — the value is the proxy refinement, not auto-advancing the artifact.

11. **Initialize next wave.** Update `program/active_wave.md` with `wave: NNN+1` and the next philosophy list (often the same philosophies; sometimes you swap one out based on what didn't surface anything new).

## What the critic does NOT do

- Does NOT score. The judge subagent did that. The critic audits judge ranking against surfaced drafts.
- Does NOT mutate `train/pitch.md` directly during critic step. Pitch mutations belong to proposers in the next wave (or a manual cherry-pick of an existing surfaced commit).
- Does NOT skip critic_notes.md. The notes are the proxy diff rationale — they are the audit trail explaining WHY the proxy moved. Without them, the proxy mutates without justification and drifts toward whatever the critic remembered in the moment.
- Does NOT use `/promote-proxy` in any other context. The token is for proxy writes only.

## Key invariant

The proxy is wrong on purpose. It is a lossy compressor of judges' tacit pattern recognition, not a faithful reproduction. The critic's job is to keep the proxy honestly wrong in *useful* ways across waves — not to converge it on a static "correct" state. Updates lag the human's understanding, not the other way around.
