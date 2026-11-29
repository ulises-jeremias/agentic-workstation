#!/usr/bin/env bash
# test-creative-tooling.sh — isolated unit & integration tests for
# dots-creative-setup and dots-creative-doctor.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SETUP_BIN="${REPO_ROOT}/home/dot_local/bin/executable_dots-creative-setup"
DOCTOR_BIN="${REPO_ROOT}/home/dot_local/bin/executable_dots-creative-doctor"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

MOCK_BIN="${TMP}/mock-bin"
MOCK_HOME="${TMP}/home"
REAL_TARGET="${TMP}/real-kdenlive-mcp"
mkdir -p \
  "$MOCK_BIN" \
  "${MOCK_HOME}/.local/share/veasel" \
  "${MOCK_HOME}/.config/opencode" \
  "${MOCK_HOME}/.codex" \
  "${MOCK_HOME}/Videos/hornero-flagship" \
  "${MOCK_HOME}/project"

# Mock kdenlive-mcp as a regular target with a symlink in mock-bin (mirrors uv tool).
cat >"$REAL_TARGET" <<'PY'
#!/usr/bin/env python3
import json, sys

if len(sys.argv) > 1 and sys.argv[1] == "--version":
  print("kdenlive-mcp 0.3.0")
  sys.exit(0)
if len(sys.argv) > 1 and sys.argv[1] == "diagnose":
  print("ready")
  sys.exit(0)

for line in sys.stdin:
  line = line.strip()
  if not line:
    continue
  req = json.loads(line)
  method = req.get("method")
  if method == "initialize":
    print(json.dumps({"jsonrpc": "2.0", "id": req["id"], "result": {"serverInfo": {"name": "kdenlive-mcp"}}}), flush=True)
  elif method == "tools/list":
    print(json.dumps({"jsonrpc": "2.0", "id": req["id"], "result": {"tools": [{"name": "diagnose_environment"}, {"name": "inspect_project"}]}}), flush=True)
PY
chmod +x "$REAL_TARGET"
ln -sf "$REAL_TARGET" "${MOCK_BIN}/kdenlive-mcp"

cat >"${MOCK_BIN}/ffmpeg" <<'SH'
#!/usr/bin/env bash
if [[ ${1:-} == "-version" ]]; then
  echo "ffmpeg version n9.1"
  exit 0
fi
if [[ $* == *"-encoders"* ]]; then
  echo " V..... h264_nvenc"
  echo " V..... libx264"
  exit 0
fi
if [[ $* == *"h264_nvenc"* ]]; then
  exit 1
fi
if [[ $* == *"-f f32le"* && $* == *"pipe:1"* ]]; then
  if [[ $* == *"bad_input.wav"* ]]; then
    echo "bad_input.wav: Invalid data found when processing input" >&2
    exit 1
  fi
  printf '%s' "$*" >"${TMP_FFMPEG_ARGS:-/dev/null}"
  python3 -c 'import sys; sys.stdout.buffer.write(b"\x00\x00\x80\x3f" * 8)'
  exit 0
fi
exit 0
SH
chmod +x "${MOCK_BIN}/ffmpeg"

cat >"${MOCK_BIN}/ffprobe" <<'SH'
#!/usr/bin/env bash
echo "ffprobe version n9.1"
SH
chmod +x "${MOCK_BIN}/ffprobe"

cat >"${MOCK_BIN}/melt" <<'SH'
#!/usr/bin/env bash
echo "melt 7.42.0"
SH
chmod +x "${MOCK_BIN}/melt"

# Seed existing user configs with unrelated servers & credentials that must survive.
cat >"${MOCK_HOME}/.local/share/veasel/mcp-servers.json" <<'JSON'
{
  "servers": {
    "existing": {
      "transport": "stdio",
      "command": "echo",
      "args": [],
      "cwd": "",
      "env": {},
      "url": "",
      "headers": {}
    }
  }
}
JSON

cat >"${MOCK_HOME}/.config/opencode/opencode.json" <<'JSON'
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "custom": {
      "apiKey": "keep-me"
    }
  }
}
JSON

cat >"${MOCK_HOME}/.claude.json" <<'JSON'
{
  "oauthAccount": {"email": "keep@example.com"},
  "mcpServers": {
    "other": {"type": "stdio", "command": "true", "args": []}
  }
}
JSON
chmod 600 "${MOCK_HOME}/.claude.json"

