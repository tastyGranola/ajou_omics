# Codespaces + Claude Code

Creating a codespace from this repo installs the `claude` CLI and the Claude Code
VS Code extension automatically. Nothing to install by hand.

Pick one of the three auth paths below. The first two need no work from the
people using the codespace.

---

## Option A — repo-level secret (recommended; members do nothing)

A repo admin sets one secret and every collaborator's codespace is authenticated
on creation. No local machine, no per-person steps, no browser flow.

Repo → **Settings** → **Secrets and variables** → **Codespaces** → **New
repository secret**:

- Name: `ANTHROPIC_API_KEY`
- Value: a key from <https://platform.claude.com>

Use an API key here, not an OAuth token: `CLAUDE_CODE_OAUTH_TOKEN` from
`claude setup-token` is a single person's subscription credential, so sharing it
across a team misuses that individual plan. An API key bills the Console
organization, which is what team sharing is for.

Trade-off: one shared key means no per-user usage attribution and rotation hits
everyone at once. If that matters, invite members to the Console org instead and
use Option C.

## Option B — interactive sign-in (no admin needed, ~20 s per person)

How smooth this is depends on how you opened the codespace, not on whether you
use the extension or the CLI — both run the same loopback callback flow.

| Client | Callback behavior |
| --- | --- |
| VS Code Desktop attached to the codespace | `localhost:54545` is tunneled to your machine, so sign-in completes on its own |
| Browser (`github.dev`) | your browser's `localhost` is your own machine, not the codespace, so the callback can't arrive — you paste a code instead |

Steps either way:

1. Click the Claude icon in the VS Code sidebar and click **Sign in**, or run
   `claude` in the terminal and press `c` to copy the login URL.
2. Complete sign-in in the browser.
3. In the browser client, the browser ends up showing a code rather than
   returning you to the editor. Copy it and paste it at the
   `Paste code here if prompted` prompt.

Port 54545 is forwarded in `devcontainer.json` for the Desktop case. Forwarding
cannot fix the browser case — the redirect targets the literal `localhost` of
whatever machine the browser runs on, so it never reaches the container.

Credentials persist: `~/.claude` is a named volume with `CLAUDE_CONFIG_DIR`
pointed at it, so a sign-in survives stop/start *and* container rebuilds. Both
pieces matter — the OAuth account lives in `~/.claude.json`, which lands outside
the volume if `CLAUDE_CONFIG_DIR` isn't set.

## Option C — per-user secret

For per-user billing or attribution with no sign-in prompt. Each person does this
once, at <https://github.com/settings/codespaces> → **New secret**, repository
access = this repo:

- `ANTHROPIC_API_KEY` — their own Console key, or
- `CLAUDE_CODE_OAUTH_TOKEN` — from running `claude setup-token` on their local
  machine. Valid one year, requires a Pro, Max, Team, or Enterprise plan. The
  command prints the token once and saves it nowhere.

An OAuth token can only make model requests: no Remote Control sessions, no
claude.ai connectors. Locally configured MCP servers still work.

---

## If auth misbehaves

- **Sign-in seems to work but you're asked again next session.** The
  `~/.claude` volume is root-owned, so `.credentials.json` can't be written.
  `post-create.sh` chowns it at creation; if you hit this anyway, run
  `sudo chown -R "$(id -u):$(id -g)" "$CLAUDE_CONFIG_DIR"` and sign in again.
- **Browser sign-in hangs and never returns.** Expected in the browser client;
  use the code-paste in step 3 of Option B, or attach VS Code Desktop.
- **`invalid x-api-key` / a prompt to approve an API key you never set.** An
  empty `ANTHROPIC_API_KEY` is in the environment. Check `env | grep ANTHROPIC`;
  `unset ANTHROPIC_API_KEY` clears it for the session. Do not add
  `"${localEnv:...}"` credential entries to `remoteEnv` — an unset secret becomes
  an empty string there, which counts as a present credential.
- **Signed in to the wrong account, or a stale org.** `/status` shows the active
  credential and its precedence; `/logout` then sign in again.

Fastest way out of all of these: Option A. A repo secret means no interactive
login happens at all.

## Notes

`.devcontainer/post-create.sh` prints the detected auth method in the codespace
creation log, so a missing or misconfigured secret is visible immediately.

Precedence when several credentials are present: `ANTHROPIC_API_KEY` outranks
`CLAUDE_CODE_OAUTH_TOKEN`, which outranks an interactive `/login`. Don't set both
env vars.

`devcontainer.json` uses `mcr.microsoft.com/devcontainers/python:3.12`. Swap the
`image` line for the project's real toolchain when it settles, and keep the
`features` block order — Node is listed before the Claude Code feature because
that feature can fail to bootstrap Node on its own.
