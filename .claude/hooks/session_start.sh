#!/usr/bin/env bash
# Forsyth autoresearch — SessionStart hook
#
# 1. Verifies the active git branch is the development branch.
# 2. Records the active model in /tmp/forsynth-session-model.lock so the human
#    can audit mid-session model switches.
#
# Non-blocking warnings only (stderr); does not deny the session start.

set -u

REPO_ROOT="${CLAUDE_PROJECT_DIR:-$(pwd)}"
EXPECTED_BRANCH="claude/autoresearch-stock-pitch-kSwOx"

cd "$REPO_ROOT" || exit 0

if command -v git >/dev/null 2>&1; then
  CURRENT_BRANCH="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
  if [[ -n "$CURRENT_BRANCH" && "$CURRENT_BRANCH" != "$EXPECTED_BRANCH" ]]; then
    printf 'session_start.sh: WARN: branch=%s, expected=%s\n' \
      "$CURRENT_BRANCH" "$EXPECTED_BRANCH" >&2
  fi
fi

# Record model from stdin (SessionStart hook receives JSON with session info).
INPUT="$(cat 2>/dev/null || true)"
if command -v jq >/dev/null 2>&1 && [[ -n "$INPUT" ]]; then
  MODEL="$(printf '%s' "$INPUT" | jq -r '.model // .session.model // empty' 2>/dev/null || true)"
  if [[ -n "$MODEL" ]]; then
    printf '%s\n%s\n' "$MODEL" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
      > /tmp/forsynth-session-model.lock
  fi
fi

exit 0
