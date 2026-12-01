# Implement in its own worktree
Issue: #35
Status: merged (8a75d04, 2026-11-30); review r1 fixes, r2 no findings

Spec: `workflow/plans/028-agent-efficiency.md` change 6, plus dropping the Ideas-folder exception in review.ps1 and check.ps1 once change 6 works. Where they differ, this plan wins.

## Behaviour
No player-facing change. "I" below is the owner.

### Stage 1: Implement runs in a worktree
- W1. I start every Implement chat as a worktree session (the desktop app's worktree option). Ideas stays in the main folder on `main`.
- W2. /implement step 1 also checks that it runs in a linked worktree (`git rev-parse --git-dir` differs from `git rev-parse --git-common-dir`). If not, it stops and tells me to start a worktree session.
- W3. /implement step 2 creates the branch itself, from **local** main: `git switch -c feat/NNN-slug main` (or `fix/`). Local main includes unpushed plan commits and merges, whatever base the app gave the worktree. The app's own `claude/...` branch is left alone.
- W4. /implement step 3 drops the "other chats' untracked drafts share this folder" reason; the tracked-only status check stays.
- W5. /implement Merge runs in the main folder, found as the first entry of `git worktree list --porcelain`. In order: `git -C <main> pull`, `git -C <main> merge --no-ff feat/NNN-slug` (same message and `Closes #N` as today), check.ps1 run with the main folder as working directory, push only when I say so. Then delete the branch: first `git switch --detach` in the worktree (a branch checked out in a worktree can't be deleted), then `git -C <main> branch -d feat/NNN-slug`.
- W6. /implement hand back says how to playtest: `& $godot --path <worktree path>` (the full path).
- W7. /ideas step 7 commits plans only in the main folder, on `main`. If the main folder isn't on `main`, stop and tell me.
- W8. CLAUDE.md godot-ai line: in a worktree, use godot-ai `editor_screenshot` only if the open editor's project path is this worktree. Otherwise ask me to open the worktree in the Godot editor, and wait. (Change 3's screenshot.ps1 replaces this later.)
- W9. `.gitignore` adds `.claude/worktrees/`.

### Stage 2: drop the exception (after stage 1 is verified)
Today `workflow/state/` and `workflow/plans/` don't count as "dirty", because Ideas edits them in the same folder while Implement works. With Implement in its own worktree, Ideas' edits are in another checkout, so the exception goes.
- E1. check.ps1 `Get-DirtyReason` (`workflow/tools/check.ps1:35-38`): any uncommitted tracked change counts, including `workflow/state/` and `workflow/plans/`. Remove the exclude pathspecs and the comment that explains them.
- E2. review.ps1: the pre-run dirty check (`workflow/tools/review.ps1:78`) and `Get-TreeStatus` (`:54-56`) drop the same excludes. The before/after comparison now covers the whole tree; the only allowed difference is still the new report. Update the comment.
- E3. Text that states the exception loses it: /implement Review step 1 ("outside `workflow/state/` and `workflow/plans/`"), `.agents/skills/review/SKILL.md:13`.
- E4. Unchanged: the untracked-file rule (`src`, `tests`, `levels`, `assets`), the reviewed-plan checks, the green record format.

## Files to touch
- `.gitignore` (W9)
- `.claude/skills/implement/SKILL.md` (W2–W6, E3)
- `.claude/skills/ideas/SKILL.md` (W7)
- `CLAUDE.md` (W8)
- `workflow/tools/check.ps1` (E1)
- `workflow/tools/review.ps1` (E2)
- `.agents/skills/review/SKILL.md` (E3)
- Not touched: AGENTS.md (decision 7 of plan 028), check.ps1's `$realTimeTests`.

## Sliders
None: tooling only, no feel values.

## How to test
This plan's own Implement chat is the trial: it runs in a worktree session and follows W2, W3 and W5 by hand (the skill it loaded at start is the old one).
- T1 (W3). The plan commit on main is unpushed when Implement starts. After step 2, `git log feat/NNN-slug` contains that commit, and `git branch --show-current` is `feat/NNN-slug`.
- T2 (W1, W4). While Implement builds, Ideas makes a commit on main and leaves an uncommitted edit in `workflow/state/ideas.md` in the main folder. The worktree's `git status --porcelain` stays empty, and the branch has no Ideas commit.
- T3 (W2). In the main folder, the W2 check reports "not a worktree"; in the worktree it passes. Show both commands' output.
- T4 (W9). `git status --porcelain` in the main folder shows nothing under `.claude/worktrees/`.
- T5 (E1). In the worktree on a clean commit: check.ps1 prints `Recorded green: <hash>`. Plant an uncommitted edit to `workflow/state/ideas.md`: `check.ps1 -IfChanged` runs fully and prints the "nothing recorded" line naming that file. Same with `workflow/plans/<this plan>.md`. Undo the plants.
- T6 (E2). With a planted uncommitted edit to `workflow/state/ideas.md`, review.ps1 fails in step 1 and names the file, before check.ps1 or Codex runs. Undo the plant. A full review.ps1 round on this branch then passes (the normal Review step).
- T7 (W5). Merge runs from the main folder while the main folder has Ideas' uncommitted `workflow/state/` edit: the merge succeeds, check.ps1 on main passes (it records nothing and says why, since the tree isn't clean), the branch is deleted, and the worktree is detached.
- check.ps1 passes after every step. No screenshot: nothing visual.

## Out of scope
- Change 3 (screenshot.ps1) and change 7 (parallel sections, two worktrees at once).
- Two Godot editors with godot-ai at once; Git LFS checks in app-made worktrees.
- Setting the app's worktree base or branch prefix (W3 makes the base not matter).
- Removing worktrees after merge (the app does that when I archive the session).
