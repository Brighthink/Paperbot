#!/bin/zsh
set -e

REPO_DIR="/Users/brighthink/Documents/01_Doctoral_Course/Paper_Review/Paper_bot"
APP_SUPPORT_DIR="$HOME/Library/Application Support/Paperbot"
LAUNCH_AGENT_DIR="$HOME/Library/LaunchAgents"
LOG_DIR="$HOME/Library/Logs/Paperbot"
STATE_DIR="$APP_SUPPORT_DIR"
OLD_LABEL="com.brighthink.paperbot.daily"
LABEL="com.brighthink.paperbot.daily.user"
SOURCE_PLIST_NAME="com.brighthink.paperbot.daily.plist"
PLIST_NAME="$LABEL.plist"
DOMAIN="gui/$(/usr/bin/id -u)"
SUPPRESS_ONCE_FILE="$STATE_DIR/suppress-run-once"

/bin/mkdir -p "$APP_SUPPORT_DIR" "$LAUNCH_AGENT_DIR" "$LOG_DIR"
/bin/cp "$REPO_DIR/scripts/run_paperbot_scheduled.sh" "$APP_SUPPORT_DIR/run_paperbot_scheduled.sh"
/bin/chmod 755 "$APP_SUPPORT_DIR/run_paperbot_scheduled.sh"
/bin/cp "$REPO_DIR/scripts/$SOURCE_PLIST_NAME" "$LAUNCH_AGENT_DIR/$PLIST_NAME"
/bin/chmod 644 "$LAUNCH_AGENT_DIR/$PLIST_NAME"

# Avoid a paperbot run just because the LaunchAgent is reloaded now.
/bin/date +%Y-%m-%d > "$SUPPRESS_ONCE_FILE"
trap '/bin/rm -f "$SUPPRESS_ONCE_FILE"' EXIT

/bin/launchctl disable "$DOMAIN/$OLD_LABEL" 2>/dev/null || true
/bin/launchctl bootout "$DOMAIN" "/Library/LaunchAgents/$OLD_LABEL.plist" 2>/dev/null || true
/bin/launchctl bootout "$DOMAIN" "$LAUNCH_AGENT_DIR/$OLD_LABEL.plist" 2>/dev/null || true
/bin/rm -f "$LAUNCH_AGENT_DIR/$OLD_LABEL.plist"
/bin/launchctl bootout "$DOMAIN" "$LABEL" 2>/dev/null || true
/bin/launchctl bootstrap "$DOMAIN" "$LAUNCH_AGENT_DIR/$PLIST_NAME"
/bin/sleep 2