cat >"${MOCK_HOME}/.codex/config.toml" <<'TOML'
model = "gpt-5"

[mcp_servers.node_repl]
command = "/usr/bin/node_repl"
TOML
chmod 600 "${MOCK_HOME}/.codex/config.toml"

ORIG_VEASEL="$(cat "${MOCK_HOME}/.local/share/veasel/mcp-servers.json")"
ORIG_OPENCODE="$(cat "${MOCK_HOME}/.config/opencode/opencode.json")"
ORIG_CLAUDE="$(cat "${MOCK_HOME}/.claude.json")"
ORIG_CODEX="$(cat "${MOCK_HOME}/.codex/config.toml")"

run_setup() {
  HOME="$MOCK_HOME" \
    XDG_DATA_HOME="${MOCK_HOME}/.local/share" \
    XDG_CONFIG_HOME="${MOCK_HOME}/.config" \
    VEASEL_DATA_DIR="${MOCK_HOME}/.local/share/veasel" \
    CODEX_HOME="${MOCK_HOME}/.codex" \
    CREATIVE_SETUP_TIMESTAMP="20261129T000001Z" \
    PATH="${MOCK_BIN}:/usr/bin:/bin" \
    bash "$SETUP_BIN" "$@"
}

# 1. Dry-run must not modify files or create backups.
run_setup --dry-run --skip-tools --skip-plugin --project-mcp "${MOCK_HOME}/project" >/dev/null
[[ "$(cat "${MOCK_HOME}/.local/share/veasel/mcp-servers.json")" == "$ORIG_VEASEL" ]]
[[ "$(cat "${MOCK_HOME}/.config/opencode/opencode.json")" == "$ORIG_OPENCODE" ]]
[[ "$(cat "${MOCK_HOME}/.claude.json")" == "$ORIG_CLAUDE" ]]
[[ "$(cat "${MOCK_HOME}/.codex/config.toml")" == "$ORIG_CODEX" ]]
[[ ! -e "${MOCK_HOME}/project/.mcp.json" ]]

# 2. Apply wiring with backups.
run_setup --skip-tools --skip-plugin --project-mcp "${MOCK_HOME}/project" >/dev/null

for f in \
  "${MOCK_HOME}/.local/share/veasel/mcp-servers.json.bak-20261129T000001Z" \
  "${MOCK_HOME}/.config/opencode/opencode.json.bak-20261129T000001Z" \
  "${MOCK_HOME}/.claude.json.bak-20261129T000001Z" \
  "${MOCK_HOME}/.codex/config.toml.bak-20261129T000001Z"; do
  [[ -f $f ]] || {
    echo "missing backup: $f" >&2
    exit 1
  }
done

# Validate schemas, preservation of existing keys, and symlink resolution for Veasel.
python3 - "$MOCK_HOME" "$REAL_TARGET" <<'PY'
import json, sys, tomllib
from pathlib import Path

home = Path(sys.argv[1])
real_target = sys.argv[2]
expected_root = str(home / "Videos" / "hornero-flagship")

veasel = json.loads((home / ".local/share/veasel/mcp-servers.json").read_text())
assert "existing" in veasel["servers"]
assert veasel["servers"]["kdenlive"]["command"] == real_target
assert not Path(veasel["servers"]["kdenlive"]["command"]).is_symlink()
assert veasel["servers"]["kdenlive"]["env"]["KDENLIVE_MCP_ALLOWED_ROOTS"] == expected_root

oc = json.loads((home / ".config/opencode/opencode.json").read_text())
assert oc["provider"]["custom"]["apiKey"] == "keep-me"
assert oc["mcp"]["servers"]["kdenlive"]["type"] == "local"
assert oc["mcp"]["servers"]["kdenlive"]["environment"]["KDENLIVE_MCP_ALLOWED_ROOTS"] == expected_root

claude = json.loads((home / ".claude.json").read_text())
assert claude["oauthAccount"]["email"] == "keep@example.com"
assert "other" in claude["mcpServers"]
assert claude["mcpServers"]["kdenlive"]["env"]["KDENLIVE_MCP_ALLOWED_ROOTS"] == expected_root

proj = json.loads((home / "project/.mcp.json").read_text())
assert proj["mcpServers"]["kdenlive"]["env"]["KDENLIVE_MCP_ALLOWED_ROOTS"] == expected_root

