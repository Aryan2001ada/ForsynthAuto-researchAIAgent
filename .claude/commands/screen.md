---
description: Loop 1 candidate screening — surfaces 5–10 NZX candidates against the competition's mechanical criteria. One-shot.
argument-hint: "[optional overrides, e.g., 'liquidity_floor=NZD200k']"
---

Run Loop 1 candidate screening.

Pre-flight checks (do these before invoking the screener):
1. Confirm `prepare/_screening/nzx_universe.md` exists. If not, abort with: "ERROR: prepare/_screening/nzx_universe.md is missing. Pre-populate the static NZX listings file before running /screen."
2. Confirm working tree clean and current branch is `claude/autoresearch-stock-pitch-kSwOx`.

Then invoke the screener subagent:

```
Agent(
  subagent_type="screener",
  prompt="Run Loop 1 candidate screening per .claude/agents/screener.md. Apply default criteria from CLAUDE.md / CONFIG unless overridden by: $ARGUMENTS. Output: prepare/_screening/screen_<today>.md with 5–10 NZX candidates."
)
```

After screener returns:
- Read `prepare/_screening/screen_<today>.md` to confirm it was written.
- Display the candidate list to the user.
- Prompt the user: "Pick a ticker. Then populate substrate (`prepare/fundamentals/<ticker>.md`, transcripts, filings, comps) before running `/wave 1`. The screener does NOT populate per-ticker substrate."

Do NOT auto-populate substrate. Do NOT auto-launch a wave.
