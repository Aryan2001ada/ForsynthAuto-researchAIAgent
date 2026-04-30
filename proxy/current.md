# proxy/current.md — NOT YET WRITTEN

The judge subagent reads this file at every iteration. Until it is populated, NO wave can launch (the /wave pre-flight check aborts).

To populate:
1. Human writes `proxy/v0.md` from the bootstrap passage.
2. `cp proxy/v0.md proxy/current.md`
3. Commit on the dev branch.

Subsequent revisions go through `/promote-proxy NNN` (which writes a one-shot `/tmp` token) followed by Edit/Write to this file. The PreToolUse hook denies any write to `proxy/**` without a valid, recent, wave-matching token. Snapshot each revision into `proxy/history/v<n>_<note>.md`.
