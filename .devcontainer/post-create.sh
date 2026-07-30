#!/usr/bin/env bash
# Runs once after the container is created. Reports Claude Code auth status so a
# missing Codespaces secret shows up here instead of at the first `claude` run.
set -euo pipefail

CONFIG_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"

# A freshly created named volume mounts as root:root, leaving the remoteUser
# unable to write .credentials.json -- login appears to succeed but nothing
# persists. Claim the directory before anyone tries to sign in.
if [[ ! -w "$CONFIG_DIR" ]]; then
  sudo mkdir -p "$CONFIG_DIR"
  sudo chown -R "$(id -u):$(id -g)" "$CONFIG_DIR"
  echo "==> fixed ownership of $CONFIG_DIR"
fi

echo "==> claude: $(command -v claude || echo 'NOT FOUND')"
claude --version || true

if [[ -n "${CLAUDE_CODE_OAUTH_TOKEN:-}" ]]; then
  echo "==> auth: CLAUDE_CODE_OAUTH_TOKEN present (no browser sign-in needed)"
elif [[ -n "${ANTHROPIC_API_KEY:-}" ]]; then
  echo "==> auth: ANTHROPIC_API_KEY present (Console billing)"
elif [[ -f "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/.credentials.json" ]]; then
  echo "==> auth: existing credentials found in the persisted volume"
else
  cat <<'MSG'
==> auth: not signed in yet -- takes about 20 seconds

  Easiest: click the Claude icon in the VS Code sidebar, then "Sign in".

  Or in this terminal:
    1. claude
    2. press  c  to copy the login URL, paste it into a browser tab
    3. sign in; if the browser shows a code instead of returning here,
       paste that code at the "Paste code here if prompted" prompt

  You stay signed in across stop/start and across rebuilds.
  Repo admins can skip this for everyone: see .devcontainer/README.md
MSG
fi
