# Review: 024-png-crosshair (#24), round 1

- Plan: `workflow/plans/024-png-crosshair.md`
- Reviewed commit: `a7b69674ca3686db83bea718553cabacb1f5adb9`
- Diff reviewed: `main...a7b69674ca3686db83bea718553cabacb1f5adb9`
- Reviewer: Codex (GPT-6)
- check.ps1: passed in Implement at the reviewed commit, per the owner.

## Findings

1. **Plan mismatch** at `tests/ui/test_crosshair.gd:95`. The test reads the HUD layer from each course, then loads separate copies of HitFeedback and DebugOverlay to check their layers. Behaviour 5 calls for checking the layers that draw in each course.
   - A layer override on the player's DebugOverlay instance can put the F3 panel below the HUD. Both course assertions still pass because they read the standalone overlay scene's default. Read `Player/HitFeedback` and `Player/DebugOverlay` from each instantiated course and compare their layers with that course's HUD.

## Verification

- The tracked tree was clean and the plan was committed before testing. Godot 4.7.2 imported the project and reported `TYPECHECK DONE checked=114 bad=0`. GUT passed 367/367 fixed-FPS tests and 34/34 real-time tests. Godot logged a system certificate-store error at startup and completed all four steps.
- Traced both course HUDs and the player overlays. Checked the asset ledger, lossless import with mipmaps disabled, direct texture drawing, whole-pixel placement for odd and even sizes, live scale changes, input passthrough, null texture handling, sibling order and removal of the old theme type. Existing tests and the real-time test list are unchanged.
- In the available 1920 × 1080 course screenshot, all 88 fully opaque pixels of the 50 × 50 source PNG matched the frame at the expected offset of (935, 515). The separate first-dummy hit-marker screenshot was unavailable for visual verification. [Course screenshot](../../.godot/proof/course_01.png)

## Minor, not fixing

None.

## Verdict

fix and run round 2

## Filter result

| # | Verdict | Reason (one line) |
|---|---|---|
| 1 | keep | The test at `tests/ui/test_crosshair.gd:95-103` loads standalone `hit_feedback.tscn` and `debug_overlay.tscn`, not the instances inside each course. Plan behaviour 5 asks for the layers in both course scenes, so the test is weaker than the plan. No layer override exists today (`player.tscn` has none), but the test would not catch one. |

Kept: 1 of 1.
