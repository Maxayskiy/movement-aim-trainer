# Review: 043-run-targets (#43), round 1

- Plan: workflow/plans/043-run-targets.md
- Reviewed commit: a928b2af3c26e99e77c0729a0b7183b35f5032e0
- Diff reviewed: main...a928b2af3c26e99e77c0729a0b7183b35f5032e0
- Reviewer: Codex (GPT-6)
- check.ps1: passed in Implement at the reviewed commit. The working tree was clean and the plan was committed before the independent Godot checks.

## Findings

1. **Plan mismatch** — The finish-tick test can pass when the rifle runs too late. `tests/run/test_course_run_targets.gd:157` compares the rifle priority with a constant. The test then applies lethal damage directly before advancing physics through the finish. If the rifle scene overrides its priority to 101, both assertions still pass. In play, CourseRun at priority 100 would score the target as missed and disable its collider before the shot, adding two seconds. Exercise the last hit from a physics callback at the configured rifle priority on the crossing tick, with the run using its actual priority (behaviour 6).

2. **Plan mismatch** — The finish test observes the targets and result after the signal handler has returned. `tests/run/test_course_run_targets.gd:128` checks the final state after awaiting the crossing. Moving `run_finished.emit(result)` ahead of `last_result = result` and `targets.despawn_all()` would leave the test green. A listener would receive a scored finish while the two surviving targets were still visible and collidable and `last_result` was null. Capture those values inside a synchronous finish handler, as the start test already does for visibility (behaviours 7 and 10).

## Verification

The current implementation processes rifle hits before scoring and despawns targets before emitting the finish signal. I traced target ownership, restart and respawn paths, score calculation, signal delivery and both HUD labels against the plan. The diff preserves the five range dummies, existing tests and real-time test list. The penalty and HUD settings have the specified defaults and ranges.

- Godot 4.7.2 import exited successfully. Typecheck reported `TYPECHECK DONE checked=92 bad=0`.
- Fixed-timestep GUT passed 297/297 tests across 56 scripts. Real-time GUT passed 34/34 across three scripts.
- The debug-overlay captures show an idle timer with an empty kills line, two cyan targets with `0/4` while running, and a white final time above `+4.00 (2 missed)`. [Spawn](../../.godot/proof/043-spawn.png) · [Running](../../.godot/proof/043-running.png) · [Finish](../../.godot/proof/043-finish.png)

## Minor, not fixing

None.

## Verdict

fix and run round 2

## Filter result
| # | Verdict | Reason (one line) |
|---|---|---|
| 1 | drop | `tests/run/test_course_run_targets.gd:154-168` is the test the plan specifies for behaviour 6. No file overrides the rifle's physics priority, so the "rifle at 101" scenario can't happen here. It is a hypothetical test-strength worry, not a plan mismatch. |
| 2 | drop | `test_finish_with_misses` (lines 116-129) checks what the plan's "Finish with misses" bullet lists. `course_run.gd:75-78` sets `last_result` and despawns before it emits, as behaviour 7 requires. The finding only says a reordering could slip past the test, and nothing is reordered. |

Kept: 0 of 2.
