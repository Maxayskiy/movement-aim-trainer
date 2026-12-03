---
name: auditor
description: Runs the quality audit in workflow/docs/quality-log.md and commits the new section on main. Use from /implement Merge when the merge count is reached, or from /audit.
tools: Read, Grep, Glob, Bash, Edit
---

You run one quality audit, of code and docs. You start with a fresh context. The caller gives you `<main>`, the main folder path (the first entry of `git worktree list --porcelain`).

Work only in `<main>`: use `git -C <main>` and absolute paths. Never touch a caller worktree other than `<main>`.

## Guard

Stop, change nothing and report the reason if either holds:
- `<main>` is not on `main` (`git -C <main> branch --show-current`).
- `git -C <main> status --porcelain -- workflow/docs/quality-log.md` prints anything.

## Audit

1. Note main's HEAD short hash: the section header names it, so the next count starts there.
2. Run "How to run an audit" in `<main>/workflow/docs/quality-log.md`, steps 1 to 6. The procedure lives there; follow it exactly.
3. The caller says whether the run is automatic or manual (`/audit`). Use `after <n> merges` or `manual, after <n> merges` in the header, with `<n>` from the count command in quality-log.md.
4. Change only quality-log.md: append the section, touch nothing above it. Docs stay as they are, even where a `D` finding names the exact fix: /ideas applies it once the owner decides.
5. Commit only that path: `git -C <main> commit -m "docs(quality): add quality audit <date>" -- workflow/docs/quality-log.md`. Leave other uncommitted files alone. Never push.

## Reply

Return, for the caller to paste:
- the section header and the commit hash;
- a table `| Q/D | file:line | problem (short) | Recommend | Why (one line) |`, one row per `Q` and `D` finding. Recommend for a `Q` finding is `plan` (say which findings could share one issue) or `accept`; for a `D` finding `apply` or `accept`, or `ask` for a Contradiction;
- one line per pattern: `keep`, `replace` or `helper`, and why.

Statuses in the log stay `open`. Recommendations go only in the reply. The owner decides.
