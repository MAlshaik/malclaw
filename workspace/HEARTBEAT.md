# HEARTBEAT.md

# READ THESE FILES FIRST (mandatory, even after compaction):
1. `/root/.openclaw/workspace/FLOW.md` — how to execute tasks
2. `/root/.openclaw/workspace/tasks/queue.json` — the task queue (SINGLE source of truth)

# THEN:

## If queue has tasks with status "queued" and no tmux agent running:
- Start the next task following FLOW.md
- The isolated cron job `jam-task-runner` handles this too, but heartbeat is backup

## If a tmux agent session is dead:
- Read its log, verify, commit, update queue.json, post to #dev-log

## If all tasks are "done" and nothing needs attention:
Reply HEARTBEAT_OK

## DO NOT:
- Spawn agents without checking queue.json first
- Trust active.json (deleted, queue.json is the only source)
- Use `openclaw agent --deliver` for self-trigger (use `openclaw system event --mode now` instead)
