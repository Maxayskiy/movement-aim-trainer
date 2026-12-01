# Review from inside Implement (review.ps1)
Issue: #34
Status: merged (417bdfa, 2026-11-30); review r1 no findings

Spec: `workflow/plans/028-agent-efficiency.md` change 4, including `check.ps1 -IfChanged`. This plan stands on its own. Where it differs from change 4, this plan wins.

## Behaviour
No player-facing change. "I" below is the owner.

### "Clean tree"
Used by both scripts:
- No uncommitted change to a tracked file, staged or not, outside `workflow/state/` and `workflow/plans/` (the Ideas chat edits those while Implement works).
- No untracked, not ignored file under `src/`, `tests/`, `levels/` or `assets/`.

### check.ps1: green record and `-IfChanged`
- G1. When every step passes, the tree is clean and `HEAD` is the same as when the run started, check.ps1 writes the full commit hash to `.godot/last-green` and prints `Recorded green: <short hash>`. It writes it only after the last step.
- G2. If any step fails, the tree isn't clean or `HEAD` moved during the run, it doesn't write the record and leaves an old one as it is. A pass without a record still exits 0 and prints one line saying why nothing was recorded.
- G3. `check.ps1 -IfChanged` prints `Already green at <short hash>, skipped` and exits 0 at once when the record names `HEAD` and the tree is clean. Otherwise (also with no record) it runs normally.
- G4. Plain `check.ps1` never skips.

### review.ps1
Run from the repo or worktree root:
`powershell -NoProfile -ExecutionPolicy Bypass -File workflow/tools/review.ps1 <plan> <round>`
Every failure exits 1 and prints what failed. Nothing is retried, reverted or deleted.