codex = tomllib.loads((home / ".codex/config.toml").read_text())
assert codex["model"] == "gpt-5"
assert "node_repl" in codex["mcp_servers"]
assert codex["mcp_servers"]["kdenlive"]["env"]["KDENLIVE_MCP_ALLOWED_ROOTS"] == expected_root
PY

# 3. Idempotent second run must not create new backups.
CREATIVE_SETUP_TIMESTAMP="20261129T000002Z" \
  HOME="$MOCK_HOME" \
  XDG_DATA_HOME="${MOCK_HOME}/.local/share" \
  XDG_CONFIG_HOME="${MOCK_HOME}/.config" \
  VEASEL_DATA_DIR="${MOCK_HOME}/.local/share/veasel" \
  CODEX_HOME="${MOCK_HOME}/.codex" \
  PATH="${MOCK_BIN}:/usr/bin:/bin" \
  bash "$SETUP_BIN" --skip-tools --skip-plugin --project-mcp "${MOCK_HOME}/project" >/dev/null

[[ ! -e "${MOCK_HOME}/.claude.json.bak-20261129T000002Z" ]]

# 4. Verify doctor --json --verify reports truthful NVENC failure + libx264 fallback + MCP handshake.
DOCTOR_JSON="$(
  HOME="$MOCK_HOME" \
    XDG_DATA_HOME="${MOCK_HOME}/.local/share" \
    XDG_CONFIG_HOME="${MOCK_HOME}/.config" \
    VEASEL_DATA_DIR="${MOCK_HOME}/.local/share/veasel" \
    CODEX_HOME="${MOCK_HOME}/.codex" \
    PATH="${MOCK_BIN}:/usr/bin:/bin" \
    bash "$DOCTOR_BIN" --json --verify
)"

python3 - "$DOCTOR_JSON" <<'PY'
import json, sys
d = json.loads(sys.argv[1])
assert d["encoders"]["h264_nvenc"] == "listed_but_failed", d["encoders"]
assert d["encoders"]["libx264"] == "functional", d["encoders"]
assert d["verify"]["mcp_handshake"] == "passed", d["verify"]
assert d["verify"]["mcp_tools_count"] == 2, d["verify"]
assert d["verify"]["passed"] is True, d["verify"]
wiring = {w["target"]: w["status"] for w in d["mcp_wiring"]}
assert wiring["veasel_mcp"] == "configured", wiring
assert wiring["opencode_mcp"] == "configured", wiring
assert wiring["claude_mcp"] == "configured", wiring
assert wiring["codex_mcp"] == "configured", wiring
PY

# 5. Rollback restores exact original pre-edit files.
run_setup --rollback 20261129T000001Z --project-mcp "${MOCK_HOME}/project" >/dev/null
[[ "$(cat "${MOCK_HOME}/.local/share/veasel/mcp-servers.json")" == "$ORIG_VEASEL" ]]
[[ "$(cat "${MOCK_HOME}/.config/opencode/opencode.json")" == "$ORIG_OPENCODE" ]]
[[ "$(cat "${MOCK_HOME}/.claude.json")" == "$ORIG_CLAUDE" ]]
[[ "$(cat "${MOCK_HOME}/.codex/config.toml")" == "$ORIG_CODEX" ]]

# 6. Verify creative-transcribe wrapper generation, syntax, CLI, and ffmpeg decode path.
TMPL_FILE="${REPO_ROOT}/home/.chezmoiscripts/run_onchange_48-install-creative-tooling.sh.tmpl"
python3 - "$SETUP_BIN" "$TMPL_FILE" <<'PY'
import re, sys
from pathlib import Path

setup_src = Path(sys.argv[1]).read_text(encoding="utf-8")
tmpl_src = Path(sys.argv[2]).read_text(encoding="utf-8")
pat = re.compile(r"cat >\"\$wrapper\" <<WRAPPER\n(.*?)\nWRAPPER", re.S)
m_setup = pat.search(setup_src)
m_tmpl = pat.search(tmpl_src)
assert m_setup and m_tmpl, "creative-transcribe WRAPPER block missing"
assert m_setup.group(1) == m_tmpl.group(1), "creative-transcribe wrapper drifted between setup and chezmoi template"
PY

STUB_PY="${TMP}/stub-site"
VENV_PY="${MOCK_HOME}/.local/share/creative-tools/faster-whisper/bin/python"
mkdir -p "$STUB_PY" "$(dirname "$VENV_PY")"

cat >"${STUB_PY}/numpy.py" <<'PY'
import struct

float32 = "float32"

