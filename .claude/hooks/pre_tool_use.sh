#!/usr/bin/env bash
# Forsyth autoresearch — PreToolUse hook
#
# Mechanically enforces:
#   1. Substrate read-only for agents (prepare/**), human writes allowed.
#      Screener carve-out: agent_type=screener may write prepare/_screening/screen_*.md.
#   2. roles/** read-only for agents, human writes allowed.
#   3. Critic-only writes to proxy/** via one-shot /tmp token (human-originated only).
#   4. train/pitch.md and train/qa_defense.md: agent writes only by proposer; humans allowed.
#   5. waves/**/judge_score.json: writes only by judge.
#   6. Judge -> proposer firewall: proposer cannot read judge_score.json.
#   7. Field_notes per-iteration ordering: proposer reads prepare/field_notes/** only
#      after draft_committed marker exists for the CURRENT iter.
#   8. Judge has no git log / git show.
#
# Reads stdin JSON. Denies via stderr message + exit code 2. Allows via exit code 0.
#
# Diagnostic mode: if FORSYNTH_HOOK_DEBUG=1, full stdin JSON is appended to
# /tmp/forsynth-hook-debug.log for scaffold-time verification.

set -u

INPUT="$(cat)"

if [[ "${FORSYNTH_HOOK_DEBUG:-0}" == "1" ]]; then
  {
    printf '=== %s ===\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    printf '%s\n' "$INPUT"
    printf '\n'
  } >> /tmp/forsynth-hook-debug.log
fi

deny() {
  printf 'pre_tool_use.sh: DENY: %s\n' "$1" >&2
  exit 2
}

# jq is required for tolerant JSON parsing. If absent, fail open with a warning
# (failing closed would block the entire session for an environment issue).
if ! command -v jq >/dev/null 2>&1; then
  printf 'pre_tool_use.sh: WARN: jq not found, hook degraded to allow-all\n' >&2
  exit 0
fi

TOOL_NAME="$(printf '%s' "$INPUT" | jq -r '.tool_name // .tool // empty')"
AGENT_TYPE="$(printf '%s' "$INPUT" | jq -r '.agent_type // .agentType // empty')"
PATH_ARG="$(printf '%s' "$INPUT" | jq -r '
  .tool_input.file_path
  // .tool_input.path
  // .toolInput.file_path
  // .toolInput.path
  // .params.file_path
  // .params.path
  // empty')"
BASH_CMD="$(printf '%s' "$INPUT" | jq -r '
  .tool_input.command
  // .toolInput.command
  // .params.command
  // empty')"

REPO_ROOT="${CLAUDE_PROJECT_DIR:-$(pwd)}"

# ---- Bash command checks ------------------------------------------------------
if [[ "$TOOL_NAME" == "Bash" ]]; then
  case "$BASH_CMD" in
    *"git log"*|*"git show"*)
      if [[ "$AGENT_TYPE" == "judge" ]]; then
        deny "judge has no git history visibility (git log/show)"
      fi
      ;;
  esac
  exit 0
fi

# ---- Path-based checks --------------------------------------------------------
[[ -z "$PATH_ARG" ]] && exit 0

# Normalize: strip absolute repo prefix and leading "./"
NORM="${PATH_ARG#$REPO_ROOT/}"
NORM="${NORM#./}"

