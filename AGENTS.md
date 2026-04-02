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
