# CLI Helpers

> `dots-*` commands for workstation management, diagnostics, and AI tooling.

---

## Commands

| Command | Description |
|---------|-------------|
| `dots-doctor` | Health check — validates tools, directories, compliance, **swarm (tmux/herdr/agent-toolkit swarm doctor)**, plus **system snapshot**; use `--issue` / `--json` |
| `dots-skills list` | Show installed skills and their per-tool symlink status |
| `dots-skills sync` | Regenerate symlinks for all skills across AI tools |
| `dots-skills install-toolkit` | Install/upgrade canonical Agent Toolkit CLI (brew / AUR `agent-toolkit-bin` / GitHub / uv V launcher ≥1.11.0) then `agent-toolkit install` |
| `dots-skills install <name>` | Install a skill from the registry |
| `dots-devcompanion enqueue <id>` | Queue a background job for the LLM runner |
| `dots-devcompanion run-once` | Process the next queued job |
| `dots-loadenv` | Load environment variables from `~/.config/agentic-workstation/env.d/` |
| `dots-update-check` | Check if the local baseline is behind origin/main |
| `dots-bootstrap` | Re-run `chezmoi apply` with dry-run preview |
| `dots-workstation-audit` | Inventory AI tool installs, auth hints, and privacy/config metadata without printing secrets |
| `dots-security-audit` | Run shallow workstation security checks for sensitive permissions and baseline paths |
| `dots-creative-doctor` | Read-only Creative Studio diagnostics (apps, Arch packages, Python tools, `h264_nvenc` vs `libx264`, MCP wiring, `--verify` / `--json`) |
| `dots-creative-setup` | Idempotent Creative Studio setup: Python tools (`uv tool`/pipx), plugin checkout + Veasel link, multi-harness `kdenlive` MCP wiring (`--dry-run`, `.bak-*`, `--rollback`) |
| `agent-toolkit swarm doctor` | **Toolkit-owned** swarm health check (run after `dots-doctor`) |
| `agent-toolkit swarm start --recipe pair --ui herdr\|tmux --runner opencode "Task"` | **Toolkit-owned** swarm orchestration — starts a swarm. Workstation only provisions `tmux`/`herdr`/`herdr integration install opencode` |
| `herdr` | Herdr app UI; `herdr integration install opencode` ensures OpenCode integration; `herdr integration list --json` to verify |

> **Workstation installs tools, Toolkit owns orchestration.** `dots-doctor` checks `tmux -V`, `herdr --version`, `herdr integration list --json`; `agent-toolkit swarm doctor` and `agent-toolkit swarm start --recipe pair` are owned by Toolkit (see [SWARM_SETUP](../../docs/SWARM_SETUP.md)).

---

## Common workflows

### Validate your setup

```bash
dots-doctor
dots-doctor --json | jq
agent-toolkit swarm doctor
herdr integration list --json | jq
```

Checks: installed commands, expected directories, compliance status, **swarm (tmux/herdr/herdr integration)**. Default output includes host/OS/disk/profile context, **integrations** (`env.d` file names, `gh` / `clickup` / `glab` auth — no secrets); `dots-doctor --issue` emits Markdown for issues; `dots-doctor --json` prints one JSON line (needs `python3`). When `install_group_swarm=true`, `tmux` missing is a failure and `herdr` missing is a warning (tmux fallback); when `false`, `herdr` missing is not a failure.

### Work with Agent Toolkit Swarms

```bash
herdr                                          # start Herdr app
herdr integration install opencode             # idempotent OpenCode integration
agent-toolkit swarm doctor                     # toolkit-level check
agent-toolkit swarm start --recipe pair --ui herdr --runner opencode "Implement X"
agent-toolkit swarm start --recipe pair --ui tmux --runner opencode "Implement X"
# See toolkit: agent-toolkit swarm --help
```

> **Workstation installs tools, Toolkit owns orchestration.** See [SWARM_SETUP](../../docs/SWARM_SETUP.md).

### Update to latest baseline

```bash
dots-update-check    # check for changes
chezmoi update      # pull + apply
dots-doctor          # verify
```

### Manage skills

```bash
dots-skills install-toolkit   # brew / AUR / GitHub / uv V launcher, then agent-toolkit install
dots-skills list              # show all skills
dots-skills sync              # regenerate symlinks
dots-skills install jira      # install optional third-party skill
```

### Run a dev companion job

```bash
dots-devcompanion enqueue my-task    # queue a job
dots-devcompanion run-once           # process next job
```

### Check integrations

```bash
dots-loadenv
dots-doctor
gh auth status
clickup auth status
glab auth status
```

### Audit AI tools and workstation security

```bash
dots-workstation-audit --issue
dots-workstation-audit --json
dots-security-audit --issue
dots-security-audit --json
```

`dots-workstation-audit` reports safe metadata for local AI tools such as Claude Code, Cursor, GitHub Copilot, OpenCode, Codex, Windsurf, and Gemini. It never prints token values, raw auth files, prompt history, chat logs, or memory contents. Vendor subscription details are best-effort locally; authoritative plan ownership usually requires the vendor's admin console or API.

`dots-security-audit` runs low-noise checks for sensitive file permissions, AI auth file permissions, and expected agentic-workstation directories. Deep secret scanning is skipped by default.

---

**Technical context:** [`docs/README.md`](https://github.com/ulises-jeremias/agentic-workstation/blob/main/docs/README.md)
