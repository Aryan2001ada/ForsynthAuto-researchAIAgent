#!/usr/bin/env bash
# Forsyth autoresearch — PostToolUse hook for Bash
#
# Detects an iteration commit by a proposer subagent, where the commit message
# matches the pattern "wave NNN philosophy <name> iter <n>:". When detected,
# creates an empty draft_committed marker at:
#   waves/wave_NNN/philosophies/<name>/iter_<n>/draft_committed
#
# Marker existence is what the PreToolUse hook checks to gate proposer reads of
# prepare/field_notes/** for the CURRENT iter only.

set -u

REPO_ROOT="${CLAUDE_PROJECT_DIR:-$(pwd)}"
INPUT="$(cat 2>/dev/null || true)"

if ! command -v jq >/dev/null 2>&1; then
  exit 0
fi
[[ -z "$INPUT" ]] && exit 0

TOOL_NAME="$(printf '%s' "$INPUT" | jq -r '.tool_name // .tool // empty')"
AGENT_TYPE="$(printf '%s' "$INPUT" | jq -r '.agent_type // .agentType // empty')"
BASH_CMD="$(printf '%s' "$INPUT" | jq -r '
  .tool_input.command
  // .toolInput.command
  // .params.command
  // empty')"

[[ "$TOOL_NAME" != "Bash" ]] && exit 0
[[ "$AGENT_TYPE" != "proposer" ]] && exit 0
[[ "$BASH_CMD" != *"git commit"* ]] && exit 0

# Try to extract wave/philo/iter from the commit message in the command.
# Pattern accepted: "wave NNN philosophy <name> iter <n>:"
MSG=""
case "$BASH_CMD" in
  *-m\ *)
    MSG="$(printf '%s' "$BASH_CMD" | sed -n 's/.*-m[ \t]*['\''"]\([^'\''"]*\).*/\1/p' | head -1)"
    ;;
esac
[[ -z "$MSG" ]] && exit 0

# Regex: wave NNN philosophy <name> iter <n>
RE='^wave[ \t]+([0-9]+)[ \t]+philosophy[ \t]+([A-Za-z0-9_-]+)[ \t]+iter[ \t]+([0-9]+)[: \t]'
if [[ "$MSG" =~ $RE ]]; then
  WAVE_NUM="${BASH_REMATCH[1]}"
  PHILO="${BASH_REMATCH[2]}"
  ITER="${BASH_REMATCH[3]}"
  MARKER_DIR="$REPO_ROOT/waves/wave_${WAVE_NUM}/philosophies/${PHILO}/iter_${ITER}"
  mkdir -p "$MARKER_DIR" 2>/dev/null
  touch "$MARKER_DIR/draft_committed" 2>/dev/null
fi

exit 0
