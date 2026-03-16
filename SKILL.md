---
name: claude-code
description: "Operate and query local Claude Code sessions via /cc commands. Use when user wants to: (1) start a coding task via Claude Code, (2) resume or continue a previous session, (3) check running agents/teams status, (4) create Claude Code agent teams for complex tasks, (5) list or search session history. Trigger on: /cc, claude code, code session, agent team, cc start, cc status."
metadata: {"moltbot":{"emoji":"🤖","requires":{"bins":["claude"]},"os":["darwin","linux"]}}
user-invocable: true
---

# Claude Code Skill

Operate local Claude Code sessions with persistent session routing. Each "project" maps to a stable Claude Code session that can be resumed across conversations.

## Session Storage

All session mappings are stored in `~/.clawdbot/claude-code-sessions/index.json`. Each entry maps a project name to a Claude Code session ID, working directory, and metadata.

## Command Reference

Parse user input and execute the matching command below. Commands start with `/cc`.

### /cc start \<project\> \<path\> [description]

Create a new project and bind it to a Claude Code session.

1. Validate `<path>` exists (expand `~`). If not, ask user for correct path.
2. Run:
   ```bash
   bash command:"{baseDir}/scripts/cc-session.sh create <project> <path> '<description>'"
   ```
3. Capture the returned session ID.
4. Initialize the session:
   ```bash
   bash pty:true workdir:<path> command:"claude -p --session-id <sessionId> --output-format json --name '<project>' '你是项目 <project> 的开发助手。项目描述: <description>。已准备就绪，等待指令。'"
   ```
5. Reply: project created with session ID.

### /cc \<project\> \<prompt\>

Send a task to an existing project session. This is the primary interaction command.

1. Run `{baseDir}/scripts/cc-session.sh get <project>` to look up session info.
2. If not found, reply "project not found, use `/cc start` first" and stop.
3. Extract `sessionId` and `cwd` from the result.
4. Execute:
   ```bash
   bash pty:true workdir:<cwd> command:"claude -p --resume <sessionId> --output-format json '<prompt>'"
   ```
5. Parse the JSON output, extract the `result` field.
6. Reply with the result. If the output is long, summarize key points.
7. Run `{baseDir}/scripts/cc-session.sh touch <project>` to update lastUsed.

### /cc team \<project\> \<goal\>

Create an agent team within a project for complex multi-step tasks.

1. Ensure the project exists (same as `/cc <project>` step 1-2).
2. Execute with an orchestration prompt:
   ```bash
   bash pty:true workdir:<cwd> command:"claude -p --resume <sessionId> --output-format json '目标: <goal>。请执行以下步骤: 1) 使用 TeamCreate 创建团队 2) 使用 TaskCreate 拆分子任务 3) 使用 Agent 工具 spawn 合适的专业 teammates 4) 使用 TaskUpdate 分配任务给 teammates 5) 监控并协调完成。每完成一个里程碑请汇报进展。'"
   ```
3. This is a long-running operation. Consider using background mode:
   ```bash
   bash pty:true background:true workdir:<cwd> command:"claude -p --resume <sessionId> --output-format stream-json --verbose '...'"
   ```
4. Reply with team creation status. Offer `/cc status <project>` to check progress.

### /cc list

List all registered project sessions.

```bash
bash command:"{baseDir}/scripts/cc-session.sh list"
```

Format as a table with columns: Project, Description, Directory, Last Used.

### /cc status [project]

Check system and project status.

**Without project name** - show overview:
```bash
bash command:"{baseDir}/scripts/cc-status.sh"
```

**With project name** - show project detail:
```bash
bash command:"{baseDir}/scripts/cc-status.sh <project>"
```

Report: session info, active Claude processes, active tmux sessions (teams), recent activity.

### /cc history \<project\>

Show recent conversation history for a project.

1. Get session info via `{baseDir}/scripts/cc-session.sh get <project>`.
2. Run:
   ```bash
   bash command:"{baseDir}/scripts/cc-history.sh <sessionId>"
   ```
3. Summarize the last few assistant messages.

### /cc delete \<project\>

Remove a project session mapping (does not delete Claude Code session data).

```bash
bash command:"{baseDir}/scripts/cc-session.sh delete <project>"
```

Confirm before deleting.

### /cc help

Show available commands:
- `/cc start <project> <path> [desc]` - Create project
- `/cc <project> <task>` - Send task
- `/cc team <project> <goal>` - Create agent team
- `/cc list` - List projects
- `/cc status [project]` - Check status
- `/cc history <project>` - View history
- `/cc delete <project>` - Remove project

## Session Routing Guarantee

Every project binds to a fixed `sessionId` (UUID) stored in `index.json`. The `--resume <sessionId>` flag ensures Claude Code loads the full conversation history from its JSONL storage, maintaining continuity across interactions. Even if the Claude process has exited, `--resume` reconstructs the complete context.

## Important Notes

- Always use `pty:true` when invoking `claude` to ensure proper terminal behavior.
- For long tasks (team orchestration, large refactors), prefer `background:true` and let user poll with `/cc status`.
- Claude Code sessions are stored at `~/.claude/projects/` as JSONL files. The session data persists independently of this skill's index.
- When a project's working directory no longer exists, warn the user but still allow session resume.
- Team data is stored at `~/.claude/teams/` and task data at `~/.claude/tasks/`. Use these paths for status queries.
