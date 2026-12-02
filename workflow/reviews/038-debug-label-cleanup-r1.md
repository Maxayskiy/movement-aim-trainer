# Review: 038-debug-label-cleanup (#38), round 1

- Plan: workflow/plans/038-debug-label-cleanup.md
- Reviewed commit: ca5d34a48f52095b468028db0cbb48827daa897d
- Diff reviewed: `main...ca5d34a` was empty because main already points to the merge. I reviewed `a8ac587..ca5d34a` (first parent to merge) and isolated the implementation with `88a1e70..ca5d34a`. The merged tree matches implementation commit `b3e9be8`. The plan was committed and the tracked tree was clean before testing.
- Reviewer: Codex (GPT-6)
- check.ps1: passed in Implement at the reviewed commit, per the supplied result. Review ran Godot import, typecheck and both GUT suites. See the runtime error below.

## Findings

1. **Rule break** — `tests/unit/test_hit_marker_fade.gd:47` (pre-change). The implementation deleted `test_clear_hides_at_once`. Q8 assumed `clear()` had no test caller, but this test showed a marker at 10.0 seconds, called `clear()`, and asserted zero alpha at the same timestamp. With the original test restored, its typed call fails to compile against the changed class. The green run therefore omits an existing regression test that the plan explicitly requires. Restore the test and method unless the owner approves retiring that coverage.

2. **Bug** — `src/debug/debug_health_label.gd:63`. When the course is freed, the labels can leave the tree before the player's overlay. They still receive its `tree_exiting` signal and call `_listen_for_overlay()`. At line 45, `get_tree()` returns null and accessing `node_added` raises a script error. The fixed-fps run reproduced this in `test_course_geometry.gd:37` while freeing the actual course. The real-time suite reproduced it during hit-feedback teardown. Closing the course exercises this path in ordinary play. Guard the reconnection on the label still being in the tree and retain the replacement-overlay subscription for live labels.

## Minor, not fixing

- `src/debug/debug_health_label.gd:22` schedules a second group lookup when the first misses. A dummy started without a player can search twice during startup despite behaviour 7 specifying one search. The retry is bounded and has no visible effect.

## Verification

- Godot 4.7.2 imported the project and printed `TYPECHECK DONE checked=62 bad=0`. Fixed-fps GUT passed 200 tests across 36 scripts. Real-time GUT passed 34 across 3. Both exited zero despite the teardown errors. The new label suite passed 4/4 and the node-reference suite passed 1/1.
- Traced label ownership, capsule resize emissions, head gap, scene font settings, panel visibility and rounded health text. Checked late, removed and replacement overlays, label-free dummy death and respawn, and all five player-scene node references through their signal hookups.
- Checked the speed helper comment, all five AGENTS.md pattern lines, null export handling, obsolete lookups and scope. The real-time test list and gameplay feel values are unchanged. The existing fade test was the only existing test file edited by the implementation.
- The main-scene screenshot helper reported `SCREENSHOT OVERLAYS 1` and saved [the overlay screenshot](../../.godot/proof/038-review-r1.png).

## Verdict

fix and run round 2

## Filter result

| # | Verdict | Reason |
|---|---|---|
| 1 | keep | Confirmed. `test_clear_hides_at_once` existed at 88a1e70 and was deleted in the diff. Test-deletion rule, so the "Will a player hit this?" bar doesn't apply. |
| 2 | keep | Confirmed. `_on_overlay_exiting` (line 61) calls `_listen_for_overlay()` unguarded; line 45 calls `get_tree()`, null once the label has left the tree. Teardown errors reproduced in both suites. Not re-run by the filter. |

Kept: 2 of 2.