- R1. **Before anything slow**, it fails if: the round isn't 1–3; the plan doesn't exist or isn't named `NNN-slug.md`; the plan is untracked or has uncommitted changes; the report `workflow/reviews/NNN-slug-r<round>.md` already exists; the round is 2 or 3 and the previous report is missing; or a tracked file outside `workflow/state/` and `workflow/plans/` has uncommitted changes.
- R2. It records `HEAD` and runs `check.ps1 -IfChanged` (output visible). It keeps the short hash from `Recorded green: <hash>` or `Already green at <hash>, skipped`. It fails if check.ps1 fails, reports no hash, or the hash or current `HEAD` doesn't match the recorded `HEAD`.
- R3. Codex is `$env:CODEX` if set (fail if that path doesn't exist), else `codex.exe` found under `%LOCALAPPDATA%\OpenAI\Codex\bin\*\` (not every folder has one; with several, take the newest file). None found → fail.
- R4. It runs Codex with these arguments:
  `exec -s workspace-write -c approval_policy="never" --disable apps --disable plugins --disable computer_use --disable browser_use --disable in_app_browser --disable image_generation -c web_search='"disabled"' -c mcp_servers.node_repl.enabled=false --add-dir "$env:APPDATA\Godot" --add-dir "$env:LOCALAPPDATA\Godot" -C <repo> "<prompt>"`
  Prompt, with a literal `$review`: `$review <plan> round <R>. check.ps1 passed in Implement at <hash>; don't rerun format or lint; run the Godot tests yourself.`
  Model and reasoning settings stay Codex's defaults. No `--ignore-user-config`, no `--approve-for-me`, no sandbox bypass.
- R5. Stdin is an empty temp file. Stdout goes to `.godot/review-logs/NNN-slug-r<R>.log` and stderr to `NNN-slug-r<R>.err.log` beside it; a rerun overwrites them. The script prints the prompt and both log paths.
- R6. After the timeout (900 s) it kills Codex and its child processes (`taskkill /T /F`, not only `Stop-Process`) and fails. A non-zero Codex exit also fails.
- R7. After Codex ends, also on a non-zero exit or timeout, it checks and names every violation: `HEAD` is unchanged; the reviewed plan has no uncommitted change; and, comparing `git status --porcelain --untracked-files=all` before and after (without `workflow/plans/` and `workflow/state/`), the only difference is the new report. On a successful run a missing report is also a failure. On success it prints the report path and exits 0.

An Ideas **commit** during a run moves `HEAD`, so the run fails and I rerun it. Uncommitted Ideas edits don't.

PowerShell 5.1 traps the script must handle: `Start-Process -ArgumentList` doesn't quote for you (the repo path and prompt contain spaces); `$review` must not be expanded; the `web_search` quotes must survive; stdout and stderr can't share a file; read `$p.Handle` right after `Start-Process -PassThru`, or `ExitCode` can be empty.

Known limit: the before/after check doesn't see changes to ignored files, or new content in a file that was already untracked.

### /implement
- I1. **Hand back** (step 5): the "fresh Codex chat" sentence becomes: I playtest and tune the sliders next; when I say "review", follow "Review".
- I2. New **Review** section. When I say "review":
  1. If tracked files outside `workflow/state/` and `workflow/plans/` are uncommitted (playtest tuning), show me what changed and commit those files on their own, without asking. If untracked files in `src/`, `tests/`, `levels/` or `assets/` would block the run, tell me and stop. If check.ps1 then fails, stop and tell me.
  2. Run review.ps1 for the next round (the first is round 1) in the background and do nothing else until it ends. If it fails, show the error and the log paths, and stop: no retry, no deleting a report.
  3. Link the raw report, then continue with the fix round.
- I3. **Fix round** (rewritten). It starts by itself after a script run. "fix round R" is only for a report written by a manual Codex or `/review` chat.
  1. Run `review-filter` and append its "Filter result" to the report. Skip this if the report has no findings.
  2. Show the kept findings and every minor item, one line each, with a link to the report, and **wait for my OK**. I may drop or promote items. If the report has no findings and no minor items, say so and don't wait.
  3. **Nothing to fix** (no findings, or none left after the filter and my OK): commit the report as `docs(scope): add review rR report (#N)` and stop at "ready to merge", even if the report says to run another round.
  4. Otherwise fix each kept finding (test first for a bug, check.ps1 after each fix) and commit the fixes with the report: `fix(scope): address review rR (#N)`.
  5. **Disputed:** if I think a kept finding is wrong, or fixing it needs a plan change, stop and ask before the next round. Test changes still need my approval.
  6. In rounds 1 and 2, after the commit, run round R+1 by itself (Review steps 2–3). Each round waits for my OK again.
  7. Round 3 is fixed the same way, then stop: list what is still open for me. There is no round 4.
- I4. **Merge** accepts either a round that ended at "ready to merge" (item 3, or a report with no findings), or my decision after round 3.

"Commits, push and PRs", "Scope" and the build steps stay as they are.

### Review skill (Codex and /review)
- S1. In "Gather": before testing, confirm the tree has no uncommitted tracked change outside `workflow/state/` and `workflow/plans/`, that the reviewed plan is committed, and that `HEAD` is the commit under review. If not, say so and stop.
- S2. In "Run the checks": if the request gives a check.ps1 result for this commit, record it in the report, don't rerun format or lint, and run only the Godot steps (import, typecheck, both GUT runs).

## Files to touch
- New `workflow/tools/review.ps1`, with `param` for plan, round (1–3) and `-TimeoutSec` (default 900).
- `workflow/tools/check.ps1`: `param([switch]$IfChanged)` at the top and the green record (G1–G4). The check steps and `$realTimeTests` don't change.
- `.claude/skills/implement/SKILL.md`: I1–I4.
- `.agents/skills/review/SKILL.md`: S1–S2.
- `.claude/settings.json`: only if auto mode blocks review.ps1. Stop and ask me before adding the one allow rule.

## Sliders
None: nothing here affects feel. The only tunable value is review.ps1 `-TimeoutSec` (default 900 s, range 1–3600).

## How to test
One-off tests, nothing new committed for them. Run them in a throwaway worktree in the scratchpad (`git worktree add --detach <scratchpad>\<dir> HEAD`), so planted files and commits never touch the branch. Remove it afterwards and push nothing from it. Show the output of each case. Write each case down and see it fail (or the feature be missing) before building it.

**check.ps1**

| Case | Expected | Covers |
|---|---|---|
| No record, `-IfChanged` | full run, writes the record | G1, G3 |
| Clean tree, plain run | record = `HEAD`, prints `Recorded green` | G1 |
| Then `-IfChanged` | `Already green at <hash>, skipped`, exit 0, about 1 s | G3 |
| Then plain run | full run | G4 |
| Uncommitted edit to a file in `workflow/state/` or `workflow/plans/`, `-IfChanged` | skipped | clean tree |
| One at a time: untracked file in `src/`, `tests/`, `levels/`, `assets/` | `-IfChanged` runs fully, record unchanged, reason printed | G2, G3 |
| Uncommitted tracked change | same | G2, G3 |
| New commit | `-IfChanged` runs fully | G3 |
| Failing step (planted untyped `var x = 5`) | exit 1, old record unchanged | G2 |
| `HEAD` moved during a run (empty commit from a second shell) | passes, nothing recorded | G1, G2 |

**review.ps1**, with `$env:CODEX` pointing at a fake in the scratchpad (a `.cmd`, calling a `.ps1` if needed) that prints the arguments and stdin it receives and then acts as the case says:

| Case | Expected | Covers |
|---|---|---|
| Writes the report only | exit 0, report path printed; arguments and prompt arrive exactly as in R4 (literal `$review`, quotes, spaced path); stdin empty; both logs written | R2, R4, R5, R7 |
| Same, with an uncommitted `workflow/state/` edit | exit 0 | clean tree |
| Round 4; missing plan; badly named plan; uncommitted plan; existing report; round 2 without r1; uncommitted tracked file | each fails before check.ps1 starts, fake not run | R1 |
| check.ps1 fails; untracked `src/` file (no hash) | fails, fake not run | R2 |
| `$env:CODEX` points nowhere | fails | R3 |
| `$env:CODEX` unset: run only the lookup, or read the path from the real run's output | the folder that has `codex.exe` | R3 |
| Writes nothing | fails: no report | R7 |
| Also changes a tracked file; adds a second file; commits; edits the reviewed plan | each fails and names the violation | R7 |
| Exits 1 | fails | R6 |
| Exits 1 after changing a file | fails and names the change | R6, R7 |
| Hangs with a child process, `-TimeoutSec 5` | fails after about 5 s, no process left | R6 |

**Skills.** Read the diffs against I1–I4 and S1–S2, one by one. No "fresh Codex chat" text is left in `/implement`.

**Real run (proof).** #34's own review is the first real run. Because the build chat loaded the old skill, on "review" it re-reads `.claude/skills/implement/SKILL.md` and follows the new sections. Show:
- the prompt with the hash check.ps1 reported, and the Codex run header with `approval: never` and the workspace-write sandbox;
- that Codex had **no web tool** and no account, browser, computer or MCP tools (from the logs or the run's session file under `%USERPROFILE%\.codex\sessions\`). If the tool list can't be established, say so and stop. If such a tool is there, stop: the flags need a plan change;
- that only the report changed, a link to the raw report, and the filter result with the wait for my OK;
- whether auto mode allowed the script without a prompt.

I3's automatic round R+1 is only proven when a round has fixes. If #34's r1 has none, say it is unproven and watch for it in the next feature.

No screenshot: nothing visual. check.ps1 must pass on the last commit.

## Out of scope
- 028 changes 3 (screenshot script), 5, 6 (worktrees), 7 and 9.
- Any change to what check.ps1 checks, including `$realTimeTests`.
- A committed self-test for the scripts (rejected: approach B).
- Making /implement use `-IfChanged` during builds; it may, nothing requires it.
- Codex model or reasoning settings, and `%USERPROFILE%\.codex\config.toml`.
- `.claude/skills/review/SKILL.md` and manual Codex chats, which stay as the fallback.
