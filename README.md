# obsidian-rag-for-claude

**Let Claude search your Obsidian vault by meaning, not only by keyword.**

Claude is good at exploring files, but it has to guess the words you used. This project gives it a second way to look: describe what you remember, and it finds the notes that are about it, best match first.

This is a small wrapper around [obsidian-notes-rag](https://github.com/proofgeist/obsidian-notes-rag), which does the real work of indexing and searching. This project adds:

- **One folder** for the app, its settings, its own Python and the index
- **Pinned versions**, so an update happens only when you choose
- **One command**, `run.sh`, for both Claude and the terminal

It runs on macOS and is in daily use on one Mac. Other systems are untested.

## Privacy: read this first

- The index stays on your computer. Nothing listens on the network.
- **The text of your notes, and every search, is sent to OpenAI** to be turned into vectors. Check that you are allowed to share your notes before indexing work or client material.
- The passages Claude finds become part of your conversation with Claude.
- `index/` contains the text of your notes and `vault-search.env` contains your API key. Git ignores both. Keep it that way.

obsidian-notes-rag also supports local models through Ollama and LM Studio. Set `OBSIDIAN_RAG_PROVIDER` to use one. This setup has only been tested with OpenAI.

## What it looks like

> **You:** What did I write about finding time to draw?
>
> **Claude** searches by meaning and finds a journal page that never uses the word "draw": *"Twenty minutes with the sketchbook before breakfast. It works better than evenings."* It answers and names the note.

The example is made up, but this is the kind of question it is for.

## How it works

```mermaid
flowchart LR
  C[Claude desktop app] -->|starts, asks| R[run.sh serve<br/>local MCP server]
  V[(Vault<br/>Markdown files)] -->|read only| R
  R <-->|text to vectors| O[OpenAI<br/>embeddings]
  R <--> I[(index/<br/>SQLite)]
```

1. Indexing splits each note into passages and turns each passage into a vector, a list of numbers that stands for its meaning.
2. A question is turned into a vector too, and the closest passages come back.
3. Claude reads them and answers. It can still use its own keyword search alongside.

Obsidian doesn't need to be running.

## Install

You need macOS, [uv](https://docs.astral.sh/uv/) (`brew install uv`), the Claude desktop app and an OpenAI API key.

```bash
git clone https://github.com/skounis/obsidian-rag-for-claude.git ~/Apps/obsidian-rag-for-claude
cd ~/Apps/obsidian-rag-for-claude
./install.sh
```

Open `vault-search.env` and set your vault path (`OBSIDIAN_RAG_VAULT`) and your key (`OPENAI_API_KEY`). Give the key a low monthly budget limit.

`config.toml` lists the folders to leave out. It excludes `copilot/` by default, so change it to suit your vault before you index.

Build the index and try it:

```bash
./run.sh index
./run.sh stats
./run.sh search "what did I think about learning to draw"
```

As a guide, about 1,800 notes took just under half an hour and cost a few cents at most.

## Connect Claude

1. Quit the Claude desktop app completely. It rewrites its settings file while it runs.
2. Open `~/Library/Application Support/Claude/claude_desktop_config.json` and add the `vault-search` entry from [`claude-config.example.json`](claude-config.example.json). Use the full path to `run.sh`, because `~` doesn't work there.
3. Open Claude again. **vault-search**, the name Claude uses for this tool, should show as running in the developer settings.

This also covers Code sessions in the desktop app. If you use the `claude` command in a terminal, run this as well:

```bash
claude mcp add -s user vault-search -- "$HOME/Apps/obsidian-rag-for-claude/run.sh" serve
```

Claude gets six tools: `search_notes`, `get_similar`, `get_note_context`, `get_note_graph`, `get_stats` and `reindex`.

## Getting good answers

Search by meaning is good at topics and half-remembered ideas. It is weak at names and exact terms, where plain keyword search does better. It helps to tell Claude so, for example in your project instructions:

> Use `search_notes` for topics and ideas. Use keyword search for names and exact terms. When unsure, use both, and cite the note.

Don't judge a result by its score alone. In my vault, 0.55 or more is usually on topic, but when I asked in very different words from the note, the right one often scored only 0.3 to 0.45. Look at the first ten results and read the text.

## Keep the index fresh

The index doesn't update itself. After you change notes, run one of these:

| Command | What it does |
| --- | --- |
| `./run.sh index --path-filter "Journal/"` | Re-indexes one folder. The quickest way to catch up |
| `./run.sh index` | Re-indexes every note |
| `./run.sh index --clear` | Rebuilds from nothing. Use it after deleting notes or excluding a folder, because the other two keep old passages |
| `./run.sh watch` | Follows changes while it runs. It doesn't catch up on earlier changes and ignores the exclusions in `config.toml` |

Run only one at a time. Avoid the `install-service` command of obsidian-notes-rag here: it doesn't pass on the API key from `vault-search.env`.

## What is in the folder

| Path | What it is | In git |
| --- | --- | --- |
| `run.sh` | Loads your settings and runs the tool | yes |
| `install.sh` | Creates everything below that isn't in git | yes |
| `pyproject.toml`, `uv.lock` | The pinned versions | yes |
| `config.toml` | Folders to leave out | yes |
| `vault-search.env.example`, `claude-config.example.json` | Templates | yes |
| `vault-search.env` | Your settings and API key | **no** |
| `index/` | The search index, with note text | **no** |
| `python/`, `.venv/`, `.uv-cache/` | Python, the installed tool, downloads | no |

Outside the folder there are only `uv`, the entry in Claude's settings, and a link to `config.toml` in `~/Library/Application Support/obsidian-notes-rag/`.

## Update

1. Change the version of `obsidian-notes-rag` in `pyproject.toml`.
2. Run `uv lock`, then `./install.sh`.
3. Try a search, then restart Claude.

## Remove

1. Delete the `vault-search` entry from Claude's settings and restart Claude. If you added it for the terminal, run `claude mcp remove vault-search -s user`.
2. Delete `~/Library/Application Support/obsidian-notes-rag/config.toml`.
3. Delete the `obsidian-rag-for-claude` folder.
4. Revoke the OpenAI key.

## When something goes wrong

| Problem | Try this |
| --- | --- |
| Claude doesn't show vault-search | Check that the settings file is valid JSON and uses the full path. Quit Claude completely and reopen it |
| "Not installed" | Run `./install.sh` |
| Error 401 from OpenAI | Check the key in `vault-search.env`, then restart Claude |
| Recent notes don't come up | Refresh the index, as above |
| It doesn't work from your phone | The computer must be awake, with the Claude app open |

## Credits and licence

The search itself is the work of the [obsidian-notes-rag](https://github.com/proofgeist/obsidian-notes-rag) authors (MIT licence). This wrapper is licensed under the [Apache License 2.0](LICENSE).
