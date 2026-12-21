# vault-search

Semantic search over an Obsidian vault, served to Claude as a local MCP server.

This repo is a thin, reproducible wrapper around [obsidian-notes-rag](https://pypi.org/project/obsidian-notes-rag/): it pins the version, keeps the app, its settings and its index in **one folder**, and gives one entry point (`run.sh`) for Claude and for the terminal.

## How it works

```
Claude (any device) ──> Claude desktop app on this machine ──> run.sh serve (MCP server, stdio)
                                                                   │
                         vault .md files (read-only) ─────────────┤
                         OpenAI embeddings API (text → vectors) <─┤
                         index/ (SQLite + sqlite-vec, local) <────┘
```

- The Claude desktop app starts `run.sh` as a local MCP server. Nothing listens on the network.
- The server reads the vault's Markdown files directly. Obsidian does not need to be running.
- Note text and search queries are sent to OpenAI (`text-embedding-3-small`) to compute vectors. The vectors and chunk text are stored locally in `index/`.
- MCP tools exposed: `search_notes`, `get_similar`, `get_note_context`, `get_note_graph`, `get_stats`, `reindex`.

## Folder layout

| Path | What | In git |
| --- | --- | --- |
| `pyproject.toml`, `uv.lock` | App definition, pinned dependencies | yes |
| `install.sh` | Creates `python/`, `.venv/`, `index/` | yes |
| `run.sh` | Entry point: loads settings, runs `obsidian-rag` | yes |
| `vault-search.env.example` | Settings template | yes |
| `config.toml` | Indexer settings, e.g. excluded folders (no secrets). Linked from `~/Library/Application Support/obsidian-notes-rag/config.toml` by `install.sh` | yes |
| `claude-config.example.json` | Entry for Claude's MCP config | yes |
| `vault-search.env` | Your settings and API key (chmod 600) | **no** |
| `python/` | Python used only by this app | no |
| `.venv/` | The installed app | no |
| `index/` | Search index (contains note text) | **no** |
| `.uv-cache/` | uv download cache | no |

Outside this folder: `uv` itself (Homebrew), one entry in Claude's config file, and a symlink to `config.toml` in the tool's config dir.

## Install (macOS)

```bash
brew install uv
git clone <this repo> ~/Apps/vault-search
cd ~/Apps/vault-search
./install.sh
```

Then edit `vault-search.env`: set `OBSIDIAN_RAG_VAULT` and `OPENAI_API_KEY`.
Create the OpenAI key with a low monthly budget limit.

First run without `uv.lock`: `install.sh` resolves the dependencies and writes `uv.lock`. Commit it.

## Build the index

```bash
./run.sh index
./run.sh stats
./run.sh search "a test query"
```

A full index re-embeds the whole vault: a few minutes and a few cents for ~2,000 notes.

## Register in Claude (desktop app)

Add the `vault-search` entry from `claude-config.example.json` to
`~/Library/Application Support/Claude/claude_desktop_config.json`
(merge it into the existing file; use the absolute path, `~` is not expanded).
Quit Claude fully **before** editing (it rewrites this file while it runs), then reopen it. Settings → Developer (or Extensions) should list **vault-search · running**.

This covers the whole desktop app, including Code tab sessions. Only if you use the `claude` command in a terminal, also run
`claude mcp add -s user vault-search -- "$HOME/Apps/vault-search/run.sh" serve`.

## Keep the index fresh

- `./run.sh index` and the `reindex` MCP tool re-embed **everything** each time. Don't run two at once.
- `index` only adds and updates: chunks of deleted or newly excluded notes stay in the index. Use `./run.sh index --clear` to rebuild it clean (same cost as a normal full index).
- To exclude a folder, add patterns to `config.toml` (one per depth, see the comment there), then `./run.sh index --clear`.
- `./run.sh watch` updates changed files one by one, but only while it runs: it doesn't catch up on earlier changes, and it ignores the exclusions in `config.toml`.
- Don't use the tool's own `install-service`: it doesn't pass the OpenAI key from `vault-search.env`, and it writes files outside this folder.

## Update

1. Change the version in `pyproject.toml` (or run `uv lock --upgrade-package obsidian-notes-rag`).
2. `./install.sh`, test with `./run.sh search "..."`, commit `pyproject.toml` and `uv.lock`.
3. Restart Claude.

## Remove

1. Delete the `vault-search` entry from Claude's config and restart Claude.
2. If added: `claude mcp remove vault-search -s user`. Delete the `config.toml` link in `~/Library/Application Support/obsidian-notes-rag/`.
3. `rm -rf ~/Apps/vault-search`. Optionally `brew uninstall uv`.
4. Revoke the OpenAI key.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Claude doesn't list vault-search | Check the JSON is valid and the path is absolute; quit Claude fully and reopen |
| "vault-search is not installed" | `./install.sh` |
| Missing credentials / 401 from OpenAI | Check `OPENAI_API_KEY` in `vault-search.env`, then restart Claude |
| Results miss recent notes | `./run.sh index` or run `watch` |
| Search unavailable from other devices | The machine is asleep or the Claude app is closed |
