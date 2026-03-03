#!/bin/bash
# check-agents.sh - Lightweight agent monitoring (zero AI tokens)
# Run via system cron every 3 minutes
# Posts status to #dev-log
# Uses openclaw system event (not agent --deliver) to wake main session
# The heavy lifting is done by the isolated cron job "jam-task-runner"

QUEUE_FILE="/root/.openclaw/workspace/tasks/queue.json"
DEVLOG="1477802058865442898"

# Bail if no queue file
if [ ! -f "$QUEUE_FILE" ]; then
  exit 0
fi

# Find in-progress tasks and their tmux sessions
IN_PROGRESS=$(python3 -c "
import json
try:
    with open('$QUEUE_FILE') as f:
        data = json.load(f)
    for t in data.get('queue', []):
        if t.get('status') == 'in-progress':
            tid = t.get('id', '?')
            title = t.get('title', '?')[:50]
            print(f'{tid}|{title}')
except:
    pass
" 2>/dev/null)

# Check if any tmux agent sessions exist
AGENT_SESSIONS=$(tmux list-sessions 2>/dev/null | grep -E "^(t[0-9]|codex|claude|e2e)" | head -5)

if [ -n "$IN_PROGRESS" ]; then
  # Tasks marked in-progress - check if their agents are alive
  while IFS='|' read -r TID TITLE; do
    SESSION_NAME=$(echo "$TID" | tr '[:upper:]' '[:lower:]' | sed 's/+/-/g')
    if tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
      RUNTIME=$(ps -o etime= -p $(tmux list-panes -t "$SESSION_NAME" -F '#{pane_pid}' 2>/dev/null | head -1) 2>/dev/null | tr -d ' ')
      openclaw message send --channel discord --target "$DEVLOG" \
        --message "**[cron]** \`$TID\` running [${RUNTIME:-?}] — $TITLE" 2>/dev/null
    else
      # Agent died - trigger system event to wake main session
      openclaw message send --channel discord --target "$DEVLOG" \
        --message "**[cron]** \`$TID\` agent session dead — $TITLE. Triggering task runner." 2>/dev/null
      openclaw system event --mode now --text "Agent for task $TID ($TITLE) finished or died. Check log and proceed." 2>/dev/null
    fi
  done <<< "$IN_PROGRESS"
elif [ -z "$AGENT_SESSIONS" ]; then
  # Nothing running, nothing in-progress - check for queued work
  HAS_QUEUED=$(python3 -c "
import json
with open('$QUEUE_FILE') as f:
    data = json.load(f)
queued = [t for t in data.get('queue', []) if t.get('status') == 'queued']
print(len(queued))
" 2>/dev/null)

  if [ "$HAS_QUEUED" -gt 0 ] 2>/dev/null; then
    openclaw system event --mode now --text "No agents running. $HAS_QUEUED tasks queued in queue.json. Start next task." 2>/dev/null
  fi
  # If nothing queued either, stay silent (no spam)
fi
