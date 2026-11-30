# Changelog

All notable changes to `agentic-workstation` are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

> [!NOTE]
> For commit-level detail, see the [commit history](https://github.com/ulises-jeremias/agentic-workstation/commits/main).

---

<!-- markdownlint-disable MD024 -->
## [Unreleased]

### Added

- **Reproducible Creative Studio provisioning & setup (`dots-creative-setup`, `dots-creative-doctor --verify`)**:
  - Updated `run_onchange_48-install-creative-tooling.sh.tmpl` to install/upgrade pinned Python creative tools (`mcp-kdenlive==0.3.0`, `edge-tts==7.4.1`, `scenedetect==0.7.3`, `yt-dlp==2026.11.23`, `piper-tts==1.8.0`, and isolated `faster-whisper==1.2.1` + `creative-transcribe`) via `uv tool install --upgrade` (falling back to `pipx`), while checking the Arch/HorneroOS creative suite non-destructively.
  - Added standalone idempotent `dots-creative-setup` (`--dry-run`, `--verify`, `--rollback`, `--allowed-roots`, `--project-mcp`, `--skip-tools`, `--skip-plugin`, `--skip-mcp`) with timestamped `.bak-<timestamp>` backups before modifying JSON/TOML harness configs (`veasel`, `opencode`, `claude`, `codex`).
  - Enhanced `dots-creative-doctor` with `--verify`, Arch/HorneroOS package checks, Python tool checks, Creative Studio plugin/MCP wiring checks, and truthful `h264_nvenc` vs `libx264` fallback probes.
  - Added isolated unit/integration test `scripts/test-creative-tooling.sh` and updated `docs/CREATIVE_WORKSTATION.md`, `docs/wiki/CLI.md`, and `docs/wiki/PROFILES.md`.

- Optional `creative` profile/group: provisions ffmpeg, MLT/melt, Kdenlive
  and Blender plus the Kdenlive MCP (`mcp-kdenlive` via pipx) for Agent
  Toolkit Creative Studio, with a read-only `dots-creative-doctor`
  diagnostic (apps, MCP readiness, GPU/NVENC, PipeWire, capture portal,
  resources). Nothing is auto-configured and no recording is ever enabled.
  See `docs/CREATIVE_WORKSTATION.md`.


### Fixed

- **`creative-transcribe` PyAV `metadata_errors` decoding failure & CUDA fallback** — decode input media via `ffmpeg` (`-f f32le -acodec pcm_f32le -ac 1 -ar 16000 pipe:1`) into a NumPy `float32` array before calling `WhisperModel.transcribe(...)`, avoiding `faster-whisper`'s `av.open(..., metadata_errors="ignore")` call that fails on newer PyAV, and automatically fall back to CPU when `--device auto` lacks CUDA runtime libraries (e.g. `libcublas.so.12`); updated both `run_onchange_48-install-creative-tooling.sh.tmpl` and `dots-creative-setup`, plus `scripts/test-creative-tooling.sh`.

- **Privileged package installs** — removed non-interactive `sudo` prechecks that silently skipped installs when credentials were not cached. Package managers and AUR helpers now invoke their normal sudo prompt; failed privileged installs remain failures so chezmoi can retry them.

### Added

- **Arch Python tooling hook** — after pacman upgrades Python, a new hook runs `uv tool upgrade --all` for eligible users with installed uv tools, alongside the existing pipx reinstall hook. Upgrade errors remain visible and are recorded in the system journal.

## [1.7.1] — 2026-11-02

### Changed

- **Arch Linux AI agent installation** ([#231](https://github.com/ulises-jeremias/agentic-workstation/pull/231)) — uses the available AUR packages for Muse Code (`muse-code-bin`) and Pi (`pi-coding-agent-bin`) and verifies each installed command.

## [1.7.0] — 2026-11-02

### Added

- **Native Arch Linux AI agent installation** ([#230](https://github.com/ulises-jeremias/agentic-workstation/pull/230)) — AI coding agents now prefer configured pacman packages and then AUR packages through `yay` or `paru`. Remote, npm, and curl-based fallbacks stay disabled on Arch unless explicitly enabled. The installer supports Claude Code, OpenCode, GitHub Copilot CLI, Gemini CLI, and Codex packages where available, and reports unsupported package mappings for Muse and Pi.

- **LM Studio local inference setup** ([#220](https://github.com/ulises-jeremias/agentic-workstation/pull/220)) — Optional chezmoi setup for LM Studio and VRAM-aware model selections, with an RTX 3060 profile and a `dots-lmstudio` helper.

### Changed

- **Docs** — Toolkit-facing counts use floors and live inventory. Jira and Confluence are now bundled upstream capabilities in agent-toolkit, not workstation `skills-external/` packs.

- **Canonical V Agent Toolkit bootstrap** ([#206](https://github.com/ulises-jeremias/agentic-workstation/issues/206)) — chezmoi and `dots-skills install-toolkit` prefer Homebrew / AUR `agent-toolkit-bin` / GitHub Release V binaries, then `uv tool install --force 'agent-toolkit-cli>=1.11.0'` (V launcher wheel). Shared helper `home/dot_local/lib/agentic-workstation/install-agent-toolkit.sh`. Rollback via `AGENT_TOOLKIT_CLI_VERSION` / `AGENT_TOOLKIT_RELEASE`. Docs (`docs/AGENT_TOOLKIT.md`, `COMPATIBILITY.md`) updated. Workstation does not `import agent_toolkit`.

- **Thin-workstation cleanup — duplicate skills and `ui-ux-pro-max` removal** ([#197](https://github.com/ulises-jeremias/agentic-workstation/pull/197)) — `home/.chezmoidata/skills-registry.yaml` (and deployed `home/dot_local/share/agentic-workstation/skills-registry.yaml`) slimmed from 47 to **9** workstation-only entries; removed 16 cross-domain skills now in `agent-toolkit` (60 skills: `clickup-cli`, `github-cli-workflow`, `figma*`, `dbt-validation`, etc.), 21 `dots-workstation-*` delivery skills (`prd`, `trd`, `adr`, etc. → `agent-toolkit` `delivery/*`/`core/*`), and the third-party `ui-ux-pro-max` (`uipro-cli`) npm pack. Added `.chezmoiremove` on **every** target (`skills/`, `.claude/skills/`, `.agents/skills/`, `.config/muse/skills/`, `.config/opencode/skills/`, `.cursor/rules/`, `.windsurf/rules/`, `.pi/agent/skills/`) to delete legacy flat installs now at `skills-external/agent-toolkit/`. Updated docs `README.md` 52→60, `AGENTS.md` L1.5 52→60, `docs/SKILLS.md` thin tree + 60, `docs/AGENT_TOOLKIT.md` + `docs/ARCHITECTURE.md` 52→60 and new “Third-party boundary” (`plugins/` vs `skills-external/`), `docs/SKILL_INDEX.md` 21→20, `docs/COMPATIBILITY.md` regenerated thin, `docs/wiki/*` and `docs/AI_LAYER.md`. `home/.chezmoidata/profiles.yaml` `skills_productivity` drops `uipro-cli`.

## [1.6.0] — 2026-08-06

### Added

- **Agent Toolkit Swarms — tmux + Herdr provisioning** — Workstation now provisions Agent Toolkit Swarms dependencies: `tmux` + `Herdr` (brew→mise→`https://herdr.dev/install.sh` fallback) + `herdr integration install opencode` (idempotent). New installer `home/.chezmoiscripts/run_onchange_42-install-swarm-tooling.sh.tmpl`, profile group `swarm` (`install_group_swarm`) enabled for `technical`/`non-technical`/`ai`/`data` in `home/.chezmoidata/profiles.yaml` + questionnaire prompt `Install Agent Toolkit Swarms (tmux + Herdr)?` in `home/.chezmoi.toml.tmpl`, health checks in `home/dot_local/bin/executable_dots-doctor`, and docs `docs/SWARM_SETUP.md`, `docs/ARCHITECTURE.md`, `docs/AGENT_TOOLKIT.md`, `docs/PLATFORM_SUPPORT.md`, `docs/COMPATIBILITY.md` (`Workstation installs tools, Toolkit owns orchestration`).

### Added

- **Muse Code support (Meta, https://developer.meta.com/ai/products/muse-code/)** — Muse Code is now a first-class AI tool. `muse` CLI installs via `dev.meta.ai/install.sh` (opt-in `install_agent_muse_code`), questionnaire prompt `muse`, and `~/.config/muse/skills/<name>` + `.agents/skills` (universal) per Agent Skills spec (`muse skills import --from claude`). New Chezmoi symlinks `home/dot_config/muse/skills/symlink_*.tmpl` (21 skills), `home/dot_local/bin/executable_dots-skills` `TOOL_DIRS[muse-code]`, `scripts/validate-skills.sh` (muse-code in REQUIRED_TOOLS), `scripts/generate-compatibility.py` (new column Muse Code), `scripts/install-skills.sh/.ps1` (`--tool muse`, `install_for_muse`), `scripts/release-artifacts.json` (dots-workstation-agents-muse), and docs `AI_LAYER.md`, `PLATFORM_SUPPORT.md`, `SKILLS.md`, `README.md`, `COMPATIBILITY.md`.

## [1.3.0] — 2026-08-05

### Added

- **agent-toolkit integration** ([`docs/AGENT_TOOLKIT.md`](docs/AGENT_TOOLKIT.md)): agentic-workstation now delegates skill, agent persona, and profile distribution to [`agent-toolkit`](https://github.com/ulises-jeremias/agent-toolkit). During `chezmoi apply`, `run_onchange_45-install-ai-agents.sh.tmpl` installs `agent-toolkit-cli` (via uv/pipx/pip) and runs `agent-toolkit install` to deploy 52 skills across 9 domains, 16 agent personas, 10 loop templates, and 6 tool profiles before `dots-skills sync` runs. A new `dots-skills install-toolkit` subcommand provides the manual equivalent.
- New doc **`docs/AGENT_TOOLKIT.md`** — explains the two-repo model, what agent-toolkit provides, how chezmoi installs it, how `dots-skills` and `dots-loop` delegate to it, and the Claude Code Plugin Marketplace alternative path.

### Changed

- **`docs/ARCHITECTURE.md`** — added a "Three-layer model" section with a Mermaid diagram showing agentic-workstation (L1, machine provisioning) installing agent-toolkit (L1.5, capability distribution) which feeds project overlays (L3). The old skills architecture note is updated to reflect the new source hierarchy.
- **`docs/SKILLS.md`** — updated "Skill sources" table to include `agent-toolkit` as the primary source. Updated the `dots-skills` command reference to document `install-toolkit`. Added an installation callout at the top of the doc.
- **`docs/LOOPS.md`** — updated Quick Start to note that loop templates come from agent-toolkit and that `dots-loop` wraps `agent-toolkit loop`. Updated reference pattern table to match agent-toolkit's 10 loop templates.
- **`AGENTS.md`** — added a "Skills and agents" section explaining that agent-toolkit is the source of skills/agents/profiles, with install instructions and a pointer to `docs/AGENT_TOOLKIT.md`.
- **`home/dot_local/bin/executable_dots-skills`** — added `install-toolkit` subcommand: checks for `agent-toolkit`, installs `agent-toolkit-cli` via the best available installer (uv → pipx → pip3 → pip), runs `agent-toolkit install`, then calls `cmd_sync`.



- **Dev companion LLM policy** (`home/dot_local/share/dots-ai/dev-companion/runner/policy.py`): explicit allowlist/denylist/pinned-provider/pinned-model + **fail-closed `strict` mode**, composed from env vars (`DOTS_AI_DEVCOMPANION_LLM_ALLOWLIST`, `DOTS_AI_DEVCOMPANION_LLM_DENYLIST`, `DOTS_AI_DEVCOMPANION_LLM_PINNED_PROVIDER`, `DOTS_AI_DEVCOMPANION_LLM_PINNED_MODEL`, `DOTS_AI_DEVCOMPANION_LLM_STRICT`, `DOTS_AI_DEVCOMPANION_LLM_CONFIG`), an optional `~/.config/dots-ai/devcompanion-llm.json` and per-job `llm` overrides (job may only **restrict**, never widen). The runner now emits `llm_policy_applied` inside `result.json`, embeds the policy in the `plan.md` header, and appends a single-line JSON record to `~/.local/share/dots-ai/dev-companion/logs/llm-audit.log` (metadata only).
- New CLI subcommand **`dots-devcompanion llm-status [--job FILE] [--json]`** that shows the active policy and which provider would run **without invoking any model**. Exit code `1` when strict mode would block, `2` on policy violation, `0` otherwise.
- Unit tests for the policy and dispatcher under `home/dot_local/share/dots-ai/dev-companion/runner/tests/` (run with `python3 -m unittest tests.test_policy tests.test_dispatcher`).

### Changed

- **`LLMDispatcher`** (`runner/llm_dispatcher.py`) now respects `LLMPolicy`: providers are filtered/ordered by allowlist (preserving operator-specified order), pinned provider+model isolate the choice, denylist always wins, and strict mode returns the explicit `policy_no_provider_available` error instead of silently falling back to skeleton or another provider.
- **`dots_ai_devcompanion_runner.py`** writes `policy_violation` artifacts (exit code `2`) when a job tries to widen the global policy or when strict mode finds no allowed provider. Legacy `"llm": true|false` is still accepted; the new shape is `"llm": { "enabled": true, "allowlist": [...], "model": "...", "strict": true }`.
- Documentation overhaul: [`docs/DEV_COMPANION_LLM.md`](docs/DEV_COMPANION_LLM.md) now distinguishes **Default Mode** (dots-ai, OpenCode/big-pickle) from **Client-Restricted Mode** (allowlist + strict); cross-references added in `docs/wiki/DEV_COMPANION.md`, `docs/wiki/CLI.md`, `home/dot_local/share/dots-ai/dev-companion/README.md`, and `home/dot_local/share/dots-ai/skills/dots-ai-dev-companion/SKILL.md`. The **`dots-ai-assistant`** orchestration row mentions the policy gate. Cursor/Copilot guidance (no headless adapter today → use `--no-llm` skeleton + IDE) is documented explicitly.
- Renamed bundled skill **`workstation-triage`** → **`dots-ai-workstation-triage`** (directory, `skill.json`, symlinks under `~/.claude/skills/` / `~/.agents/skills/` / `~/.pi/agent/skills/` / `~/.windsurf/skills/`, `skill-catalog.yaml`, both `skills-registry.yaml` files, docs). Run **`dots-skills sync`** after `chezmoi apply`; stale `workstation-triage` symlinks are removed as **dangling** links at end of sync.
- **`dots-skills list`**: rewritten to use **one Python pass** over all skills instead of spawning `python3` per cell (was ~7 subprocesses per skill → very slow with many bundled + external skills). Output format unchanged; broken per-tool symlinks show as missing until `sync` cleans them.
- **`dots-skills sync`**: after creating links, removes **dangling** symlinks in each `TOOL_DIRS` target (leftover name after a rename or removal).
- **`home/.chezmoi.toml.tmpl`**: switched every prompt from `promptChoiceOnce`/`promptStringOnce` to `promptChoice`/`promptString`. Each prompt now always shows up on interactive `chezmoi init`, but the **default each prompt offers is your previously saved answer** (boolean values are coerced to `yes`/`no` via `ternary`). Previous behavior silently skipped any prompt whose value was already on disk, which felt like a "speed mode" that auto-pressed Enter for the user. `WORKSTATION_PROFILE=…` and the `--stdinisatty=false` non-interactive paths are unchanged. New raw multi-choice keys (`ai_agents_selection`, `editors_selection`, `vscode_extensions_selection`) are now persisted to `[data]` so re-init shows the previous comma-separated list as the default. Docs updated in [`docs/wiki/QUESTIONNAIRE.md`](docs/wiki/QUESTIONNAIRE.md).

### Added

- **Imported 10 curated skills** from [openai/skills](https://github.com/openai/skills) (`skills/.curated`, Apache-2.0) and adapted them to dots-ai conventions: `gh-address-comments`, `gh-fix-ci`, `linear`, `figma`, `figma-implement-design`, `figma-code-connect-components`, `figma-create-design-system-rules`, `figma-create-new-file`, `playwright-cli`, `jupyter-notebook`. Each skill ships its upstream `LICENSE.txt` plus a `NOTICE.txt` documenting dots-ai-side changes (Codex/`~/.codex` paths removed, `agents/openai.yaml` replaced with `skill.json`, vendor logo assets dropped, MCP setup made tool-agnostic). `playwright` was renamed to `playwright-cli` to disambiguate from `dots-ai-e2e-runner`. New MCP templates under `~/.local/share/dots-ai/mcp/{linear,figma}/`. New helper `dots-newnotebook` (wrapper for the bundled jupyter scaffolder). `skill-catalog.yaml` and both `skills-registry.yaml` files updated; symlink templates added for Claude Code, OpenCode (`~/.agents/`), and Windsurf.
- Bundled interactive Project Assessment skills for evidence intake, management unit scorecards, technical unit scorecards, and final assessment reports; scoring is evidence-based, tracks confidence/missing evidence, and routes final outputs through `dots-ai-output-handshake`
- Bundled atomic Best Practices skills for planning, development workflow, work items, bugs/incidents, meeting minutes, decisions, agreements, and spikes; all use default templates under `references/default-template.md` and route final outputs through `dots-ai-output-handshake`
- Bundled skills **`dots-ai-prd`**, **`dots-ai-trd`**, and **`dots-ai-adr`**: pointers to the dots-ai **Best Practices** ClickUp templates and ADR workflow (`skill-catalog.yaml` and `skills-registry.yaml` updated; delegation row added to `dots-ai-workflow-generic-project` SKILL)
- Bundled skills **`dots-ai-output-handshake`** (confirm where deliverables are stored + human review) and **`dots-ai-pr-fallback`** (default PR/MR body from ClickUp [Guidelines for Creating PRs](https://example.com/work-tracker) when a repo has no template); integrated with `github-cli-workflow`, `gitlab-cli-workflow`, and `dots-ai-dev-companion` delegation
- **Documentation overhaul (Phase 1–4)**:
  - Expanded wiki from 9 stub pages → 19 substantive pages with full content
  - README visual upgrade: hero section, for-the-badge badges, collapsible ToC, documentation index
  - 4 new ADRs: skills compatibility matrix, LLM provider abstraction, multi-tool portability, agentic harness three-layer architecture
  - Mermaid diagrams in ARCHITECTURE.md, SKILLS.md, DEV_COMPANION.md, MCP_TEMPLATES.md, AGENTIC_HARNESS.md
  - GitHub admonitions (`[!TIP]`, `[!NOTE]`, `[!IMPORTANT]`, `[!WARNING]`, `[!CAUTION]`) across all docs/
  - "See Also" cross-reference sections in all documentation files
  - `docs/README.md` documentation index with directory tree
  - Root `CHANGELOG.md` (this file)
  - 10 new wiki pages: SKILLS, DEV_COMPANION, LLM_PROVIDERS, AGENTIC_HARNESS, ARCHITECTURE, ADRS, WINDOWS, SECURITY, TROUBLESHOOTING, CHANGELOG
- Expanded 3 existing ADRs from skeleton to full format (Context bullets, Decision rationale, Positive/Negative consequences)

### Changed

- **`dots-doctor`**: prints a **system / workstation snapshot** before compliance checks (host, OS/kernel, WSL, locale, disk on `$HOME`, profile groups, bundled skill count, optional `chezmoi` source git, optional `~/.dots-ai-workspace` git ref, legacy `workflow-*` symlink sanity). New flags: `--issue` / `--paste` (Markdown for tickets), `--json` (single-line summary via `python3`), `--no-snapshot` (checks only). Docs: `docs/wiki/CLI.md`; **`dots-ai-workstation-triage`** skill updated (formerly `workstation-triage`).
- **`dots-doctor`**: **integrations** section — `~/.config/dots-ai/env.d` file names (dots-loadenv), `gh` / `clickup` / `glab` auth hints (no tokens), and profile-aware warnings for missing JIRA/Confluence env files; `--json` adds an `integrations` object.
- Standardized local apply examples on `chezmoi apply --source=. -c ~/.config/chezmoi/dots-ai.toml` and made `install.sh` use the same dedicated config file
- Moved GitHub CLI (`gh`) into the core workstation baseline with explicit apt repository bootstrap support
- Removed `neovim`/`nvim` from core workstation package and health-check requirements; the default editor fallback is now `vi`

### Fixed

- `docs/DEV_COMPANION_LLM.md` duplicate `#` title header removed
- `AGENTS.md` required docs list made into clickable links
- `docs/MULTI_AGENT_ORCHESTRATION.md` references made clickable
- `docs/REPOSITORY_GOVERNANCE.md` governance files made clickable

---

## [0.1.0] — Initial Release

### Added

- Bundled atomic Best Practices skills for planning, development workflow, work items, bugs/incidents, meeting minutes, decisions, agreements, and spikes; all use default templates under `references/default-template.md` and route final outputs through `dots-ai-output-handshake`
- Chezmoi-managed workstation AI layer for Linux, macOS, and Windows
- 20+ bundled AI skills with multi-tool compatibility (Claude Code, OpenCode, Cursor, Copilot CLI, Windsurf)
- 13+ specialized AI subagents for Claude Code, OpenCode, Cursor, and Windsurf
- Profile-driven installation: `full`, `basic`, `minimal`
- MCP server templates: GitHub, ClickUp, Notion, Slack, JIRA
- Dev companion with LLM-powered background runner and plan-only default
- `dots-*` CLI helpers: `dots-doctor`, `dots-skills`, `dots-devcompanion`, `dots-llm-server`, `dots-bootstrap`, `dots-sync-ai`, `dots-update-check`, `dots-loadenv`
- External skill packs via chezmoiexternal: JIRA Assistant (14 skills), Confluence
- CI pipeline: `validate-workstation`, `megalinter-v9`, `wiki-sync`, `security-scan`, `release-ai-assets`, pre-commit hooks
- Windows support with 3 installation modes: WSL2 (full), Git Bash (basic), Skills-only
- Architecture Decision Records: ADR-001 through ADR-003
- 15 documentation files under `docs/`
- GitHub Wiki sync from `docs/wiki/`
- Agentic harness framework with three-layer architecture (Infrastructure → Running Instance → Application)
- Client AI playbooks for generic workflow and workspace overlays

<!-- markdownlint-enable MD024 -->

---

[Unreleased]: https://github.com/ulises-jeremias/agentic-workstation/compare/v1.7.1...HEAD
[1.7.1]: https://github.com/ulises-jeremias/agentic-workstation/compare/v1.7.0...v1.7.1
[1.7.0]: https://github.com/ulises-jeremias/agentic-workstation/releases/tag/v1.7.0
[1.6.0]: https://github.com/ulises-jeremias/agentic-workstation/tree/v1.6.0
[1.3.0]: https://github.com/ulises-jeremias/agentic-workstation/releases/tag/v1.3.0
[1.2.0]: https://github.com/ulises-jeremias/agentic-workstation/releases/tag/v1.2.0
[0.1.0]: https://github.com/ulises-jeremias/agentic-workstation/commits/main
