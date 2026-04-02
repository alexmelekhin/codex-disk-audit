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
