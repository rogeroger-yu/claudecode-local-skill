# Claude Code CLI Quick Reference

## Session Management Flags

| Flag | Description |
|------|-------------|
| `-p, --print` | Non-interactive mode, print response and exit |
| `--session-id <uuid>` | Use a specific session UUID |
| `-r, --resume <id>` | Resume session by ID |
| `-c, --continue` | Continue most recent session in current directory |
| `--fork-session` | Create new session branching from resumed one |
| `-n, --name <name>` | Display name for the session |
| `--output-format <fmt>` | Output: `text`, `json`, `stream-json` |
| `--max-turns <N>` | Max agentic turns (non-interactive only) |
| `--max-budget-usd <amt>` | Spending cap |

## Team & Agent Flags

| Flag | Description |
|------|-------------|
| `--agent <type>` | Use a specific agent type |
| `--agents <json>` | Define custom agents inline |
| `-w, --worktree [name]` | Create git worktree for isolation |

## Permission Flags

| Flag | Description |
|------|-------------|
| `--permission-mode <mode>` | default, acceptEdits, dontAsk, bypassPermissions |
| `--dangerously-skip-permissions` | Skip all permission checks |
| `--allowedTools <tools...>` | Whitelist specific tools |

## Environment Variables

| Variable | Description |
|----------|-------------|
| `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS` | Set to `1` to enable team tools |
| `ANTHROPIC_MODEL` | Override model |

## Common Patterns

### One-shot task
```bash
claude -p "fix the bug in auth.ts"
```

### Persistent session
```bash
# First interaction
claude -p --session-id <uuid> "set up the project"
# Subsequent interactions
claude -p --resume <uuid> "add user authentication"
```

### Streaming output
```bash
claude -p --output-format stream-json --verbose "your task"
```

## Internal Tool Names (available within sessions)

TeamCreate, TeamDelete, SendMessage, TaskCreate, TaskUpdate, TaskList, TaskGet,
Agent, Bash, Read, Write, Edit, Glob, Grep, WebFetch, WebSearch

## File Locations

| Path | Content |
|------|---------|
| `~/.claude/teams/{name}/config.json` | Team member config |
| `~/.claude/tasks/{name}/` | Team task lists |
| `~/.claude/projects/` | Session JSONL logs |
| `~/.claude/settings.json` | Global settings |
