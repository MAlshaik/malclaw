#!/bin/bash
# Install the bash cron monitor for agent health checking
# Run this once after cloning the repo

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
WORKSPACE="$HOME/.openclaw/workspace"

# Copy the monitoring script
cp "$SCRIPT_DIR/../workspace/scripts/check-agents.sh" "$WORKSPACE/scripts/check-agents.sh"
chmod +x "$WORKSPACE/scripts/check-agents.sh"

# Add to crontab (every 3 minutes)
CRON_LINE="*/3 * * * * $WORKSPACE/scripts/check-agents.sh >> /tmp/check-agents.log 2>&1"

# Check if already installed
if crontab -l 2>/dev/null | grep -q "check-agents.sh"; then
  echo "cron job already installed, skipping"
else
  (crontab -l 2>/dev/null; echo "$CRON_LINE") | crontab -
  echo "installed: bash cron monitor (every 3 min)"
fi

echo ""
echo "next steps:"
echo "  1. run 'openclaw gateway restart' to pick up config changes"
echo "  2. add the isolated cron task runner:"
echo "     openclaw cron add --name task-runner --every 5m --session isolated \\"
echo "       --message 'Read ~/.openclaw/workspace/FLOW.md and tasks/queue.json...' \\"
echo "       --announce"
echo ""
echo "done."
