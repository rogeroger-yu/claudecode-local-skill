#!/bin/bash
# Execute a prompt in a Claude Code session with automatic routing
# Usage: cc-run.sh <project-name> <prompt>

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
INDEX="$HOME/.clawdbot/claude-code-sessions/index.json"

project="${1:?Usage: cc-run.sh <project-name> <prompt>}"
shift
prompt="$*"

if [ -z "$prompt" ]; then
  echo "ERROR: No prompt provided." >&2
  exit 1
fi

# Look up session
session_info=$("$SCRIPT_DIR/cc-session.sh" get "$project")
if [ -z "$session_info" ]; then
  echo "ERROR: Project '$project' not found. Create it first with: cc-session.sh create <name> <cwd>" >&2
  exit 1
fi

sid=$(echo "$session_info" | jq -r '.sessionId')
cwd=$(echo "$session_info" | jq -r '.cwd')

if [ ! -d "$cwd" ]; then
  echo "WARNING: Directory '$cwd' does not exist. Session will resume but file operations may fail." >&2
fi

# Run Claude Code with session resume
cd "$cwd" 2>/dev/null || cd "$HOME"
claude -p --resume "$sid" --output-format json "$prompt"

# Update lastUsed
"$SCRIPT_DIR/cc-session.sh" touch "$project" 2>/dev/null || true
