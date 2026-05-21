#!/usr/bin/env bash
set -euo pipefail

LABEL="${ALEXA_KEEPALIVE_LABEL:-local.alexa-keepalive}"
INTERVAL="${ALEXA_KEEPALIVE_INTERVAL:-540}"
MODE="${ALEXA_KEEPALIVE_MODE:-tone}"
DURATION="${ALEXA_KEEPALIVE_DURATION:-1.0}"
FREQUENCY="${ALEXA_KEEPALIVE_FREQUENCY:-20}"
AMPLITUDE="${ALEXA_KEEPALIVE_AMPLITUDE:-0.001}"
VOLUME="${ALEXA_KEEPALIVE_VOLUME:-1}"
AUDIO_FILE="${ALEXA_KEEPALIVE_AUDIO_FILE:-}"

if ! [[ "$INTERVAL" =~ ^[0-9]+$ ]] || [[ "$INTERVAL" -lt 60 ]]; then
  echo "ALEXA_KEEPALIVE_INTERVAL must be an integer >= 60 seconds." >&2
  exit 1
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
APP_DIR="$HOME/Library/Application Support/alexa-keepalive"
LOG_DIR="$HOME/Library/Logs/alexa-keepalive"
AGENT_DIR="$HOME/Library/LaunchAgents"
PLIST="$AGENT_DIR/$LABEL.plist"
RUNNER="$APP_DIR/alexa-keepalive.sh"
CONFIG="$APP_DIR/config"

xml_escape() {
  local value="$1"
  value="${value//&/&amp;}"
  value="${value//</&lt;}"
  value="${value//>/&gt;}"
  value="${value//\"/&quot;}"
  printf '%s' "$value"
}

/bin/mkdir -p "$APP_DIR" "$LOG_DIR" "$AGENT_DIR"
/usr/bin/install -m 0755 "$SCRIPT_DIR/alexa-keepalive.sh" "$RUNNER"

{
  printf 'ALEXA_KEEPALIVE_MODE=%q\n' "$MODE"
  printf 'ALEXA_KEEPALIVE_DURATION=%q\n' "$DURATION"
  printf 'ALEXA_KEEPALIVE_FREQUENCY=%q\n' "$FREQUENCY"
  printf 'ALEXA_KEEPALIVE_AMPLITUDE=%q\n' "$AMPLITUDE"
  printf 'ALEXA_KEEPALIVE_VOLUME=%q\n' "$VOLUME"
  if [[ -n "$AUDIO_FILE" ]]; then
    printf 'ALEXA_KEEPALIVE_AUDIO_FILE=%q\n' "$AUDIO_FILE"
  fi
} > "$CONFIG"
/bin/chmod 0644 "$CONFIG"

RUNNER_XML="$(xml_escape "$RUNNER")"
OUT_LOG_XML="$(xml_escape "$LOG_DIR/stdout.log")"
ERR_LOG_XML="$(xml_escape "$LOG_DIR/stderr.log")"
LABEL_XML="$(xml_escape "$LABEL")"

cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>$LABEL_XML</string>

  <key>ProgramArguments</key>
  <array>
    <string>$RUNNER_XML</string>
  </array>

  <key>RunAtLoad</key>
  <true/>

  <key>StartInterval</key>
  <integer>$INTERVAL</integer>

  <key>StandardOutPath</key>
  <string>$OUT_LOG_XML</string>

  <key>StandardErrorPath</key>
  <string>$ERR_LOG_XML</string>
</dict>
</plist>
PLIST

UID_NUMBER="$(/usr/bin/id -u)"

if /bin/launchctl print "gui/$UID_NUMBER/$LABEL" >/dev/null 2>&1; then
  /bin/launchctl bootout "gui/$UID_NUMBER/$LABEL" >/dev/null 2>&1 || true
fi

if ! /bin/launchctl bootstrap "gui/$UID_NUMBER" "$PLIST" 2>/dev/null; then
  /bin/launchctl load "$PLIST"
fi

/bin/launchctl enable "gui/$UID_NUMBER/$LABEL" >/dev/null 2>&1 || true
/bin/launchctl kickstart -k "gui/$UID_NUMBER/$LABEL" >/dev/null 2>&1 || true

echo "Installed $LABEL."
echo "Interval: ${INTERVAL}s"
echo "Config: $CONFIG"
echo "Logs: $LOG_DIR"
