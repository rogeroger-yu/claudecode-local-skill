# Claude Code Skill for OpenClaw

> Operate and query local Claude Code sessions with persistent session routing. Run coding tasks, manage agent teams, and resume sessions across conversations.

## Features

- **Persistent Sessions** — Each project binds to a fixed Claude Code session ID that survives across conversations
- **Session Routing** — `--resume <sessionId>` ensures full conversation history is restored every time
- **Agent Teams** — Create multi-agent teams for complex tasks with `--team` mode
- **Task Management** — Track team tasks, subtasks, and progress via `~/.claude/tasks/`
- **History Viewer** — Browse recent session history without re-running prompts
- **Status Dashboard** — Overview of all running Claude processes, teams, and tmux sessions

## Prerequisites

| Requirement | Notes |
|-------------|-------|
| [Claude Code CLI](https://docs.anthropic.com/en/docs/claude-code) | Must be installed and accessible as `claude` |
| `jq` | JSON processor for session management |
| `uuidgen` or `python3` | For generating session UUIDs |
| `tmux` | Required for agent team mode (optional for basic usage) |
| **OS** | macOS or Linux |

## Installation

### 1. Clone this repository

```bash
git clone https://github.com/<your-user>/claude-code-skill.git
cd claude-code-skill
```

### 2. Copy to your OpenClaw skills directory

```bash
# Default OpenClaw workspace location
cp -r . ~/.openclaw/workspace/skills/claude-code/

# Or use a custom location
cp -r . /path/to/your/workspace/skills/claude-code/
```

### 3. Verify installation

The skill is auto-detected by OpenClaw on next startup. Check with:

```bash
# In your OpenClaw chat:
# "What skills are installed?"
```

## Quick Start

Once installed, interact via your OpenClaw chat:

### Create a project

```
/cc start myapp ~/projects/myapp "Web application with React and FastAPI"
```

This creates a persistent session bound to the `myapp` project.

### Send a coding task

```
/cc myapp add user authentication with JWT tokens
```

### Create an agent team

```
/cc team myapp refactor the database layer to use SQLAlchemy
```

### List all projects

```
/cc list
```

### Check status

```
/cc status
/cc status myapp
```

### View history

```
/cc history myapp
```

### Delete a project

```
/cc delete myapp
```

## Command Reference

| Command | Description |
|---------|-------------|
| `/cc start <project> <path> [desc]` | Create a new project session |
| `/cc <project> <prompt>` | Send a task to a project |
| `/cc team <project> <goal>` | Create an agent team for complex tasks |
| `/cc list` | List all registered projects |
| `/cc status [project]` | Show system/project status |
| `/cc history <project>` | View recent session history |
| `/cc delete <project>` | Remove a project mapping |
| `/cc help` | Show available commands |

## Architecture

```
~/.clawdbot/claude-code-sessions/
└── index.json          # Project → session ID mappings

~/.claude/
├── projects/           # Session JSONL logs (Claude Code managed)
├── teams/              # Team configurations
│   └── <project>/
│       └── config.json
└── tasks/              # Task tracking per team
    └── <project>/
        └── *.json
```

### Session Routing Guarantee

Every project binds to a fixed `sessionId` (UUID) stored in `index.json`. The `--resume <sessionId>` flag ensures Claude Code loads the full conversation history from its JSONL storage, maintaining continuity across interactions. Even if the Claude process has exited, `--resume` reconstructs the complete context.

## Script Reference

### `cc-session.sh`

Manages the project-to-session index.

```bash
cc-session.sh create <name> <cwd> [display-name]
cc-session.sh get <name>
cc-session.sh list
cc-session.sh touch <name>
cc-session.sh delete <name>
```

### `cc-run.sh`

Runs a prompt against a project session (direct CLI usage).

```bash
cc-run.sh <project-name> <prompt>
```

### `cc-status.sh`

Shows system overview or project detail.

```bash
cc-status.sh              # Overview: processes, teams, tmux, projects
cc-status.sh <project>    # Project detail: session info, dir status, tasks
```

### `cc-history.sh`

Displays recent conversation from a session's JSONL log.

```bash
cc-history.sh <session-id> [count]    # Default: last 10 messages
```

## Skill Metadata

This skill is designed for the [OpenClaw](https://github.com/openclaw/openclaw) agent framework. The `SKILL.md` uses OpenClaw's skill format with metadata:

```yaml
metadata:
  moltbot:
    emoji: "🤖"
    requires:
      bins: ["claude"]
    os: ["darwin", "linux"]
```

## Tips

- **Long tasks**: Use `/cc team` for complex multi-step work, then check progress with `/cc status`
- **Session continuity**: Sessions persist even after Claude Code process exits — just `/cc` again to resume
- **Working directory safety**: If a project directory is deleted, you'll get a warning but can still resume the session
- **Background mode**: Team orchestration runs in background — check status instead of waiting

## License

MIT

## Contributing

Issues and PRs welcome! This skill is meant to evolve with Claude Code's capabilities.
