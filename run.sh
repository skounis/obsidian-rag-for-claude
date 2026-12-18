#!/usr/bin/env bash
# Entry point for vault-search. Loads vault-search.env, then runs obsidian-rag.
#   ./run.sh                 start the MCP server (what Claude calls)
#   ./run.sh index           full re-index (re-embeds the whole vault)
#   ./run.sh search "query"  search from the terminal
#   ./run.sh stats | watch | --help
set -euo pipefail
APP_DIR="$(cd "$(dirname "$0")" && pwd)"
ENV_FILE="$APP_DIR/vault-search.env"
BIN="$APP_DIR/.venv/bin/obsidian-rag"

[ -x "$BIN" ] || { echo "vault-search is not installed. Run ./install.sh" >&2; exit 1; }
[ -f "$ENV_FILE" ] || { echo "Missing $ENV_FILE. Copy vault-search.env.example and fill it in." >&2; exit 1; }

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a
export OBSIDIAN_RAG_DATA="${OBSIDIAN_RAG_DATA:-$APP_DIR/index}"

if [ $# -eq 0 ]; then set -- serve; fi
exec "$BIN" "$@"
