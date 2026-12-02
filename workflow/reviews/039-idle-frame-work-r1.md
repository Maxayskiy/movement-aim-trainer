# Review: 039-idle-frame-work (#39), round 1

- Plan: workflow/plans/039-idle-frame-work.md
- Reviewed commit: d982f38f3deb9af2139279d649eb8177b59b48bc
- Diff reviewed: main...d982f38f3deb9af2139279d649eb8177b59b48bc
- Reviewer: Codex (GPT-6)
- check.ps1: passed in Implement at the reviewed commit, per the owner.

## Findings

1. **Plan mismatch** at `src/ui/hit_feedback.gd:33`. Every idle frame assigns the configured duration before checking alpha. A duration edit can therefore revive the last hit. For example, let a 0.1 s marker fade out, then increase its duration to 1 s at 0.3 s after the hit. The next frame computes alpha near 0.7 and draws the X again. A player tuning the marker during a session can see hit feedback without landing another shot. Behaviours 1 and 2 defer idle edits to the next hit, whose handler already reads the current duration.

2. **Plan mismatch in test coverage** at `tests/ui/test_hit_feedback_idle.gd:99`. The fade test reads the view's alpha after expiry and then resets the draw counter. If the implementation sets alpha to zero but skips the final redraw, all its assertions still pass and the last rendered X can remain on screen. Record the view's alpha in the draw callback and check that the fade ends with one draw at zero before the 30 idle frames.

3. **Plan mismatch in test coverage** at `tests/debug/test_debug_overlay_idle.gd:62`. The first-visible-frame test checks speed and Jump, but moving `sampler.add_frame` below the visibility guard would still pass. The existing performance-line test starts with the panel visible. A player who spends a sampling interval with F3 closed would see blank or stale performance figures on opening it. Exercise a full sampling interval while hidden and assert the sample is available before opening the panel.

## Verification

- Godot 4.7.2 import exited successfully. Typecheck printed `TYPECHECK DONE checked=65 bad=0`. GUT passed 210/210 tests at 128 fixed FPS and 34/34 in real time. Godot also logged a root certificate store error during startup.
- Traced rifle hits through the fade and marker view, F3 through the overlay's frame update, and debug spheres through expiry, cap eviction and respawn. The six key labels are cached in `_ready`. The zero and negative caps both retain one marker. Grep found one `queue_free` site and zero nested-array patterns in `hit_markers.gd`.
- The diff stays within the planned scripts, new tests and their UIDs. Existing tests, the real-time test list and gameplay settings are unchanged.
- Inspected the existing [main-scene screenshot](../../.godot/proof/movement_course.png). The debug panel, performance figures, six keys and speedometer are visible.

## Minor, not fixing

None.

## Verdict

fix and run round 2

## Filter result

| # | Verdict | Reason |
|---|---|---|
| 1 | minor | `fade.duration` is set before the idle check, so a mid-session duration edit can revive the last X. The old code did the same; only shows when tuning duration live. |
| 2 | minor | Real test gap (skipping the final alpha-0 redraw would still pass), but the plan's test spec is met. |
| 3 | minor | `add_frame` runs before the guard today; a hidden-sampling test is a coverage nicety, not required by the plan. |

Kept: 0 of 3.
