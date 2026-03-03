# FLOW.md - Development Orchestration

## Architecture

### State
- **Single source of truth**: `~/.openclaw/workspace/tasks/queue.json`
- Version field prevents stale writes. Always increment version on write.
- One file. No competing state files.

### Monitoring (3 layers, any can trigger work)
1. **OpenClaw isolated cron** (`task-runner`, every 5 min): AI-powered, reads queue, spawns agents, verifies, commits. Costs ~$0.02/run.
2. **Bash cron** (`check-agents.sh`, every 3 min): Zero-cost monitoring. Detects dead tmux sessions, fires system events.
3. **Heartbeat** (every 30 min): Backup. Reads HEARTBEAT.md, checks queue if idle.

### Memory persistence
- Pre-compaction flush writes task state to memory files automatically.
- HEARTBEAT.md has explicit file-read instructions that survive compaction.
- queue.json is always readable regardless of conversation state.

## Task Lifecycle

```
queued → in-progress → done
                    → failed (retry or skip)
```

## The Flow (for each task)

### Step 1: Scope
Read the task from queue.json. Understand what needs to change.

### Step 2: Plan
For complex tasks: use codex or claude code for planning.
For simple tasks: plan yourself.

### Step 3: Review (optional)
For complex plans: get a second opinion from another agent.
For simple tasks: skip.

### Step 4: Implement
Spawn claude code in tmux:
```bash
cd /path/to/project && tmux new-session -d -s <task-id> \
  "claude -p \"$(cat /tmp/task-prompt.md)\" \
  --allowedTools 'Edit,Write,Read,Bash(npx *),Bash(cat *),Bash(grep *),Bash(find *),Bash(ls *)' \
  2>&1 | tee /tmp/agent-<task-id>.log; \
  openclaw system event --mode now --text 'Task <id> agent finished'"
```

### Step 5: Verify
1. Run build
2. Run tests
3. For UI changes: screenshot affected pages
4. Post verification to dev channel

### Step 6: Commit
```bash
cd /path/to/project && git add -A && git commit -m "descriptive message"
```

### Step 7: Update queue
Update queue.json: set status to "done", add commit hash, increment version.

### Step 8: Report
Post to your dev channel.

### Step 9: Next task
Pick next "queued" task. Go to Step 1.

## Agent Spawn Rules

- **Always include context files** (like CLAUDE.md) in every prompt
- **Max parallel agents**: 1 on 8GB RAM, 2 on 16GB+
- **Self-trigger**: use `openclaw system event --mode now` NOT `openclaw agent --deliver &`
- **Log buffering**: claude code buffers output. Check tmux session alive + files changed, not log content.

## OOM Prevention

- Dev server: `NODE_OPTIONS="--max-old-space-size=1536"`
- Never run dev server + chrome + agent simultaneously on 8GB
- Add swap: `fallocate -l 4G /swapfile && mkswap /swapfile && swapon /swapfile`
