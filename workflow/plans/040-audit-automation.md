# Automatic quality audit every 10 merges
Issue: #40
Status: merged (99c1414, 2026-12-02); review r2 ready to merge

Tooling only, about half a day. Today the audit in `workflow/docs/quality-log.md` runs by hand at each phase gate. This plan runs it automatically every 10 merges through an `auditor` subagent, keeps a manual `/audit` for early runs, and makes /ideas surface what the owner still has to decide. No game code changes.

## Behaviour

### The auditor subagent
1. New `.claude/agents/auditor.md`. Front matter: `name: auditor`, a description (runs the quality audit in workflow/docs/quality-log.md and commits the new section on main), `tools: Read, Grep, Glob, Bash, Edit`. No `model:` line (the audit is judgement work; it inherits the caller's model).
2. Input: the main folder path (`<main>`, the first entry of `git worktree list --porcelain`). It works only in `<main>` (`git -C <main>`, absolute paths), never in the caller's worktree. It stops and reports, changing nothing, if `<main>` isn't on `main`, or if `workflow/docs/quality-log.md` already has uncommitted changes there (`git -C <main> status --porcelain -- workflow/docs/quality-log.md` is not empty).
3. It runs "How to run an audit" in quality-log.md exactly (scope, context, check, write, patterns), starting from a fresh context. The procedure stays in quality-log.md; auditor.md points to it and does not copy it.
4. Section header: `## YYYY-MM-DD, after <n> merges, commit <short hash>` (`<n>` from behaviour 7; `manual, after <n> merges` when run from /audit). `<short hash>` is main's HEAD at the start of the audit, so the next count starts there.
5. Empty scope (no `src/` file changed since the last audit's commit, e.g. 10 tooling merges): it still writes the header plus `Scope: no src/ changes since <hash>. No findings.`, so the count resets.
6. Pattern lines get a status too: `- P<n>. <pattern>. Status: open` (the owner sets `keep`, `replace (plan #N)` or `helper (plan #N)`).
7. It changes only quality-log.md (appends the section; touches nothing above it) and commits only that path on main: `git -C <main> commit -m "docs(quality): add quality audit <date>" -- workflow/docs/quality-log.md`. Other uncommitted files in `<main>` are left alone. It never pushes.
8. It returns, for the caller to paste:
   - the section header and the commit hash;
   - a table: `| Q | file:line | problem (short) | Recommend | Why (one line) |`, where Recommend is `plan` (with which findings could share one issue) or `accept`;
   - one line per pattern with a recommended decision (`keep`, `replace`, `helper`) and why.
   Statuses in the log stay `open`; recommendations go only in the reply. The owner decides.

### When it runs
9. `/implement` Merge gets a new step right after step 3 (check.ps1 green on main), before any worktree removal (the auditor needs a working shell; it uses `<main>` anyway):
   `git -C <main> rev-list --merges <hash>..main --count`, where `<hash>` is the commit named in the newest quality-log section header. At 10 or more, run the `auditor` subagent with `<main>` and put its reply (behaviour 8) into the hand-back under `Quality audit`. Below 10, the hand-back says `Quality audit: <n>/10 merges since <hash>`. If the auditor fails, report the error and go on with the merge steps; the next merge tries again.
10. New manual skill `.claude/skills/audit/SKILL.md` (`disable-model-invocation: true`): `/audit` runs the auditor now with `<main>` and shows its reply. Same rules (writes and commits the section, no push), so it also resets the count.

### Rule text
11. `workflow/docs/quality-log.md`:
    - line 4 and "How to run an audit" intro: audits run every 10 merges to main (counted with `git rev-list --merges <hash>..main --count` from the newest section's commit), automatically from /implement Merge through the `auditor` subagent, or early with `/audit`. The phase-gate wording and "Earlier gates ... don't start the log" go.
    - step 2 (Context): read every earlier finding whose status is `accepted`, `plan #N` or `plan, pending`. Don't report any of them again unless the code around it changed since that audit's commit. Line 4's "An accepted finding isn't reported again..." sentence says the same for all three statuses.
    - step 4: the new header format (behaviour 4) and the empty-scope line (behaviour 5).
    - step 5: pattern lines carry `Status: open` (behaviour 6).
    - step 6 "Stop": the auditor commits only this file on main and doesn't push; it returns recommendations (behaviour 8).
    - step 7 (optional architecture pass) stays, owner only.
12. `workflow/docs/roadmap.md:29`: "Every phase gate also runs the quality audit" becomes "The quality audit in `workflow/docs/quality-log.md` runs every 10 merges (report-only; it blocks nothing)."

### /ideas session start
13. `.claude/skills/ideas/SKILL.md` "Start of every session", after the worktree check and before "ask what I want to work on": read the newest quality-log section. If any finding or pattern there has `Status: open`, list each in one line (`Q<n> file:line: problem`) and ask the owner to decide: `plan` (it becomes an issue through the normal /ideas steps), `accepted`, or for patterns `keep` / `replace` / `helper`. /ideas writes the decisions into the log, adds one AGENTS.md `## Patterns` line per pattern decision (for `replace` or `helper`, the plan that does the work adds it, as #38 does), and commits on main: `docs(quality): record audit decisions`.

### Commit scope
14. AGENTS.md "Naming": add `quality` to the Scopes list (`movement, aim, ui, debug, tools, docs, plans, quality`), for quality-log commits. If nothing is open, say nothing about it.

## Files to touch
- New: `.claude/agents/auditor.md`, `.claude/skills/audit/SKILL.md`.
- Changed: `.claude/skills/implement/SKILL.md` (Merge step), `.claude/skills/ideas/SKILL.md` (start-up), `workflow/docs/quality-log.md` (rule text only; existing sections untouched), `workflow/docs/roadmap.md` (line 29), `AGENTS.md` (Scopes list).
- Follow the `writing-for-agents` skill for the agent and skill files.

## Sliders
None (tooling only). The threshold `10` is written once in quality-log.md; implement/SKILL.md and the auditor refer to it there rather than repeating the number.

## How to test
- check.ps1 green (no game files change).
- Dirty log guard (behaviour 2): with an uncommitted edit to quality-log.md in `<main>`, `/audit` stops with a report and makes no change or commit; revert the edit after.
- Count: `git rev-list --merges <newest section hash>..main --count` run on main prints a number; paste it.
- Empty-scope run: `/audit` on main after this merges (no `src/` change since `0bf9640`): a new section with the behaviour 4 header and the behaviour 5 line, one commit touching only quality-log.md, nothing pushed (`git status -sb` shows main ahead of origin). Paste the commit and the reply.
- Findings run, no commit: in a throwaway worktree on `spike/audit-trial` cut from main, point the newest section's hash at `f811769^` (before #16), run the auditor on that folder with the main-branch check skipped for this test only (say so in the prompt), and check its section finds no new finding for the trial audit's Q1–Q10 (all `accepted` or `plan` by then, code unchanged), with a recommendation table (behaviour 8). Delete the worktree and branch after.
- Merge trigger (behaviour 9): reading check of the new step; the first real trigger comes at the 10th merge after the newest section. Also confirm the `<n>/10` line appears in this plan's own merge hand-back.
- /ideas start (behaviour 13): reading check; the next /ideas session after the findings run shows nothing open (the empty-scope section has no findings).

## Out of scope
- Counting only merges that touch `src/` (all merges count; an empty scope just resets the count).
- Auditing `tests/`, `.tscn` or `.tres` files (the procedure covers `src/` scripts only).
- Running the optional `/improve-codebase-architecture` pass automatically.
- Pushing the audit commit (the owner pushes, as with merges).
