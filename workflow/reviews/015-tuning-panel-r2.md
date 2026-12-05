# Review: 015-tuning-panel (#15), round 2

- Plan: workflow/plans/015-tuning-panel.md
- Reviewed commit: cde4a9e273b0db645f6b4f594e2a8df715da32d9
- Diff reviewed: 36a9c509ebb3011e66d70e918794fd770c7a0077..cde4a9e273b0db645f6b4f594e2a8df715da32d9
- Reviewer: Codex (GPT-6)
- check.ps1: passed in Implement at the reviewed commit, per the supplied result.

## Findings

1. **Plan mismatch** — `workflow/plans/015-tuning-panel.md:71` (round 1 finding 6). The approved movement check still requires a higher apex when Gravity goes from 800 to 400 u/s². A playtester making those two jumps gets longer airtime with approximately the same apex. SUCC derives launch speed from both gravity and configured jump height (`addons/SUCC/scripts/succ.gd:480`). The passing test explicitly checks for the same apex (`tests/debug/test_tuning_panel_movement.gd:75`). The owner can resolve the discrepancy by approving longer airtime at the same apex as the acceptance criterion.

## Minor, not fixing

None new.

## Previous findings (round 2)

- **1 — fixed.** The open panel handles Esc before GUI dispatch, closes through the existing mouse-recapture path and consumes the event. The new regression test focuses the Gravity field and closes the panel with one physical Escape key event.
- **6 — not fixed.** The approved gravity criterion and the movement test still disagree.
- The round 1 filter classified findings 2–5 as minor.

## Verification

- Confirmed the tracked tree was clean, the plan was committed and HEAD matched the requested commit before testing. The runtime diff changes only input handling and disables the new callback on both setup failure paths. The test diff adds one regression case. The round introduces no feel values, test removals, relaxed assertions or changes to the real-time test list.
- Godot 4.7.2 import passed. Typecheck printed `TYPECHECK DONE checked=133 bad=0`. Fixed-FPS GUT passed 431/431 tests across 81 files, including 15/15 panel tests and 3/3 panel movement tests. Real-time GUT passed 34/34 tests across three files.
- The existing [proof screenshot](../../.godot/proof/tuning_panel_proof.png) shows all 13 rows beside the debug overlay.

## Verdict

fix and run round 3
