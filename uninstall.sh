#!/usr/bin/env bash
set -euo pipefail

LABEL="${ALEXA_KEEPALIVE_LABEL:-local.alexa-keepalive}"
APP_DIR="$HOME/Library/Application Support/alexa-keepalive"
AGENT_DIR="$HOME/Library/LaunchAgents"
PLIST="$AGENT_DIR/$LABEL.plist"

UID_NUMBER="$(/usr/bin/id -u)"

if /bin/launchctl print "gui/$UID_NUMBER/$LABEL" >/dev/null 2>&1; then
  /bin/launchctl bootout "gui/$UID_NUMBER/$LABEL" >/dev/null 2>&1 || true
elif [[ -f "$PLIST" ]]; then
  /bin/launchctl unload "$PLIST" >/dev/null 2>&1 || true
fi

/bin/rm -f "$PLIST"
/bin/rm -rf "$APP_DIR"

echo "Uninstalled $LABEL."