class ndarray:
  def __init__(self, data):
    self._data = data
    self.size = len(data)
    self.shape = (len(data),)

  def copy(self):
    return ndarray(list(self._data))

def frombuffer(buf, dtype=None):
  count = len(buf) // 4
  vals = list(struct.unpack(f"<{count}f", buf[: count * 4]))
  return ndarray(vals)
PY

cat >"${STUB_PY}/faster_whisper.py" <<'PY'
from dataclasses import dataclass
import numpy as np

__version__ = "1.2.1"

@dataclass
class _Seg:
  start: float
  end: float
  text: str

@dataclass
class _Info:
  language: str
  duration: float

class WhisperModel:
  def __init__(self, model, device="auto", compute_type="int8"):
    self.model = model
    self.device = device
    self.compute_type = compute_type

  def transcribe(self, audio, language=None):
    assert isinstance(audio, np.ndarray), f"expected np.ndarray, got {type(audio)!r}"
    assert audio.size > 0
    if self.device == "auto" and language == "cuda_fallback_test":
      raise RuntimeError("Library libcublas.so.12 is not found or cannot be loaded")
    return ([_Seg(0.0, 1.25, " Hello world ")], _Info(language or "en", 1.25))
PY

cat >"$VENV_PY" <<PY
#!/usr/bin/env bash
export PYTHONPATH="${STUB_PY}\${PYTHONPATH:+:\${PYTHONPATH}}"
exec python3 "\$@"
PY
chmod +x "$VENV_PY"

cat >"${MOCK_BIN}/uv" <<'SH'
#!/usr/bin/env bash
exit 0
SH
chmod +x "${MOCK_BIN}/uv"

run_setup --skip-plugin --skip-mcp >/dev/null
WRAPPER_BIN="${MOCK_HOME}/.local/bin/creative-transcribe"
[[ -x $WRAPPER_BIN ]] || {
  echo "missing generated wrapper: $WRAPPER_BIN" >&2
  exit 1
}

python3 -m py_compile "$WRAPPER_BIN"
PATH="${MOCK_BIN}:/usr/bin:/bin" "$WRAPPER_BIN" --help >/dev/null
VERSION_OUT="$(PATH="${MOCK_BIN}:/usr/bin:/bin" "$WRAPPER_BIN" --version)"
[[ $VERSION_OUT == "creative-transcribe (faster-whisper 1.2.1)" ]]

FFMPEG_ARGS_FILE="${TMP}/ffmpeg.args"
SRT_OUT="$(
  TMP_FFMPEG_ARGS="$FFMPEG_ARGS_FILE" \
    PATH="${MOCK_BIN}:/usr/bin:/bin" \
    "$WRAPPER_BIN" "${TMP}/sample.mp4" --model tiny --language en --format srt -o -
)"
[[ $SRT_OUT == *"00:00:00,000 --> 00:00:01,250"* ]]
[[ $SRT_OUT == *"Hello world"* ]]
FFMPEG_ARGS="$(cat "$FFMPEG_ARGS_FILE")"
[[ $FFMPEG_ARGS == *"-f f32le -acodec pcm_f32le -ac 1 -ar 16000 pipe:1"* ]]

JSON_FILE="${TMP}/out.json"
PATH="${MOCK_BIN}:/usr/bin:/bin" "$WRAPPER_BIN" "${TMP}/sample.wav" --format json -o "$JSON_FILE"
python3 - "$JSON_FILE" <<'PY'
import json, sys
from pathlib import Path

d = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
assert d["language"] == "en"
assert d["segments"][0]["text"] == "Hello world"
PY

if PATH="${MOCK_BIN}:/usr/bin:/bin" "$WRAPPER_BIN" "${TMP}/bad_input.wav" 2>"${TMP}/err.txt"; then
  echo "expected creative-transcribe to fail on bad_input.wav" >&2
  exit 1
fi
grep -q "ffmpeg failed to decode" "${TMP}/err.txt"

FALLBACK_OUT="$(
  PATH="${MOCK_BIN}:/usr/bin:/bin" \
    "$WRAPPER_BIN" "${TMP}/sample.wav" --language cuda_fallback_test --format txt -o - 2>"${TMP}/fallback.err"
)"
[[ $FALLBACK_OUT == "Hello world" ]]
grep -q "falling back to cpu" "${TMP}/fallback.err"

echo "PASS: creative tooling setup, backups, idempotency, rollback, doctor --verify, and creative-transcribe ffmpeg decode"
