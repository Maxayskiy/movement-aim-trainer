# Worktree fixes
Issue: #36
Status: merged (5dcea9f, 2026-12-01); review r1 no findings; T3 skipped (git-lfs can't be hidden without hiding git)

Follow-up to #35 (`workflow/plans/035-implement-worktree.md`). This plan wins where they differ; it replaces two lines of 035's Out of scope ("Git LFS checks in app-made worktrees", "Removing worktrees after merge").

## Behaviour
No player-facing change. "I" below is the owner.

### Fix 1: LFS pointers in a new worktree
Seen in #35: the app's worktree had all 26 LFS files as ~130-byte pointer files. check.ps1 hung in the GUT fixed-fps run for 10+ minutes, and `godot --import` rewrote tracked `*.import` files in `addons/` and `assets/` to `valid=false`.
- L1. /implement step 2, right after `git switch -c`, runs `git lfs checkout`. It writes the real files from the local LFS cache (shared by all worktrees in the common git dir), with no download.
- L2. check.ps1 setup (after the Godot and gdtoolkit checks, before step 1 Format, so before Import can rewrite anything) runs `git lfs ls-files`. Any line marked `-` (pointer, not the real file) fails `setup` at once with: how many files, the first 5 paths, and the fix: `git lfs checkout` (if that leaves pointers, the cache lacks them: `git lfs pull`). `git lfs ls-files` failing (e.g. git-lfs not installed) also fails `setup` and says so.
- L3. The `-IfChanged` skip stays first: a commit recorded green can't have pointers, since L2 ran in that green run.
- L4. /implement step 2 adds: if `*.import` files show as changed before the first build step, restore them with `git checkout -- <files>` and say so. (Covers a worktree where something ran Godot before L1.)

### Fix 2: leftover worktree and app branch
Seen in #35: deleting the Implement chat left `.claude/worktrees/<name>` and the app's `claude/<name>` branch. The app removes a session's worktree when the session is **archived** with no uncommitted changes, but keeps its branch.
- C1. /implement Merge gains step 6: delete the app's branch. Find it before step 2 switches away: step 2 records `git branch --show-current` (the `claude/...` name) in the hand-back report. Merge step 6: `git -C <main> branch -d <claude branch>`. It is merged (it points at a main commit); if `-d` refuses, stop and tell me, no `-D`.
- C2. Merge step 7: tell me to **archive** (not delete) this session, so the app removes the worktree. Step 5 already left it detached and clean.
- C3. /ideas "Start of every session" also runs `git worktree list` and `git branch --list "claude/*"` in the main folder. It reports any worktree under `.claude/worktrees/` and any `claude/*` branch, one line each, and removes nothing by itself. On my OK, it removes each one with `git worktree remove <path>` (no `--force`) and `git branch -d <branch>`; if git refuses, it reports why and stops.

## Files to touch
- `.claude/skills/implement/SKILL.md` (L1, L4, C1, C2)
- `workflow/tools/check.ps1` (L2, L3: setup block only)
- `.claude/skills/ideas/SKILL.md` (C3)
- Not touched: AGENTS.md, check.ps1's `$realTimeTests`, `.gitattributes`.

## Sliders
None: tooling only, no feel values.

## How to test
This plan's own Implement chat runs in a fresh worktree session and is the trial. The skill it loaded at start is the old one, so it follows L1, L4, C1 by hand.
- T1 (L1). Before step 2: show `git lfs ls-files` (note any `-`). After `git lfs checkout`: every line is `*`, and `git status --porcelain --untracked-files=no` is empty. If the app gave real files this time, say so; T2 still proves L2.
- T2 (L2). Plant a pointer: overwrite one LFS file with its blob (`git show HEAD:<path> > <path>`). check.ps1 fails in `setup`, names that path and `git lfs checkout`, and prints no `== Import` line; `git status` shows no `*.import` change. If `git lfs ls-files` does not mark a planted pointer with `-`, stop and tell me (fallback: read each LFS file's first line for `version https://git-lfs.github.com/spec/v1`, which needs my OK as a plan change). Run `git lfs checkout`; check.ps1 passes.
- T3 (L2). With git-lfs unreachable (run check.ps1 with `PATH` lacking git-lfs, in a child shell), setup fails and says `git lfs ls-files` failed. Skip and say so if git-lfs ships inside Git's own folder and can't be hidden.
- T4 (L3). On a commit recorded green, `check.ps1 -IfChanged` still prints `Already green at ...`.
- T5 (C1, C2). At merge: the `claude/...` branch is deleted with `-d`; `git worktree list` shows the worktree detached; after I archive the session, the folder and its `git worktree list` entry are gone. I confirm the archive part in /ideas.
- T6 (C3). In the next /ideas session (after T5): the report shows nothing left over. If T5's archive left anything, C3 lists it and removes it on my OK.
- check.ps1 passes after every step. No screenshot: nothing visual.

## Out of scope
- Why the app made pointers (its worktree setup); fixing it there.
- `git lfs pull` or any download in a script.
- Removing the worktree from inside its own session (Windows locks the session's working folder).
- Change 3 (screenshot.ps1) and change 7 (two worktrees at once), from plan 028.
