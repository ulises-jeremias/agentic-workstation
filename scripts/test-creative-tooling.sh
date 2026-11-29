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

echo "PASS: creative tooling setup, backups, idempotency, rollback, and doctor --verify"
