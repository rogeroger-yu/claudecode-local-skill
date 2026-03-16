#!/bin/bash
# Query Claude Code status - processes, teams, and project info
# Usage: cc-status.sh [project-name]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
INDEX="$HOME/.clawdbot/claude-code-sessions/index.json"
TEAMS_DIR="$HOME/.claude/teams"
TASKS_DIR="$HOME/.claude/tasks"

if [ -z "${1:-}" ]; then
  # === Overview mode ===
  echo "=== Claude Processes ==="
  claude_procs=$(ps aux | grep '[c]laude' | grep -v 'grep' || true)
  if [ -n "$claude_procs" ]; then
    echo "$claude_procs" | awk '{printf "  PID %-8s %s %s\n", $2, $9, $11}'
  else
    echo "  (none running)"
  fi

  echo ""
  echo "=== Active Teams ==="
  if [ -d "$TEAMS_DIR" ] && [ "$(ls -A "$TEAMS_DIR" 2>/dev/null)" ]; then
    for team_dir in "$TEAMS_DIR"/*/; do
      team_name=$(basename "$team_dir")
      config="$team_dir/config.json"
      if [ -f "$config" ]; then
        member_count=$(jq '.members | length' "$config" 2>/dev/null || echo "?")
        echo "  $team_name ($member_count members)"
        jq -r '.members[]? | "    - \(.name) [\(.agentType)]"' "$config" 2>/dev/null || true
      else
        echo "  $team_name (no config)"
      fi
    done
  else
    echo "  (no active teams)"
  fi

  echo ""
  echo "=== Tmux Sessions ==="
  tmux_out=$(tmux list-sessions 2>/dev/null || true)
  if [ -n "$tmux_out" ]; then
    echo "$tmux_out" | sed 's/^/  /'
  else
    echo "  (none)"
  fi

  echo ""
  echo "=== Registered Projects ==="
  "$SCRIPT_DIR/cc-session.sh" list 2>/dev/null | sed 's/^/  /'

else
  # === Project detail mode ===
  project="$1"
  session_info=$("$SCRIPT_DIR/cc-session.sh" get "$project")

  if [ -z "$session_info" ]; then
    echo "ERROR: Project '$project' not found." >&2
    exit 1
  fi

  sid=$(echo "$session_info" | jq -r '.sessionId')
  cwd=$(echo "$session_info" | jq -r '.cwd')
  name=$(echo "$session_info" | jq -r '.name')
  created=$(echo "$session_info" | jq -r '.createdAt')
  last_used=$(echo "$session_info" | jq -r '.lastUsed')

  echo "=== Project: $project ==="
  echo "  Name:       $name"
  echo "  Session:    $sid"
  echo "  Directory:  $cwd"
  echo "  Created:    $created"
  echo "  Last Used:  $last_used"

  # Check if directory exists
  if [ -d "$cwd" ]; then
    echo "  Dir Status: exists"
  else
    echo "  Dir Status: MISSING"
  fi

  # Check for active team with this project name
  if [ -d "$TEAMS_DIR/$project" ]; then
    echo ""
    echo "  === Team ==="
    config="$TEAMS_DIR/$project/config.json"
    if [ -f "$config" ]; then
      jq -r '.members[]? | "    \(.name) [\(.agentType)]"' "$config" 2>/dev/null || true
    fi
  fi

  # Check for tasks
  if [ -d "$TASKS_DIR/$project" ]; then
    echo ""
    echo "  === Tasks ==="
    for task_file in "$TASKS_DIR/$project"/*.json; do
      [ -f "$task_file" ] || continue
      jq -r '. | "    [\(.status)] \(.subject // .content // "untitled")"' "$task_file" 2>/dev/null || true
    done
  fi
fi
