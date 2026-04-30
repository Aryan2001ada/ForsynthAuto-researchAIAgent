---
description: Human-only critic write authorization. Writes a one-shot /tmp token consumed by the PreToolUse hook on the next Edit/Write to proxy/**.
argument-hint: "<wave_num>"
---

Authorize a one-shot critic write to `proxy/**` for wave $ARGUMENTS.

# What this command does

Writes a token file at `/tmp/forsynth-promote-token-<uuid>` containing two lines:
- Line 1: `$ARGUMENTS` (the wave number)
- Line 2: ISO-8601 UTC timestamp (used by the hook for the 60-second freshness check)

The PreToolUse hook on the next Edit/Write to `proxy/**` consumes the token (deletes it on use), so this authorizes exactly ONE proxy write within the next 60 seconds.

# Pre-flight

1. Confirm current wave matches `$ARGUMENTS`:
   - Read `program/active_wave.md`. Confirm `wave: $ARGUMENTS` header is present.
   - If not, abort with: "Active wave is <other>, not $ARGUMENTS. Update program/active_wave.md first or pass the matching wave number."
2. Confirm `waves/wave_$ARGUMENTS/summary.md` exists. If not, abort: "Wave $ARGUMENTS has no summary.md. Run /surface $ARGUMENTS first, or finish /wave $ARGUMENTS."
3. Confirm `waves/wave_$ARGUMENTS/critic_notes.md` exists. If not, abort: "No critic_notes.md for wave $ARGUMENTS. Write critic notes describing your proxy diff rationale BEFORE promoting. The notes are the audit trail for this proxy revision."

# Token write

Generate a UUID (use `uuidgen` if available, else 8 random hex chars from `/dev/urandom`).

```bash
TOKEN_PATH=/tmp/forsynth-promote-token-$(uuidgen 2>/dev/null || head -c 16 /dev/urandom | xxd -p)
printf '%s\n%s\n' "$ARGUMENTS" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$TOKEN_PATH"
chmod 600 "$TOKEN_PATH"
```

Echo the token path to the user with explicit instructions:

> Token written: `<TOKEN_PATH>`
> Wave: $ARGUMENTS
> Validity: 60 seconds from now.
>
> You may now run ONE Edit or Write to proxy/** (e.g., `proxy/current.md`, or appending a new revision in `proxy/history/v<n>_<note>.md`). The hook will consume the token on first use.
>
> If you do not write within 60 seconds, run `/promote-proxy $ARGUMENTS` again.

# What this command does NOT do

- Does NOT edit `proxy/` itself. The human edits proxy files in their next message.
- Does NOT commit. Commit the proxy edit manually after writing.
- Cannot be invoked by an agent. Agents are denied read/write access to `/tmp/forsynth-promote-token-*` in settings.json. Only the human's main session can run this command.
