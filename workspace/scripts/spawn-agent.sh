#!/bin/bash
# spawn-agent.sh - Spawn a claude code agent in tmux
# Usage: ./spawn-agent.sh <session-name> <project-dir> <prompt-file>

SESSION_NAME="${1:?Usage: spawn-agent.sh <session-name> <project-dir> <prompt-file>}"
PROJECT_DIR="${2:?Usage: spawn-agent.sh <session-name> <project-dir> <prompt-file>}"
PROMPT_FILE="${3:?Usage: spawn-agent.sh <session-name> <project-dir> <prompt-file>}"

if [ ! -f "$PROMPT_FILE" ]; then
  echo "error: prompt file not found: $PROMPT_FILE"
  exit 1
fi

if [ ! -d "$PROJECT_DIR" ]; then
  echo "error: project dir not found: $PROJECT_DIR"
  exit 1
fi

if tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
  echo "error: tmux session '$SESSION_NAME' already exists"
  exit 1
fi

ALLOWED_TOOLS='Edit,Write,Read,Bash(npx *),Bash(cat *),Bash(grep *),Bash(head *),Bash(tail *),Bash(find *),Bash(ls *),Bash(mkdir *)'

tmux new-session -d -s "$SESSION_NAME" \
  "cd $PROJECT_DIR && claude -p \"\$(cat $PROMPT_FILE)\" --allowedTools '$ALLOWED_TOOLS' 2>&1 | tee /tmp/agent-$SESSION_NAME.log; openclaw system event --mode now --text '$SESSION_NAME finished' 2>/dev/null"

echo "spawned agent '$SESSION_NAME' in tmux"
echo "  attach: tmux attach -t $SESSION_NAME"
echo "  log:    tail -f /tmp/agent-$SESSION_NAME.log"
