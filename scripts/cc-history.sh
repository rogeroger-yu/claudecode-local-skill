#!/bin/bash
# Show recent conversation history for a Claude Code session
# Usage: cc-history.sh <session-id> [count]

set -euo pipefail

sid="${1:?Usage: cc-history.sh <session-id> [count]}"
count="${2:-10}"

PROJECTS_DIR="$HOME/.claude/projects"

# Find the session JSONL file
session_file=""
for dir in "$PROJECTS_DIR"/*/; do
  candidate="$dir$sid.jsonl"
  if [ -f "$candidate" ]; then
    session_file="$candidate"
    break
  fi
  # Also check in session subdirectories
  for subdir in "$dir"*/; do
    candidate="$subdir$sid.jsonl"
    if [ -f "$candidate" ]; then
      session_file="$candidate"
      break 2
    fi
  done
done

if [ -z "$session_file" ]; then
  # Try searching more broadly
  session_file=$(find "$PROJECTS_DIR" -name "$sid.jsonl" -type f 2>/dev/null | head -1)
fi

if [ -z "$session_file" ]; then
  echo "Session file not found for ID: $sid"
  echo "Session data may not exist yet (session needs at least one interaction)."
  exit 1
fi

echo "Session file: $session_file"
echo "Last $count messages:"
echo "---"

# Extract recent assistant messages
grep '"role":"assistant"' "$session_file" 2>/dev/null \
  | tail -n "$count" \
  | while IFS= read -r line; do
    # Extract text content, truncate long messages
    text=$(echo "$line" | jq -r '
      .message.content // .content // "" |
      if type == "array" then
        [.[] | select(.type == "text") | .text] | join("\n")
      elif type == "string" then .
      else ""
      end
    ' 2>/dev/null | head -c 500)
    if [ -n "$text" ]; then
      timestamp=$(echo "$line" | jq -r '.timestamp // ""' 2>/dev/null)
      echo "[$timestamp] $text"
      echo "---"
    fi
  done
