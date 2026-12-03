# Doc checks in the quality audit
Issue: #41
Status: approved

Tooling only, under half a day. The quality audit checks only `src/`. Instruction and design docs drift too (contradictions, rules said twice, history, things the project never had), and the always-loaded ones cost context in every session. This plan adds a doc pass to the same audit: report-only, the owner decides, /ideas applies. No game code changes.

## Behaviour

### Scope
1. The audit gets a second scope: doc files changed since the newest section's commit:
   `git diff --name-only <hash> HEAD -- AGENTS.md CLAUDE.md workflow/docs workflow/REVIEW.md .claude/skills .claude/agents .agents/skills`, minus `workflow/docs/quality-log.md`.
   With no audit section yet, all of those files.
2. Not in scope: `workflow/plans/`, `workflow/reviews/`, `workflow/research/`, `workflow/state/` and the quality log. They are records or working notes, not living docs.
3. A changed file is checked against the other in-scope files whether or not they changed (a contradiction needs both sides).

### Doc checks
4. New "Doc checks" list in quality-log.md, each a judgement call:
   1. **Contradiction:** two places say different things about the same fact or rule.
   2. **Said twice:** the same rule or fact in two or more places. Fix names which file owns it and what the others do (cut, or a one-line pointer).
   3. **History:** dates, "reworked from", "decided on", "it started as" that guide no current work.
   4. **Ghost:** a thing the project never had or has dropped (example: "rocket jumps are replaced by grenade jumps" when rocket jumps never existed).
   5. **Stale claim:** a path, file, autoload, skill or command the repo shows is missing or different.
   6. **Filler:** a sentence that adds no fact or rule ("they could be anything", "somehow").
5. A rule in AGENTS.md wins over a doc check. Deliberate pointers (AGENTS.md's one-line pitch that links to design.md) are not "Said twice".

### Findings
6. Doc findings use their own ids, numbered on from the last `D` id in the log:
   `D<n>. file:line. <check>. <problem>. Fix: <exact cut or rewrite>. Status: open`
   For a Contradiction, Fix lists both sides (`A: file:line says …; B: file:line says …`) and does not pick.
7. They go in the same section as the code findings, under a `Docs` line, after the `Q` findings and before `Patterns`. The scope line names both scopes.
8. Empty scopes: `Scope: no src/ or doc changes since <hash>. No findings.` If only one scope is empty, the scope line says so for that one.
9. Context step: earlier `D` findings with status `accepted` or `applied` aren't reported again unless the text around them changed since that audit's commit.

### Auditor reply
10. The recommendation table covers both kinds: `| Q/D | file:line | problem (short) | Recommend | Why (one line) |`. Recommend for a `D` finding is `apply` or `accept`; for a Contradiction it is `ask`.
11. The auditor still changes and commits only quality-log.md. It never edits a doc.

### /ideas decisions
12. /ideas start-up lists open `D` findings with the `Q` ones (`D<n> file:line: problem`). Decisions: `apply`, or `accepted`. For a Contradiction the owner names the side, or a third answer.
13. For each `apply`, /ideas makes the edit, sets `Status: applied`, and commits the edits with the log on main in the same `docs(quality): record audit decisions` commit.

### Rule text
14. quality-log.md line 4 and "How to run an audit": the audit covers code and docs. Add one sentence: after a big design session, run `/audit` early, because doc changes there don't count as merges.

## Files to touch
- `workflow/docs/quality-log.md`: intro, steps 1–6, new "Doc checks" list. Existing sections untouched.
- `.claude/agents/auditor.md`: reply table (behaviour 10), "never edits a doc" (behaviour 11).
- `.claude/skills/ideas/SKILL.md`: start-up paragraph (behaviours 12–13).
- `.claude/skills/audit/SKILL.md`: no change expected; check it still reads right.
- Follow the `writing-for-agents` skill.

## Sliders
None (tooling only).

## How to test
- check.ps1 green (no game files change).
- Findings run, no commit: in a throwaway worktree on `spike/doc-audit-trial` cut from `31638b8` (before the doc cleanup), with the newest section's hash set to `95ed63f`, run the auditor with the main-branch check skipped for this test only (say so in the prompt). It must report at least: the rocket-jump Ghost (design.md), the down-dash Contradiction (design.md Surfing bullet vs Surfaces), the new-techs Contradiction (design.md vs roadmap.md phase 3), and Said twice for "half a day". Paste the section and the reply. Delete the worktree and branch after.
- Real run: `/audit` on main after the merge. A new section with a doc scope line, one commit touching only quality-log.md, nothing pushed.
- /ideas start-up: reading check that `D` findings are listed with `Q` ones.

## Out of scope
- The auditor editing docs itself.
- Counting doc commits towards the 10-merge threshold.
- Checking plans, reviews, research or state notes.
- Spelling and style beyond "Filler".
