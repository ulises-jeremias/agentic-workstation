# Creative Workstation

Optional machine provisioning for AI-assisted creative production
(video, motion, image, audio) with Agent Toolkit Creative Studio.

**Layering:** this repository (L1) only makes applications available and
wires creative MCP targets safely on request. Skills, MCP registry entries,
agent definitions, and workflows live in
[agent-toolkit](https://github.com/ulises-jeremias/agent-toolkit)
(`agent-toolkit-creative-studio` product, ADR-046). Personal presets,
audio-interface routing, credentials, and project files are never overwritten.

## Enable

```bash
# Interactive: pick the `creative` profile, or `custom` + creative group
chezmoi init
# Unattended:
WORKSTATION_PROFILE=creative chezmoi init --force
chezmoi apply
```

The `creative` profile enables groups: `core`, `python`, `ai`,
`skills_productivity`, `creative`. The creative group
(`run_onchange_48-install-creative-tooling.sh.tmpl`) provisions:

1. **Core media packages** (when missing): `ffmpeg` (with `ffprobe`),
   `mlt` (`melt`), `kdenlive`, and `blender`. Package names are translated per
   manager (Arch `mlt`, Debian `melt`; Fedora users may need RPM Fusion for
   full ffmpeg/Kdenlive; Homebrew covers ffmpeg/Blender only).
2. **Arch/HorneroOS suite check**: checks presence of `kdenlive`, `mlt`,
   `ffmpeg`, `blender`, `gimp`, `krita`, `inkscape`, `obs-studio`, `reaper`,
   `sox`, `espeak-ng`, `wf-recorder`, `grim`, `slurp`, `imagemagick`, and
   `fluidsynth`, reporting any missing packages without forcing installs.
3. **Pinned Python creative tools** (via `uv tool install --upgrade`, falling
   back to `pipx` when `uv` is unavailable):
   - `mcp-kdenlive==0.3.0` (`kdenlive-mcp`)
   - `edge-tts==7.4.1` (`edge-tts`)
   - `scenedetect==0.7.3` (`scenedetect`)
   - `yt-dlp==2026.11.23` (`yt-dlp`)
   - `piper-tts==1.8.0` (`piper`)
   - `faster-whisper==1.2.1` (isolated `uv` venv + `~/.local/bin/creative-transcribe`)

## Setup & Multi-Harness Wiring (`dots-creative-setup`)

Run `dots-creative-setup` anytime to idempotently ensure Python tools, clone/update
the Creative Studio plugin checkout (`~/.local/share/agent-toolkit-creative-studio-src`),
link it into Veasel (`~/.local/share/veasel/plugin-links.json`), and safely wire
`kdenlive` MCP across detected harnesses (`~/.local/share/veasel/mcp-servers.json`,
`~/.config/opencode/opencode.json`, `~/.claude.json`, `~/.codex/config.toml`):

```bash
dots-creative-setup --dry-run                 # preview without touching files
dots-creative-setup --verify                  # apply + run dots-creative-doctor --verify
dots-creative-setup --allowed-roots ~/Videos  # restrict KDENLIVE_MCP_ALLOWED_ROOTS
dots-creative-setup --rollback                # restore latest .bak-<timestamp> backups
```

Before modifying any existing JSON or TOML configuration file,
`dots-creative-setup` checks whether the target entry already matches
(no-op when unchanged) and otherwise creates a timestamped `.bak-<YYYYmmddTHHMMSSZ>`
backup preserving file permissions. Existing servers, settings, and credentials
are always preserved.

## Diagnose & Verify (`dots-creative-doctor`)

```bash
dots-creative-doctor          # human report (tools, packages, encoders, MCP wiring)
dots-creative-doctor --json   # machine-readable report
dots-creative-doctor --verify # also verifies live kdenlive-mcp handshake + video encoder
kdenlive-mcp diagnose         # deep check from the MCP server itself
```

States follow ADR-046 (`available`, `unsupported`, …). Video encoding probes
check both `h264_nvenc` (NVIDIA hardware encode) and `libx264` (software
fallback) truthfully, advising `libx264` whenever `h264_nvenc` fails probe
encoding. Nothing here enables recording, streaming, or microphone access.

## Resource safety

Creative renders and local transcription/tool installs are heavy. Check
`dots-creative-doctor` resources (CPU/RAM/disk/GPU+NVENC) before long jobs
and bound them, for example:

```bash
systemd-run --user --scope -p MemoryMax=6G -p MemorySwapMax=0 \
  horneroctl studio jobs submit --adapter melt-render \
  --input edit.kdenlive --output final.mp4 --execute --yes
```

Do not copy GPU-specific tuning (e.g. the LM Studio group's RTX 3060
VRAM budget) to machines with different hardware; those values are
host-specific starting points, not universal settings.

## Disable / uninstall

Re-run `chezmoi init` without the creative group (stops future
provisioning; installed system packages remain yours to remove with
your package manager), run `dots-creative-setup --rollback` to restore
backed-up harness configs, `uv tool uninstall mcp-kdenlive` (or `pipx uninstall mcp-kdenlive`),
and unlink/remove the `agent-toolkit-creative-studio` plugin. Creative
projects and native editor files are never deleted.
