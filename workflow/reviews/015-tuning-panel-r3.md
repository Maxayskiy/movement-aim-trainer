# Review: 015-tuning-panel (#15), round 3

- Plan: workflow/plans/015-tuning-panel.md
- Reviewed commit: 1ff3c188f664671f4a39e043fe376d91a919d027
- Diff reviewed: cde4a9e273b0db645f6b4f594e2a8df715da32d9..1ff3c188f664671f4a39e043fe376d91a919d027
- Reviewer: Codex (GPT-6)
- check.ps1: passed in Implement at the reviewed commit, per the supplied result.

## Findings

1. **Plan mismatch** — `tests/debug/test_tuning_panel_movement.gd:75`. The approved movement check requires a higher jump apex when Gravity drops from 800 to 400 u/s² (`workflow/plans/015-tuning-panel.md:71`). The revised test checks for √2 times the airtime and an approximately equal apex.
   - A playtester can jump from flat ground, halve Gravity in the panel, and jump again with the same Jump height. SUCC computes launch speed as `sqrt(2 * gravity * jump_height)` (`addons/SUCC/scripts/succ.gd:480`), so the second jump lasts longer and reaches approximately the same height. The test passes on the very pair of jumps that fails the playtest criterion.
   - The owner decision is whether to approve longer airtime at the same apex or retain the higher-apex requirement.

## Minor, not fixing

None new.

## Previous findings (round 2)

- **1 — not fixed** (round 1 finding 6). The tighter airtime assertion verifies SUCC's current behavior. The approved apex criterion still differs.

## Verification

- Confirmed a clean tracked tree, a committed plan, and the requested HEAD before testing. The diff contains the gravity test revision and the round-two report. The test still exercises the panel slider on a duplicated player config. The only new numeric tolerance applies to the measured airtime ratio. The diff contains no runtime, slider list, layout, or test scheduling changes.
- Godot 4.7.2 import exited successfully. Typecheck printed `TYPECHECK DONE checked=133 bad=0`. Fixed-FPS GUT reported 431/431 passing across 81 scripts. Real-time GUT reported 34/34 passing across three scripts. Godot also logged a Windows root certificate store error at startup. All four steps exited 0.

## Verdict

round 3 done, open items go to the owner
