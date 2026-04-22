# JARVIS Daemon

The local daemon that connects your Mac to [JARVIS Cloud](https://avery-keller.net).

JARVIS (Just A Rather Very Intelligent System) is a personal AI assistant that runs Claude Code on your Mac, controlled from anywhere through a web dashboard.

## How It Works

```
You (phone/browser) → JARVIS Cloud → WebSocket → Daemon (your Mac) → Claude Code
```

The daemon runs as a macOS LaunchAgent, maintaining a persistent WebSocket connection to JARVIS Cloud. When you send a message from the web dashboard, it's routed to your Mac where Claude Code processes it locally using your Claude subscription.

## Quick Install

1. Sign up at [avery-keller.net](https://avery-keller.net)
2. Go to **Setup** to get your install command
3. Paste it in Terminal:

```bash
curl -fsSL https://avery-keller.net/install.sh | bash -s -- --token YOUR_TOKEN
```

The installer handles everything: daemon setup, Claude Code configuration, LaunchAgent, and verification.

## Requirements

- macOS
- Node.js 18+
- [Claude Code CLI](https://docs.anthropic.com/en/docs/claude-code) with an active Claude subscription (Pro, Max, Team, or Enterprise)

## What Gets Installed

| Path | Description |
|------|-------------|
| `~/jarvis/daemon.sh` | Main daemon script |
| `~/jarvis/CLAUDE.md` | JARVIS personality & identity config |
| `~/jarvis/config/daemon.toml` | Connection config (cloud host + token) |
| `~/jarvis/logs/` | Daemon logs |
| `~/Library/LaunchAgents/com.jarvis.daemon.plist` | Auto-start on login |

## Managing the Daemon

```bash
# Stop
launchctl bootout gui/$(id -u) ~/Library/LaunchAgents/com.jarvis.daemon.plist

# Start
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.jarvis.daemon.plist

# View logs
tail -f ~/jarvis/logs/daemon.log

# Uninstall
launchctl bootout gui/$(id -u) ~/Library/LaunchAgents/com.jarvis.daemon.plist
rm -rf ~/jarvis ~/Library/LaunchAgents/com.jarvis.daemon.plist
```

## Optional: Bring Your Own API Key

By default, JARVIS uses Claude Code with your Claude subscription. To use a Claude API key directly, edit `~/jarvis/config/daemon.toml`:

```toml
[claude]
mode = "api"
api_key = "sk-ant-..."
```

## License

MIT
