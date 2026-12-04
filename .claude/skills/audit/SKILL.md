---
name: audit
description: Runs the quality audit now, before the merge count is reached. Usage: /audit
disable-model-invocation: true
---

Run the quality audit early.

1. `<main>` is the first entry of `git worktree list --porcelain`.
2. Run the `auditor` subagent with `<main>`, and tell it the run is manual.
3. Show its reply as it is: the section header, the commit hash, the recommendation table, the pattern lines and the empty folders.
4. If it lists empty folders to ask about, ask me about each one and delete (`rmdir`) only those I OK.

The auditor writes and commits the section on main and never pushes, so this also resets the merge count. If it stops with a report, show that report and change nothing.
