#!/usr/bin/env bash
#
# Claude Code Windows Notification - One-click Installer
# https://github.com/Agwave/claude-code-win-notify
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/Agwave/claude-code-win-notify/main/install.sh | bash
# Or:
#   git clone https://github.com/Agwave/claude-code-win-notify.git
#   cd claude-code-win-notify && bash install.sh

set -euo pipefail

# ── Colors & formatting ──────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

info()    { echo -e "${BLUE}[INFO]${NC} $*"; }
success() { echo -e "${GREEN}[OK]${NC} $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $*"; }
error()   { echo -e "${RED}[ERROR]${NC} $*"; }

# ── Detect environment ───────────────────────────────────────────────
detect_wsl() {
    if grep -qi microsoft /proc/version 2>/dev/null; then
        return 0  # is WSL
    fi
    if [[ -n "${WSL_DISTRO_NAME:-}" ]]; then
        return 0
    fi
    return 1  # not WSL
}

get_windows_username() {
    # Try multiple methods to get Windows username
    local win_user=""

    # Method 1: cmd.exe
    win_user=$(cmd.exe /c 'echo %USERNAME%' 2>/dev/null | tr -d '\r\n')
    if [[ -n "$win_user" ]]; then
        echo "$win_user"
        return
    fi

    # Method 2:powershell.exe
    win_user=$(powershell.exe -Command '$env:USERNAME' 2>/dev/null | tr -d '\r\n')
    if [[ -n "$win_user" ]]; then
        echo "$win_user"
        return
    fi

    # Method 3: USERPROFILE fallback
    local userprofile
    userprofile=$(cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r\n' | sed 's|\\|/|g')
    if [[ "$userprofile" == /mnt/c/Users/* ]]; then
        echo "$userprofile" | sed 's|/mnt/c/Users/||'
        return
    fi

    return 1
}

# ── Get script directory (for local install) ─────────────────────────
get_script_dir() {
    local script_path
    script_path=$(readlink -f "${BASH_SOURCE[0]}" 2>/dev/null || realpath "${BASH_SOURCE[0]}" 2>/dev/null || echo "${BASH_SOURCE[0]}")
    dirname "$script_dir"
}

# ── Install notification script ──────────────────────────────────────
install_notification_script() {
    local win_user="$1"
    local source_script="$2"
    local target_dir="/mnt/c/Users/${win_user}/.claude/hooks"
    local target_file="${target_dir}/windows-notification.ps1"

    info "Installing notification script to Windows side..."
    info "  Target: C:\\Users\\${win_user}\\.claude\\hooks\\windows-notification.ps1"

    mkdir -p "$target_dir"
    cp "$source_script" "$target_file"

    success "Notification script installed."
}

# ── Configure Claude Code hooks ──────────────────────────────────────
configure_hooks() {
    local win_user="$1"
    local settings_file="${HOME}/.claude/settings.json"
    local ps1_win_path="C:\\Users\\${win_user}\\.claude\\hooks\\windows-notification.ps1"

    info "Configuring Claude Code hooks..."
    info "  Settings: ${settings_file}"

    # Hook commands
    local stop_cmd="powershell.exe -ExecutionPolicy Bypass -File \"${ps1_win_path}\" -Title \"Claude Code\" -Message \"任务已完成\""
    local perm_cmd="powershell.exe -ExecutionPolicy Bypass -File \"${ps1_win_path}\" -Title \"Claude Code\" -Message \"需要权限审批\""
    local idle_cmd="powershell.exe -ExecutionPolicy Bypass -File \"${ps1_win_path}\" -Title \"Claude Code\" -Message \"等待你的输入\""

    # Use Python to manipulate JSON (available on virtually all systems)
    python3 - "$settings_file" "$stop_cmd" "$perm_cmd" "$idle_cmd" << 'PYEOF'
import json
import sys
import os

settings_file = sys.argv[1]
stop_cmd = sys.argv[2]
perm_cmd = sys.argv[3]
idle_cmd = sys.argv[4]

# Load existing settings or create new
if os.path.exists(settings_file):
    with open(settings_file, 'r') as f:
        try:
            settings = json.load(f)
        except json.JSONDecodeError:
            print(f"[WARN] Existing settings.json is invalid, creating backup", file=sys.stderr)
            os.rename(settings_file, settings_file + '.backup')
            settings = {}
else:
    settings = {}
    os.makedirs(os.path.dirname(settings_file), exist_ok=True)

# Initialize hooks if not present
if "hooks" not in settings:
    settings["hooks"] = {}

# Build our hooks
new_hooks = {
    "Stop": [
        {
            "hooks": [
                {
                    "type": "command",
                    "command": stop_cmd,
                    "timeout": 10
                }
            ]
        }
    ],
    "Notification": [
        {
            "matcher": "permission_prompt",
            "hooks": [
                {
                    "type": "command",
                    "command": perm_cmd,
                    "timeout": 10
                }
            ]
        },
        {
            "matcher": "idle_prompt",
            "hooks": [
                {
                    "type": "command",
                    "command": idle_cmd,
                    "timeout": 10
                }
            ]
        }
    ]
}

# Merge with existing hooks (preserve user's other hooks)
for event, hooks in new_hooks.items():
    if event in settings["hooks"]:
        # Event already exists — check if our hook is already there
        existing_commands = [
            h.get("command", "")
            for entry in settings["hooks"][event]
            for h in entry.get("hooks", [])
        ]
        new_commands = [
            h.get("command", "")
            for entry in hooks
            for h in entry.get("hooks", [])
        ]
        # Only add hooks whose commands aren't already present
        for entry in hooks:
            for h in entry.get("hooks", []):
                if h.get("command", "") not in existing_commands:
                    settings["hooks"][event].append(entry)
                    break
    else:
        settings["hooks"][event] = hooks

# Write back
with open(settings_file, 'w') as f:
    json.dump(settings, f, indent=2, ensure_ascii=False)
    f.write('\n')

print("Hooks configured successfully")
PYEOF

    success "Claude Code hooks configured."
}

# ── Test notification ─────────────────────────────────────────────────
test_notification() {
    local win_user="$1"
    local ps1_win_path="C:\\Users\\${win_user}\\.claude\\hooks\\windows-notification.ps1"

    echo ""
    info "Sending test notification..."
    powershell.exe -ExecutionPolicy Bypass -File "$ps1_win_path" \
        -Title "Claude Code" -Message "通知测试成功！" 2>/dev/null

    echo ""
    success "Done! Check your Windows notification area."
    echo ""
    echo "  You should see a popup: 'Claude Code - 通知测试成功！'"
    echo "  If you see it, the installation is working correctly."
}

# ── Main ──────────────────────────────────────────────────────────────
main() {
    echo ""
    echo -e "${BLUE}╔══════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║  Claude Code Windows Notification Installer      ║${NC}"
    echo -e "${BLUE}║  WSL2 → Windows native desktop notifications      ║${NC}"
    echo -e "${BLUE}╚══════════════════════════════════════════════════╝${NC}"
    echo ""

    # 1. Check if running in WSL
    if ! detect_wsl; then
        error "This installer is designed for WSL/WSL2 environments."
        error "For native Windows Claude Code, see: https://www.tonyisstark.com/5117.html"
        exit 1
    fi
    success "WSL environment detected."

    # 2. Get Windows username
    local win_user
    win_user=$(get_windows_username)
    if [[ -z "$win_user" ]]; then
        error "Could not detect Windows username."
        echo "  Please set it manually: export WIN_USER=YourUsername"
        exit 1
    fi
    success "Windows user: ${win_user}"

    # 3. Locate the notification script
    local script_dir
    script_dir=$(dirname "$(readlink -f "${BASH_SOURCE[0]}" 2>/dev/null || echo "$0")")
    local ps1_source="${script_dir}/windows-notification.ps1"

    if [[ ! -f "$ps1_source" ]]; then
        # If running via curl | bash, download the script first
        info "Downloading notification script..."
        ps1_source=$(mktemp /tmp/win-notify-XXXXXX.ps1)
        curl -fsSL "https://raw.githubusercontent.com/Agwave/claude-code-win-notify/main/windows-notification.ps1" \
            -o "$ps1_source"
        success "Downloaded to ${ps1_source}"
    fi

    # 4. Install
    install_notification_script "$win_user" "$ps1_source"
    configure_hooks "$win_user"

    # 5. Test
    test_notification "$win_user"

    # 6. Summary
    echo ""
    echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${GREEN}  Installation complete!${NC}"
    echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
    echo "  Triggers:"
    echo "    • Task completed   → '任务已完成'"
    echo "    • Permission needed → '需要权限审批'"
    echo "    • Waiting for input → '等待你的输入'"
    echo ""
    echo "  To verify: run a task in Claude Code, then switch to another window."
    echo "  You'll get a Windows desktop notification when it finishes."
    echo ""
    echo "  Uninstall: bash ${script_dir}/uninstall.sh"
    echo ""
}

main "$@"
