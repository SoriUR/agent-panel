# Agent Panel

A macOS menu bar app for people running AI coding agents (Claude Code, Codex). It keeps the Mac awake with the lid closed, shows agent status and usage limits, and can shut the Mac down when the agents finish.

![Agent Panel menu](docs/screenshot.png)

## Features

- **Keep awake with lid closed** — `pmset disablesleep`, so agents keep working in your backpack.
- **Keep awake when idle** — like `caffeinate -i`: the display sleeps, the Mac doesn't.
- **Agent status in the icon** — a gray dot while an agent is working, yellow when one is waiting for you (a permission dialog or a question). Works with Claude Code (terminal and the Code tab of Claude Desktop) and Codex.
- **Usage limits** — Claude and ChatGPT/Codex limits right in the menu, with time to reset.
- **Shut down when agents finish** — waits for all agents, subagents included, then a 1-minute quiet period and a 60-second countdown you can cancel.
- **Settings window** — pick limit providers, launch at login, remove the agent hooks in one click.
- **Russian and English** — Russian by default, switch to English in Settings.

## Install

Build from source (no releases yet). Requires macOS 13 or later and the Xcode Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/SoriUR/agent-panel.git && cd agent-panel && ./build.sh install
```

This installs `~/Applications/AgentPanel.app` and launches it. The administrator password is asked once, the first time a feature needs root (sleep with the lid closed, shutdown).

## How it works

- Agent hooks go into `~/.claude/settings.json` and `~/.codex/hooks.json`. All of them are async, so agents never wait for the app; existing hooks are kept and the file is backed up first.
- The hooks write small marker files to `~/.local/state/agent-panel`; the app watches that folder to draw the dot and decide when to shut down.
- Root rights come from one sudoers file, `/etc/sudoers.d/agent-panel`, that allows only the exact `pmset` and `shutdown` commands the app runs.
- Usage limits come from the same endpoints the Claude Code and Codex CLIs use, with their local logins. The app never refreshes tokens.

## Limitations

- Claude Desktop Cowork runs remotely: no status dot, and shutdown doesn't wait for it.
- Codex doesn't report its questions and plan approvals through hooks, so there is no yellow dot for them.
- Parallel tool calls may clear the yellow dot early.

## Uninstall

1. Settings → **Remove hooks**.
2. Quit Agent Panel and delete `~/Applications/AgentPanel.app`.
3. `sudo rm /etc/sudoers.d/agent-panel`

## Development

- `./build.sh` builds `build/AgentPanel.app`; `./build.sh install` also replaces the installed copy and relaunches it.
- The whole app is `main.swift`; the hook is `agent-hook.sh`, its marker contract is the comment at its top.
- All interface strings live in one table (`enum L` in `main.swift`), Russian and English side by side.

## License

MIT — see [LICENSE](LICENSE).
