#!/bin/bash
set -e

JARVIS_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG="$JARVIS_DIR/config/daemon.toml"
LOG="$JARVIS_DIR/logs/daemon.log"

# Parse config
CLOUD_HOST=$(grep 'cloud_host' "$CONFIG" | head -1 | sed 's/.*= *"//' | sed 's/".*//')
TOKEN=$(grep 'token' "$CONFIG" | head -1 | sed 's/.*= *"//' | sed 's/".*//')

if [ -z "$TOKEN" ]; then
  echo "[JARVIS] No token in config. Exiting." >> "$LOG"
  exit 1
fi

CLAUDE_WS_URL="wss://${CLOUD_HOST}/ws"

echo "[JARVIS] Daemon starting at $(date)" >> "$LOG"
echo "[JARVIS] Connecting to ${CLOUD_HOST}" >> "$LOG"

exec node -e "
const WebSocket = require('ws');
const { spawn } = require('child_process');
const fs = require('fs');

const WS_URL = 'wss://${CLOUD_HOST}/ws';
const TOKEN = '${TOKEN}';
const LOG = '${LOG}';
const WORK_DIR = '${JARVIS_DIR}';

function log(msg) {
  const line = '[' + new Date().toISOString() + '] ' + msg;
  fs.appendFileSync(LOG, line + '\n');
  console.log(line);
}

function connect() {
  log('Connecting to ' + WS_URL);
  const ws = new WebSocket(WS_URL, TOKEN);

  ws.on('open', () => {
    log('Connected to JARVIS Cloud');
    setInterval(() => {
      if (ws.readyState === WebSocket.OPEN) {
        ws.send(JSON.stringify({ type: 'heartbeat' }));
      }
    }, 30000);
  });

  ws.on('message', (data) => {
    try {
      const msg = JSON.parse(data.toString());
      if (msg.type === 'chat') {
        handleChat(ws, msg);
      }
    } catch (e) {
      log('Parse error: ' + e.message);
    }
  });

  ws.on('close', (code) => {
    log('Disconnected (code ' + code + '). Reconnecting in 5s...');
    setTimeout(connect, 5000);
  });

  ws.on('error', (err) => {
    log('WebSocket error: ' + err.message);
  });
}

function handleChat(ws, msg) {
  log('Chat from cloud: ' + msg.message.substring(0, 100));
  const child = spawn('claude', ['-p', msg.message, '--output-format', 'text'], {
    cwd: WORK_DIR,
    env: { ...process.env, ANTHROPIC_MODEL: 'claude-sonnet-4-20250514' },
    timeout: 120000,
  });

  let output = '';
  child.stdout.on('data', (chunk) => {
    output += chunk.toString();
    ws.send(JSON.stringify({ type: 'chat_stream', id: msg.id, delta: chunk.toString() }));
  });

  child.stderr.on('data', (chunk) => {
    log('Claude stderr: ' + chunk.toString());
  });

  child.on('close', (code) => {
    if (code === 0) {
      ws.send(JSON.stringify({ type: 'chat_done', id: msg.id }));
    } else {
      ws.send(JSON.stringify({ type: 'chat_response', id: msg.id, message: 'Something went wrong processing that request.' }));
    }
  });

  child.on('error', (err) => {
    log('Claude error: ' + err.message);
    ws.send(JSON.stringify({ type: 'chat_response', id: msg.id, message: 'Failed to run Claude: ' + err.message }));
  });
}

connect();
" 2>> "$LOG"