case "$TOOL_NAME" in
  Edit|Write)
    # 1. Screener carve-out (must be checked BEFORE the prepare/** deny below).
    if [[ "$AGENT_TYPE" == "screener" && "$NORM" == prepare/_screening/screen_*.md ]]; then
      exit 0
    fi

    # 2. Substrate read-only for agents (humans pass through with agent_type unset).
    if [[ -n "$AGENT_TYPE" && "$NORM" == prepare/* ]]; then
      deny "prepare/** is substrate, read-only for agents (agent_type=$AGENT_TYPE)"
    fi

    # 3. roles/** read-only for agents (humans pass through).
    if [[ -n "$AGENT_TYPE" && "$NORM" == roles/* ]]; then
      deny "roles/** is human-only (agent_type=$AGENT_TYPE)"
    fi

    # 4. proxy/** — critic-only, gated by one-shot /tmp token (human-originated).
    if [[ "$NORM" == proxy/* ]]; then
      if [[ -n "$AGENT_TYPE" ]]; then
        deny "proxy/** is critic-only; agent_type=$AGENT_TYPE cannot write proxy"
      fi
      ACTIVE_WAVE="$(grep -E '^wave:' "$REPO_ROOT/program/active_wave.md" 2>/dev/null | head -1 | awk '{print $2}')"
      [[ -z "$ACTIVE_WAVE" ]] && deny "proxy/** write: program/active_wave.md missing 'wave: NNN' header"
      shopt -s nullglob
      TOKENS=( /tmp/forsynth-promote-token-* )
      shopt -u nullglob
      [[ ${#TOKENS[@]} -eq 0 ]] && deny "proxy/** write requires /promote-proxy token (none found)"
      TOKEN="${TOKENS[0]}"
      TOKEN_WAVE="$(sed -n '1p' "$TOKEN" 2>/dev/null)"
      if [[ "$TOKEN_WAVE" != "$ACTIVE_WAVE" ]]; then
        deny "proxy/** write: token wave=$TOKEN_WAVE does not match active wave=$ACTIVE_WAVE"
      fi
      NOW="$(date +%s)"
      MTIME="$(stat -c '%Y' "$TOKEN" 2>/dev/null || stat -f '%m' "$TOKEN" 2>/dev/null)"
      [[ -z "$MTIME" ]] && deny "proxy/** write: cannot stat token mtime"
      if (( NOW - MTIME > 60 )); then
        deny "proxy/** write: token expired (>60s old)"
      fi
      # Atomic delete-on-use (one-shot consumption).
      if ! mv "$TOKEN" "$TOKEN.consumed" 2>/dev/null; then
        deny "proxy/** write: token consumption race lost"
      fi
      rm -f "$TOKEN.consumed"
      exit 0
    fi

    # 5. train/pitch.md and train/qa_defense.md — agent writes only by proposer.
    if [[ "$NORM" == "train/pitch.md" || "$NORM" == "train/qa_defense.md" ]]; then
      if [[ -n "$AGENT_TYPE" && "$AGENT_TYPE" != "proposer" ]]; then
        deny "$NORM is mutated only by proposer (got agent_type=$AGENT_TYPE)"
      fi
      exit 0
    fi

    # 6. waves/**/judge_score.json — writes only by judge.
    if [[ "$NORM" == waves/wave_*/philosophies/*/iter_*/judge_score.json ]]; then
      if [[ "$AGENT_TYPE" != "judge" ]]; then
        deny "judge_score.json is written only by judge (got agent_type=${AGENT_TYPE:-<unset>})"
      fi
      exit 0
    fi
    ;;

  Read)
    # 7. Judge -> proposer firewall.
    if [[ "$AGENT_TYPE" == "proposer" && "$NORM" == waves/wave_*/philosophies/*/iter_*/judge_score.json ]]; then
      deny "proposer is firewalled from judge_score.json (orchestrator passes scalar only)"
    fi
    # 8. Field_notes per-iteration gate.
    if [[ "$AGENT_TYPE" == "proposer" && "$NORM" == prepare/field_notes/* ]]; then
      MARKER_FOUND=0
      shopt -s nullglob
      for STATE in /tmp/forsynth-iter-*; do
        [[ -f "$STATE" ]] || continue
        WAVE_NUM="$(sed -n '1p' "$STATE" 2>/dev/null)"
        PHILO="$(sed -n '2p' "$STATE" 2>/dev/null)"
        ITER="$(sed -n '3p' "$STATE" 2>/dev/null)"
        [[ -z "$WAVE_NUM" || -z "$PHILO" || -z "$ITER" ]] && continue
        MARKER="$REPO_ROOT/waves/wave_${WAVE_NUM}/philosophies/${PHILO}/iter_${ITER}/draft_committed"
        if [[ -f "$MARKER" ]]; then
          MARKER_FOUND=1
          break
        fi
      done
      shopt -u nullglob
      if [[ "$MARKER_FOUND" == "0" ]]; then
        deny "proposer cannot read prepare/field_notes/** before draft_committed marker for current iter"
      fi
    fi
    ;;
esac

exit 0
