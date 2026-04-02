# Codex disk audit project

This repository sets up a **safe project-scoped workflow** for OpenAI Codex CLI: the agent analyzes disk contents, produces a report, and does not use web search. Repo-specific behavior is configured through local `.codex/config.toml`, not through the global `~/.codex/config.toml`. Project config has higher priority than user config, but it applies only to **trusted projects**.

## Why this setup

This setup intentionally separates three layers:

1. **Project config** inside the repository — only the agent behavior for this task.
2. **AGENTS.md** inside the repository — persistent instructions for the agent. Codex reads `AGENTS.md` before starting work, so it is the right place for stable repo-specific rules.
3. **Dedicated `CODEX_HOME` outside the repository** — stores local authentication separately and is never committed to Git. If file-based credential storage is used, Codex keeps credentials in `auth.json` inside `CODEX_HOME`. That file must be treated as secret and must never be committed.

## Security model

For local Codex, the default model is intentionally restrictive. In practice, it is best to prefer `workspace-write` for normal local tasks and reserve full access only for tightly controlled containers. In this repository, the container is set up so that:

* the repository itself and the analyzed directory are mounted read-only;
* a separate `work/` directory remains writable only for the generated report;
* the agent runs in `workspace-write`, not in `danger-full-access`.

## Repository layout

```text
.
├── .codex/
│   └── config.toml
├── AGENTS.md
├── prompts/
│   └── disk_audit.md
├── work/
├── .gitignore
├── Dockerfile
└── README.md
```

## 1) Create project config

File `.codex/config.toml`:

```toml
web_search = "disabled"
```

This disables built-in web search **only for this project**, without changing the user's global Codex settings.

## 2) Create AGENTS.md

File `AGENTS.md`:

```md
# Disk audit rules

## Mission
Audit the mounted directory `./target` and produce a Markdown report.

## Hard constraints
- Treat `./target` as immutable evidence.
- Never modify, move, rename, chmod, chown, or delete anything under `./target`.
- Never write inside `./target`.
- Never modify repository files, except writing generated artifacts into `./work`.
- Do not use web search.
- Do not use MCP servers or external tools unless explicitly enabled by the user.

## Preferred workflow
- First map top-level structure and disk usage.
- Then identify the largest directories and files.
- Then identify obvious cleanup candidates: caches, build artifacts, stale downloads, old archives, logs, notebook checkpoints, tmp folders, abandoned virtualenvs, duplicate large artifacts if easy to confirm.
- Avoid expensive full-disk hashing unless clearly justified.

## Output
Produce a Markdown report with:
1. Executive summary
2. Largest directories
3. Largest files
4. Likely safe delete candidates
5. Risky delete candidates that require manual review
6. Restructuring recommendations
7. Prioritized next actions
```

`AGENTS.md` should contain stable project rules, not one-off commands.

## 3) Create the task prompt

File `prompts/disk_audit.md`:

```md
Audit the mounted directory `./target` recursively and create a Markdown storage report.

Important constraints:
- Treat `./target` as immutable evidence.
- Never modify, move, rename, or delete anything under `./target`.
- Never write inside `./target`.
- Never modify repository files, except writing generated artifacts into `./work`.
- Do not use web search.

Task:
1. Inspect the overall tree and storage distribution.
2. Identify the largest directories and files.
3. Identify likely cleanup candidates:
   - caches
   - build artifacts
   - temporary files
   - stale archives
   - old logs
   - notebook checkpoints
   - abandoned virtual environments
   - duplicate large files if easy to verify
4. Propose a better storage structure.

Output format:
- Executive summary
- Largest directories
- Largest files
- Likely safe deletions
- Review-before-delete items
- Restructuring recommendations
- Prioritized action plan
```

## 4) Add `.gitignore`

File `.gitignore`:

```gitignore
work/
.DS_Store
```

