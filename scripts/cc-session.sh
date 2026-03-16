#!/bin/bash
# Claude Code session manager for OpenClaw
# Usage: cc-session.sh <action> [args...]
#   create <name> <cwd> [display-name]  - Create new session mapping
#   get <name>                          - Get session info (JSON)
#   list                                - List all sessions
#   touch <name>                        - Update lastUsed timestamp
#   delete <name>                       - Remove session mapping

set -euo pipefail

SESSION_DIR="$HOME/.clawdbot/claude-code-sessions"
INDEX="$SESSION_DIR/index.json"

mkdir -p "$SESSION_DIR"
[ -f "$INDEX" ] || echo '{}' > "$INDEX"

action="${1:-help}"
shift || true

case "$action" in
  create)
    name="${1:?Usage: cc-session.sh create <name> <cwd> [display-name]}"
    cwd="${2:?Usage: cc-session.sh create <name> <cwd> [display-name]}"
    display="${3:-$name}"

    # Expand ~ in cwd
    cwd="${cwd/#\~/$HOME}"

    # Check if project already exists
    existing=$(jq -r --arg k "$name" '.[$k].sessionId // empty' "$INDEX")
    if [ -n "$existing" ]; then
      echo "ERROR: Project '$name' already exists (session: $existing). Use 'delete' first to recreate." >&2
      exit 1
    fi

    # Generate session ID
    if command -v uuidgen &>/dev/null; then
      sid=$(uuidgen | tr '[:upper:]' '[:lower:]')
    else
      sid=$(python3 -c "import uuid; print(uuid.uuid4())")
    fi

    now=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

    jq --arg k "$name" \
       --arg sid "$sid" \
       --arg cwd "$cwd" \
       --arg dn "$display" \
       --arg t "$now" \
       '.[$k] = {sessionId: $sid, cwd: $cwd, name: $dn, createdAt: $t, lastUsed: $t}' \
       "$INDEX" > "$INDEX.tmp" && mv "$INDEX.tmp" "$INDEX"

    echo "$sid"
    ;;

  get)
    name="${1:?Usage: cc-session.sh get <name>}"
    result=$(jq --arg k "$name" '.[$k] // empty' "$INDEX")
    if [ -z "$result" ] || [ "$result" = "" ]; then
      echo ""
      exit 1
    fi
    echo "$result"
    ;;

  list)
    count=$(jq 'length' "$INDEX")
    if [ "$count" = "0" ]; then
      echo "No projects registered."
      exit 0
    fi
    echo "PROJECT|NAME|DIRECTORY|LAST USED"
    echo "-------|----|---------|---------"
    jq -r 'to_entries | sort_by(.value.lastUsed) | reverse | .[] | "\(.key)|\(.value.name)|\(.value.cwd)|\(.value.lastUsed)"' "$INDEX"
    ;;

  touch)
    name="${1:?Usage: cc-session.sh touch <name>}"
    now=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    jq --arg k "$name" --arg t "$now" \
       'if .[$k] then .[$k].lastUsed = $t else . end' \
       "$INDEX" > "$INDEX.tmp" && mv "$INDEX.tmp" "$INDEX"
    ;;

  delete)
    name="${1:?Usage: cc-session.sh delete <name>}"
    existing=$(jq -r --arg k "$name" '.[$k].sessionId // empty' "$INDEX")
    if [ -z "$existing" ]; then
      echo "ERROR: Project '$name' not found." >&2
      exit 1
    fi
    jq --arg k "$name" 'del(.[$k])' "$INDEX" > "$INDEX.tmp" && mv "$INDEX.tmp" "$INDEX"
    echo "Deleted project '$name' (session: $existing)"
    ;;

  help|*)
    cat <<'EOF'
Claude Code Session Manager

Usage: cc-session.sh <action> [args...]

Actions:
  create <name> <cwd> [display-name]  Create new session mapping
  get <name>                          Get session info (JSON)
  list                                List all sessions
  touch <name>                        Update lastUsed timestamp
  delete <name>                       Remove session mapping
EOF
    ;;
esac
