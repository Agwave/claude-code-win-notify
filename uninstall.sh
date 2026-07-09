#!/usr/bin/env bash
#
# Claude Code Windows Notification - Uninstaller
#
# Removes the notification hooks from your Claude Code settings.

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

info()    { echo -e "${BLUE}[INFO]${NC} $*"; }
success() { echo -e "${GREEN}[OK]${NC} $*"; }
error()   { echo -e "${RED}[ERROR]${NC} $*"; }

settings_file="${HOME}/.claude/settings.json"

if [[ ! -f "$settings_file" ]]; then
    error "No settings.json found at ${settings_file}"
    exit 1
fi

info "Removing notification hooks from ${settings_file}..."

python3 - "$settings_file" << 'PYEOF'
import json
import sys
import os

settings_file = sys.argv[1]

with open(settings_file, 'r') as f:
    settings = json.load(f)

if "hooks" not in settings:
    print("No hooks found — nothing to remove.")
    sys.exit(0)

# Remove our specific hooks
removed = []

# Remove "Stop" hook
if "Stop" in settings["hooks"]:
    original_count = len(settings["hooks"]["Stop"])
    settings["hooks"]["Stop"] = [
        entry for entry in settings["hooks"]["Stop"]
        if not any(
            "windows-notification.ps1" in h.get("command", "")
            for h in entry.get("hooks", [])
        )
    ]
    if len(settings["hooks"]["Stop"]) < original_count:
        removed.append("Stop")
    if not settings["hooks"]["Stop"]:
        del settings["hooks"]["Stop"]

# Remove "Notification" hooks (permission_prompt, idle_prompt)
if "Notification" in settings["hooks"]:
    original_count = len(settings["hooks"]["Notification"])
    settings["hooks"]["Notification"] = [
        entry for entry in settings["hooks"]["Notification"]
        if not any(
            "windows-notification.ps1" in h.get("command", "")
            for h in entry.get("hooks", [])
        )
    ]
    if len(settings["hooks"]["Notification"]) < original_count:
        removed.append("Notification")
    if not settings["hooks"]["Notification"]:
        del settings["hooks"]["Notification"]

# Clean up empty hooks dict
if not settings["hooks"]:
    del settings["hooks"]

with open(settings_file, 'w') as f:
    json.dump(settings, f, indent=2, ensure_ascii=False)
    f.write('\n')

if removed:
    print(f"Removed hooks: {', '.join(removed)}")
else:
    print("No notification hooks found — nothing removed.")
PYEOF

success "Uninstall complete."