`work/` should not be committed: disk audit reports often contain sensitive paths, file names, archive names, dataset names, and local directory structure.

## 5) Add Dockerfile

File `Dockerfile`:

```dockerfile
FROM node:20-bookworm-slim

RUN npm i -g @openai/codex@latest

WORKDIR /repo
```

## 6) Prepare isolated Codex home outside the repo

This setup uses a **dedicated `CODEX_HOME`** in order to:

* avoid touching `~/.codex/config.toml`;
* avoid storing auth cache inside the repository;
* keep a separate file-based login cache that can be safely mounted into the container.

By default, Codex uses `~/.codex`, but the location can be overridden through `CODEX_HOME`.

### One-time setup on host

```bash
export CODEX_HOME="$HOME/.codex-disk-audit"
mkdir -p "$CODEX_HOME"

cat > "$CODEX_HOME/config.toml" <<'EOF'
cli_auth_credentials_store = "file"
EOF
```

## 7) Login with ChatGPT account

Codex CLI supports login through **ChatGPT OAuth**, **device authentication**, and status checking through `codex login status`.

### Browser login

```bash
export CODEX_HOME="$HOME/.codex-disk-audit"
codex login
codex login status
```

### Device-code login

Useful for headless or remote scenarios:

```bash
export CODEX_HOME="$HOME/.codex-disk-audit"
codex login --device-auth
codex login status
```

### Important

Never commit or publish:

```text
$CODEX_HOME/auth.json
```

That file contains access tokens and must be treated like a password.

## 8) Build the image

From the repository root:

```bash
docker build -t codex-disk-audit .
```

## 9) Run the audit container

Set the target directory through an environment variable and use that variable in the Docker bind mount.

```bash
mkdir -p work

export CODEX_HOME="$HOME/.codex-disk-audit"
export AUDIT_DIR=/mnt/ssd1/

docker run --rm -it \
  --read-only \
  --tmpfs /tmp:size=2g \
  --mount type=bind,src="$PWD",dst=/repo,readonly \
  --mount type=bind,src="$PWD/work",dst=/repo/work \
  --mount type=bind,src="$AUDIT_DIR",dst=/repo/target,readonly \
  --mount type=bind,src="$CODEX_HOME",dst=/root/.codex,readonly \
  --workdir /repo \
  codex-disk-audit \
  bash
```

The idea of this setup is:

* `/repo` is read-only;
* `/repo/work` is writable only for the result;
* `/repo/target` is the read-only directory being analyzed;
* `/root/.codex` is the read-only login cache.

## 10) Verify auth inside the container

Inside the container:

```bash
codex login status
```

If the status looks correct, the task can be executed.

## 11) Run Codex

Inside the container:

```bash
codex exec \
  --skip-git-repo-check \
  --sandbox workspace-write \
  --ask-for-approval never \
  -o /repo/work/report.md \
  "$(cat /repo/prompts/disk_audit.md)"
```

Why `workspace-write` is used here:

* it is the most practical low-friction mode for local work;
* it is better aligned with this task than `danger-full-access`;
* the analyzed directory is already mounted read-only, so the agent can inspect it but cannot modify it.

## 12) Expected output

After completion, the report will appear here:

```text
work/report.md
```

This file should usually **not be committed** to a public repository: it will likely contain local paths, directory structure, archive names, dataset names, and other private details.

## Operational notes

* Make sure the project is marked as **trusted** in Codex; otherwise, project-level `.codex/config.toml` may be ignored.
* If a second pass is needed, run an additional prompt on top of the first report and ask the agent to focus only on the highest-impact cleanup opportunities.
* If you want a stricter interactive workflow, replace `--ask-for-approval never` with `on-request`, but expect the agent to pause more often.

## What is intentionally not stored in this repo

This repository should **not** contain:

* `auth.json`
* API keys
* cookies or tokens
* real private disk audit reports
* screenshots or exports with private paths
* shell history containing sensitive commands
