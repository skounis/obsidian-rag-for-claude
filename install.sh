#!/usr/bin/env bash
# Install or update vault-search inside this folder.
# Creates python/ (Python for this app only), .venv/ (the app, from uv.lock)
# and index/. Needs uv: brew install uv
set -euo pipefail
APP_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$APP_DIR"

command -v uv >/dev/null || { echo "uv not found. Install it first: brew install uv"; exit 1; }

# Keep everything uv downloads inside this folder.
export UV_PYTHON_INSTALL_DIR="$APP_DIR/python"
export UV_CACHE_DIR="$APP_DIR/.uv-cache"
export UV_PYTHON_PREFERENCE=only-managed

PY_VERSION="3.12"
uv python install "$PY_VERSION"

if [ -f uv.lock ]; then
  uv sync --locked --python "$PY_VERSION"
else
  echo "No uv.lock yet: resolving and writing it (commit uv.lock afterwards)."
  uv sync --python "$PY_VERSION"
fi

mkdir -p index

if [ ! -f vault-search.env ]; then
  cp vault-search.env.example vault-search.env
  echo "Created vault-search.env: edit it to set the vault path and API key."
fi
chmod 600 vault-search.env

echo "Installed: $("$APP_DIR/.venv/bin/python" -c 'import importlib.metadata as m; print("obsidian-notes-rag", m.version("obsidian-notes-rag"))')"
