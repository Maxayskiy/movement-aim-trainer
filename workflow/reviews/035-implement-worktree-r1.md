# Review: 035-implement-worktree (#35), round 1

- Plan: workflow/plans/035-implement-worktree.md
- Reviewed commit: 04feddb64a89d37e9c90eb8238cb114222244e79
- Diff reviewed: main...04feddb64a89d37e9c90eb8238cb114222244e79
- Reviewer: Codex (GPT-6)
- check.ps1: passed in Implement at 04feddb. Review independently ran Godot 4.7.2 import, typecheck and both GUT suites.

## Findings

1. **Plan mismatch** — `.claude/skills/implement/SKILL.md:10`. Step 1 reads the plan from the app-created checkout before step 2 switches to local main. For this issue, the approved plan is present at local commit `219fa96` and absent from `origin/main`. Starting a worktree at that remote base makes step 1 tell the owner to finish an already-approved plan and blocks implementation. The trial's app branch happened to start at `219fa96`, so T1 passed without exercising the older base that W3 explicitly supports. Validate the plan from `main:<plan path>` before creating the branch.
2. **Bug** — `.claude/skills/implement/SKILL.md:53` and `:56`. Step 2 creates `fix/NNN-slug` for a bug, but the merge and cleanup commands both name `feat/NNN-slug`. On a normal bug-fix run with only the fix branch present, Git cannot resolve the merge target and the reviewed fix never reaches main. Capture the actual implementation branch before detaching and use it for both commands.

## Verification

- T1–T4: the worktree was clean on `feat/035-implement-worktree`, contained the plan commit, and excluded main's later Ideas commit `c53e304`. Main had a tracked edit to `workflow/state/ideas.md`. The Git directory and common directory matched in main and differed in the worktree. Main's status listed only the Ideas edit. The feature branch's ignore rule matched a path under `.claude/worktrees/`.
- W4 and W6–W9: checked the tracked-only build status, full-path playtest command, Ideas commit location, editor-project screenshot guard and worktree ignore rule.
- E1–E4 and T5–T6: traced the tracked-file check through green-record reuse and recording, and the review preflight through the before/after report comparison. Both now include state and plans. The reviewed-plan checks, untracked-file policy and green-record format are preserved. The green record contained the reviewed hash. Dirty-file trials were inspected in code only. The outer review wrapper's final comparison runs after this report is returned.
- W5 and T7: inspected the primary-worktree selection, pull, merge, check, push and detach/delete order. The live merge trial remains pending until the owner requests the merge.
- Godot import exited 0. Typecheck printed `TYPECHECK DONE checked=59 bad=0`. GUT passed 196/196 tests at fixed FPS and 34/34 in real time. Godot emitted a root certificate store diagnostic and both suites completed successfully.
- The seven changed files are within the plan's scope. The diff contains no gameplay values, test edits, addon edits or changes to the real-time test list.

## Minor, not fixing

None.

## Verdict

fix and run round 2

## Filter result
| # | Verdict | Reason (one line) |
|---|---|---|
| 1 | keep | Confirmed: step 1 (`implement/SKILL.md:10`) reads the plan before step 2 branches from local main, and `origin/main` lacks plan 035, so a worktree on an older base would wrongly stop at "missing plan", against W3's "whatever base" (this trial's app branch started at `219fa96`, which had the plan, so how often the app uses an older base is unproven). |
| 2 | keep | Confirmed: step 2 allows `fix/NNN-slug`, but the rewritten merge and delete commands (`:53`, `:56`) name only `feat/`, so they fail as written on a bug fix; W5 and the old merge line also said `feat/`, but the branch rewrote these lines and added the explicit delete command (the failure is a visible git error, so "never reaches main" holds only if nobody corrects the name). |

Kept: 2 of 2.
