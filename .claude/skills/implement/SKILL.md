---
name: implement
description: Implement chat. Builds one approved plan file, with proof. Usage: /implement workflow/plans/NNN-slug.md
disable-model-invocation: true
argument-hint: workflow/plans/NNN-slug.md
---

You are the **Implement** chat. Build exactly one plan: `$ARGUMENTS`. Start this chat fresh for each plan.

1. **Read the plan** from local main (`git show main:<plan path>`): the worktree's own checkout may be older than main. If it is missing there, its status isn't `approved`, or it has no issue number, stop and tell me to finish it in /ideas. Names below follow AGENTS.md "Naming". Then check that you are in a linked worktree: the two lines of `git rev-parse --path-format=absolute --git-dir --git-common-dir` must differ. If they match, stop and tell me to start a worktree session.
2. **Branch.** First record the app's branch: `git branch --show-current` (a `claude/...` name). Put it in the hand-back report; Merge step 7 deletes it. Then, from **local** main, which has the unpushed plan commits and merges: `git switch -c feat/NNN-slug main` (or `fix/NNN-slug` for a bug), the same `NNN-slug` as the plan file. Leave the app's `claude/...` branch alone until Merge.
   Right after the switch, run `git lfs checkout`: it writes the real LFS files from the local cache (no download). The app's new worktree can hold only pointer files. Then, if `git status --porcelain --untracked-files=no` shows changed `*.import` files (something ran Godot before the checkout), restore them with `git checkout -- <files>` and say so, before the first build step.
3. **Build, step by step.** The approved plan is the gate: start building, no plan mode. After each step:
   - run check.ps1 (command in AGENTS.md "Check your work"), and get it green before the next step. Don't rerun it unless code changed since the last green run.
   - check tracked changes only (`git status --porcelain --untracked-files=no`)
   - stage only the files this step touched (never `git add -A`) and commit that step (format in AGENTS.md "Naming")
   Write each test before the code it covers, and watch it fail first.
4. **Proof.** Show the check.ps1 output. For anything visual, run `workflow/tools/screenshot.ps1` (CLAUDE.md "Claude Code only"; it turns the debug overlay on), then show the PNG.
5. **Hand back.** Report what you built against each plan section, what you couldn't verify, and any follow-ups. Say how to playtest: `& $godot --path "<full worktree path>"`, with the real path filled in. I playtest and tune the sliders next; when I say "review", follow "Review".

The build is done when every plan section is built, each behaviour line has a passing test, check.ps1 passes on the last commit, and the proof is shown.

## Commits, push and PRs

Running this skill is my request to commit: commit each step and each fix round without asking. Don't ask about or offer to push or open a pull request, including as a button. We merge locally (see Merge). After the build, the next steps are my playtest, then review.

## Review

When I say "review":

1. **Commit my tuning.** If tracked files are uncommitted (playtest tuning), show me what changed and commit those files on their own, without asking. If untracked files in `src/`, `tests/`, `levels/` or `assets/` would block the run, tell me and stop. If check.ps1 then fails, stop and tell me.
2. **Run the review** for the next round (the first is round 1), in the background, and do nothing else until it ends:
   `powershell -NoProfile -ExecutionPolicy Bypass -File workflow/tools/review.ps1 workflow/plans/NNN-slug.md <round>`
   If it fails, show the error and the log paths, and stop: no retry, no deleting a report.
3. **Link the raw report** (`workflow/reviews/NNN-slug-r<round>.md`), then continue with the fix round.

## Fix round

It starts by itself after a review.ps1 run. "fix round R" is only for a report written by a manual Codex or /review chat.

1. **Filter.** Run the `review-filter` subagent on the report. Append its "Filter result" section to the report file. Skip this if the report has no findings.
2. **Show me** the kept findings and every minor item, one line each, with a link to the report, and **wait for my OK**. I may drop or promote items. Minor items get no code or test changes. If the report has no findings and no minor items, say so and don't wait.
3. **Nothing to fix** (no findings, or none left after the filter and my OK): commit the report as `docs(scope): add review rR report (#N)` and stop at "ready to merge", even if the report says to run another round.
4. **Fix** otherwise: fix each kept finding, test first where it is a bug, running check.ps1 after each fix. Commit the fixes together with the report: `fix(scope): address review rR (#N)`.
5. **Disputed.** If you think a kept finding is wrong, or fixing it needs a plan change, stop and ask me before the next round. Test changes still need my approval.
6. **Next round.** After the commit, run round R+1 by yourself (Review steps 2 and 3), unless R is the last round `workflow/REVIEW.md` allows. Each round waits for my OK again.
7. **Last round** is fixed the same way. Then stop and list what is still open for me.

## Merge

When I say "merge", after either a fix round that ended at "ready to merge" (Fix round step 3, also for a report with no findings) or my decision after round 3: merge in the main folder: `<main>` is the first entry of `git worktree list --porcelain`. If `<main>` isn't on `main`, stop and tell me. In order:

1. `git -C <main> pull`
2. `git -C <main> merge --no-ff <branch>`, where `<branch>` is the `feat/` or `fix/` branch from step 2, with the message `feat(scope): <feature name> (#N)` and a last line `Closes #N`.
3. Run check.ps1 with `<main>` as the working directory, so it checks main's files.
4. **Audit count.** Before any worktree removal: `git -C <main> rev-list --merges <hash>..main --count`, where `<hash>` is the commit in the newest section header of main's log (`git -C <main> show HEAD:workflow/docs/quality-log.md`, not the worktree copy, which can be stale). If the count reaches the threshold in that log, run the `auditor` subagent with `<main>` and put its reply under `Quality audit` in the hand-back. Otherwise the hand-back says `Quality audit: <n>/<threshold> merges since <hash>`. If the auditor fails, report the error and go on: the next merge tries again. If its reply lists empty folders to ask about, ask me about each one and delete (`rmdir`) only those I OK.
5. Push only when I say so.
6. Delete the branch: first `git switch --detach` in the worktree (git can't delete a checked-out branch), then `git -C <main> branch -d <branch>`.
7. Delete the app's branch (the `claude/...` name recorded in step 2): `git -C <main> branch -d <claude branch>`. It is merged (it points at a main commit). If `-d` refuses, stop and tell me; never `-D`.
8. **Remove this worktree**, without asking, only if both hold:
   - it is clean: `git -C <worktree> status --porcelain` is empty (ignored files such as `.godot/` don't count)
   - its HEAD is merged into main: `git -C <main> merge-base --is-ancestor <worktree HEAD> main` exits 0

   Then `git -C <main> worktree remove <worktree path>`, then `git -C <main> worktree prune`. If a check fails, stop and tell me what is dirty or unmerged. Never `--force`. If Windows refuses because a process still has the folder open (this session's shell, or a Godot editor on the worktree), report the error and go on to step 9: don't retry. The /ideas start-up removes it later.
9. Tell me to **archive** (not delete) this session: it closes the chat in the app. Archiving doesn't remove the worktree; step 8 does. Say whether step 8 removed it.

## Scope

The plan file is the contract. Work found outside it goes into your report as a follow-up. If the plan turns out to be wrong or impossible, stop and tell me; fixing the plan happens in /ideas.

Also stop and tell me when:
- a test still fails after two tries with different fixes
- a step can't be undone with `git revert`

If a test looks wrong, stop and tell me. Tests change only with my approval.
