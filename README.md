# Claude Code Windows Notification

> Get native Windows desktop notifications from Claude Code running in WSL2

[![Windows](https://img.shields.io/badge/Windows-10%2F11-blue?logo=windows)](https://www.microsoft.com/windows)
[![WSL](https://img.shields.io/badge/WSL-2-green?logo=linux)](https://learn.microsoft.com/en-us/windows/wsl/)
[![License](https://img.shields.io/badge/license-MIT-blue)](./LICENSE)

🌐 **Language:** [English](./README.md) | [简体中文](./README_zh.md)

---

## The Problem

When using Claude Code in WSL2, you switch to other apps while it works on a long task... then forget to check it. Hours pass. Claude finished ages ago.

## The Solution

Native Windows desktop notifications (the same toast popups you get from other apps) when Claude Code:

- ✅ **Finishes a task** — "任务已完成"
- 🔐 **Needs your permission** — "需要权限审批"
- ⏳ **Is waiting for input** — "等待你的输入"

## One-Line Install

```bash
curl -fsSL https://raw.githubusercontent.com/Agwave/claude-code-win-notify/main/install.sh | bash
```

Or the manual way:

```bash
git clone https://github.com/Agwave/claude-code-win-notify.git
cd claude-code-win-notify
bash install.sh
```

## Requirements

- WSL2 (Windows Subsystem for Linux)
- Windows 10 or 11
- Claude Code installed in WSL2
- PowerShell (comes with Windows — no extra install needed)

## What It Does

1. Copies `windows-notification.ps1` to `C:\Users\<you>\.claude\hooks\`
2. Adds hooks to your `~/.claude/settings.json` (preserves existing config)

## Try It After Install

Run Claude Code, ask it to do something that requires permission, switch to another app — you'll get a Windows toast notification when it needs you.

## Uninstall

```bash
bash uninstall.sh
```

## How It Works

The PowerShell script uses **Windows 10/11's built-in Toast Notification API** — no extra modules or installs required. If Toast isn't available, it falls back to the classic Windows Forms balloon notification.

| Method | Requirements |
|--------|-------------|
| Toast Notification | Windows 10/11 (built-in) |
| Balloon Notification | .NET Windows Forms (built-in) |

## Notification Triggers

| Event | When | Message |
|-------|------|---------|
| `Stop` | Claude finishes responding | "任务已完成" |
| `permission_prompt` | Needs you to approve an action | "需要权限审批" |
| `idle_prompt` | Waiting 60s for your input | "等待你的输入" |

## Project Structure

```
claude-code-win-notify/
├── install.sh                  # One-click installer
├── uninstall.sh                # Remove hooks
├── windows-notification.ps1    # Notification script
├── README.md                   # English docs (this file)
└── README_zh.md                # Chinese docs
```

## Notes

- Hooks may only trigger with [Claude's official models](https://docs.anthropic.com/en/docs/claude-code/overview). Third-party model providers may not support them.
- Your existing `settings.json` is preserved — the installer only adds the hooks section.

## Credits

- Original tutorial: [托尼不是塔克](https://www.tonyisstark.com/5117.html)

## License

[MIT](./LICENSE)
