# Claude Code Windows 通知

> 为 WSL2 中的 Claude Code 添加 Windows 原生桌面通知

[![Windows](https://img.shields.io/badge/Windows-10%2F11-blue?logo=windows)](https://www.microsoft.com/windows)
[![WSL](https://img.shields.io/badge/WSL-2-green?logo=linux)](https://learn.microsoft.com/zh-cn/windows/wsl/)
[![License](https://img.shields.io/badge/license-MIT-blue)](./LICENSE)

🌐 **语言:** [English](./README.md) | [简体中文](./README_zh.md)

---

## 痛点

在 WSL2 中使用 Claude Code 时，你让它执行一个耗时任务，然后切到其他窗口工作。等你想起来回去看的时候，才发现它早就完成了。

更离谱的是：你提了一个开发需求，切到其他软件了，好久之后发现它根本没动工，一直在等你授权。白白浪费时间和配额。

## 解决方案

让 Claude Code 通过 Windows 原生桌面通知（右下角气泡弹窗）来提醒你：

- ✅ **任务完成时** — "任务已完成"
- 🔐 **需要权限审批时** — "需要权限审批"
- ⏳ **等待你输入时** — "等待你的输入"

## 一键安装

```bash
curl -fsSL https://raw.githubusercontent.com/Agwave/claude-code-win-notify/main/install.sh | bash
```

或者手动安装：

```bash
git clone https://github.com/Agwave/claude-code-win-notify.git
cd claude-code-win-notify
bash install.sh
```

## 环境要求

- WSL2（Windows Subsystem for Linux）
- Windows 10 或 11
- 已在 WSL2 中安装 Claude Code
- PowerShell（Windows 自带，无需额外安装）

## 安装做了什么

1. 将 `windows-notification.ps1` 复制到 `C:\Users\<你的用户名>\.claude\hooks\`
2. 往 `~/.claude/settings.json` 中添加 hooks 配置（保留你原有的配置）

## 安装后测试

运行 Claude Code，让它执行一个需要权限的操作，然后切到别的窗口——当它需要你时，Windows 右下角会弹出通知气泡。

## 卸载

```bash
bash uninstall.sh
```

## 实现原理

PowerShell 脚本使用 **Windows 10/11 内置的 Toast 通知 API**——无需安装任何额外模块。如果 Toast 不可用，会自动回退到经典的 Windows Forms 气泡通知。

| 方式 | 依赖 |
|------|------|
| Toast 通知 | Windows 10/11（系统自带） |
| 气泡通知 | .NET Windows Forms（系统自带） |

## 通知触发时机

| 事件 | 触发条件 | 通知内容 |
|------|----------|---------|
| `Stop` | Claude 完成响应时 | "任务已完成" |
| `permission_prompt` | 需要你审批权限时 | "需要权限审批" |
| `idle_prompt` | 等待你输入超过 60 秒 | "等待你的输入" |

## 项目结构

```
claude-code-win-notify/
├── install.sh                  # 一键安装脚本
├── uninstall.sh                # 卸载脚本
├── windows-notification.ps1    # 通知脚本
├── README.md                   # 英文文档
└── README_zh.md                # 中文文档（本文件）
```

## 注意事项

- Hook 机制可能仅在 [Claude 官方模型](https://docs.anthropic.com/en/docs/claude-code/overview) 下生效，第三方模型可能不支持。
- 安装脚本会保留你现有的 `settings.json` 配置，只添加 hooks 部分。

## 致谢

- 原始教程：[托尼不是塔克](https://www.tonyisstark.com/5117.html)

## 许可证

[MIT](./LICENSE)
