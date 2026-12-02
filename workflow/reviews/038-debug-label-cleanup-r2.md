# Review: 038-debug-label-cleanup (#38), round 2

- Plan: workflow/plans/038-debug-label-cleanup.md
- Reviewed commit: d955350a59bc7f814f5ada5adaee7649d082ce65
- Diff reviewed: `ca5d34a48f52095b468028db0cbb48827daa897d..d955350a59bc7f814f5ada5adaee7649d082ce65`
- Reviewer: Codex (GPT-6)
- check.ps1: passed in Implement at the reviewed commit, per the supplied result. Review independently ran the Godot steps from a clean worktree with the plan committed.

## Findings

No findings. The diff addresses the two kept findings. It adds teardown coverage, restores the original fade test and preserves the existing gameplay settings and test-suite assignments.

## Minor, not fixing

None new.

## Previous findings (round 2)

1. **Fixed.** The fade test file matches its pre-feature version at `88a1e70`. Its restored `test_clear_hides_at_once` calls `HitMarkerFade.clear()` and verifies zero alpha at the same timestamp. Keeping the method resolves Q8's mistaken assumption that it had no test caller.
2. **Fixed.** When the overlay exits, a detached health label now returns before accessing the scene tree. A live label still subscribes for a replacement overlay. The new test frees the actual movement course and asserts zero engine errors. That test and the existing replacement-overlay test both passed. Neither suite emitted the round-1 teardown error.

## Verification

- Godot 4.7.2 import exited zero. Typecheck printed `TYPECHECK DONE checked=62 bad=0`. Godot logged a Windows root certificate store error at startup and completed all four steps.
- Fixed-fps GUT passed 202/202 tests across 36 scripts, including all five health-label tests and all five fade tests.
- Real-time GUT passed 34/34 tests across three scripts covering the overlay, debug hit markers and hit feedback.
- The main-scene screenshot helper reported `SCREENSHOT OVERLAYS 1`. [Overlay screenshot](../../.godot/proof/038-review-r2.png)

## Verdict

ready to merge
