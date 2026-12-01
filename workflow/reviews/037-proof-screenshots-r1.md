# Review: 037-proof-screenshots (#37), round 1

- Plan: workflow/plans/037-proof-screenshots.md
- Reviewed commit: 44e96f15e0527535b2a85672dd22d3291df48d21
- Diff reviewed: main...44e96f15e0527535b2a85672dd22d3291df48d21
- Reviewer: Codex (GPT-6)
- check.ps1: passed in Implement at the reviewed commit, per the hand-off.

## Findings

1. **Bug** — `workflow/tools/screenshot.ps1:50` can delete another proof when the requested PNG name contains brackets. PowerShell expands wildcards in both the stale-file deletion and the final existence check. I checked the existing proof with a read-only probe. For `movement_cours[e].png`, the literal path was absent, yet the wrapper's lookup selected `movement_course.png`. Running the capture with that output would delete the previous proof, write the bracketed filename, then report it missing at line 90. This can permanently lose a screenshot, including one saved outside the checkout. Use literal paths for the output checks and deletion.

2. **Plan mismatch** — `workflow/tools/screenshot.ps1:55` runs the fresh-checkout import synchronously before the timeout starts. With an empty import cache and `-TimeoutSec 10`, an import that takes 30 seconds keeps Godot running through the deadline. A stalled import blocks the proof step indefinitely because execution never reaches the guarded wait at line 71. Apply the timeout to the import as well as capture, using the time remaining for the second process.

## Minor, not fixing

- `workflow/tools/screenshot.ps1:65` passes the scene path unquoted to `Start-Process`. A valid path such as `res://levels/test course.tscn` becomes two arguments and the helper exits. The project's current scene paths contain no spaces.

## Verification

- The worktree was clean before testing, the plan was committed, and HEAD matched the supplied commit. The six changed files are within scope. The diff changes no gameplay values, tests, addons, or real-time test assignments.
- Godot 4.7.2 import exited 0. The typecheck reported `TYPECHECK DONE checked=59 bad=0`. Fixed-FPS GUT passed 196/196 tests in 34 scripts with 5,060 assertions. Real-time GUT passed 34/34 tests in three scripts with 168 assertions. Godot logged a system certificate-store warning during startup. Format and lint use Implement's reported result.
- I inspected Implement's 1920×1080 PNG. It shows the course, speedometer, and populated F3 panel. I traced the default and custom capture paths, overlay traversal, physics-frame wait, save and failure handling, and the proof instructions in CLAUDE.md and /implement. The GUT suites cover the game. The plan specifies manual checks for the wrapper.
- The /implement and /ideas instructions specify the clean-tree and ancestry checks, removal, pruning, and handling of Windows refusals. The archive step reports the removal outcome. The actual merge and subsequent cleanup remain post-review checks.
- The filter declares Sonnet. The six comparison verdicts, citations, and timings were unavailable in the review materials, so I could verify the configuration only. The notification reminder and taskbar test belong to the Implement hand-back and owner session.

## Verdict

fix and run round 2

## Filter result
| # | Verdict | Reason (one line) |
|---|---|---|
| 1 | minor | Real: at screenshot.ps1:50 and :90, `Test-Path` and `Remove-Item` treat `[e]` as a wildcard. It needs a bracketed `-Out` name, and the scene-name default never has one. The worst case is losing a regenerable proof PNG, which fails the "Will a player hit this?" bar. |
| 2 | minor | Real: the `--import` call at screenshot.ps1:55 runs outside the `-TimeoutSec` guard. It only runs on a fresh checkout and normally finishes in seconds. A stalled import is speculative and the damage is a stuck dev command, not a player-facing or serious loss. |

Kept: 0 of 2.
