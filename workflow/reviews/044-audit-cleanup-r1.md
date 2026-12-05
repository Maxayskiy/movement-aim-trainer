# Review: 044-audit-cleanup (#44), round 1

- Plan: workflow/plans/044-audit-cleanup.md
- Reviewed commit: c963b25801b040b15c7a331b201e01a1683ce870
- Diff reviewed: main...c963b25801b040b15c7a331b201e01a1683ce870
- Reviewer: Codex (GPT-6)
- check.ps1: passed in Implement at the reviewed commit, as supplied. Review independently ran Godot 4.7.2 import, typecheck and both GUT suites.

## Findings

1. **Plan mismatch**: `tests/debug/test_debug_overlay_link.gd:89`
   - The teardown test adds the host first and the player containing the overlay second. Godot exits siblings in reverse order, so the overlay exits while the host is still in the tree. Behaviour 2 explicitly asks the link test to cover the opposite order.
   - If the link tried to reconnect through the host's scene tree after the host had exited, this test would still pass. Add the player first, add the host second, and retain the link through `scene.free()`. Record the exit order so a future fixture change cannot silently reverse it.
2. **Plan mismatch**: `.claude/skills/ideas/SKILL.md:11`
   - The owner-approved removal command still repeats the worktree `--force` rule. The plan's hand-back check requires that rule to appear only in Implement's Merge step 8.
   - Searching both active skills for `--force` returns this line and `.claude/skills/implement/SKILL.md:64`. Removing the parenthetical preserves the approval question and the explicit removal command.

## Minor, not fixing

- `src/player/fov_math.gd:16` assumes the FOV type exists in the table. A hand-edited resource with an out-of-range integer now triggers a dictionary lookup error where the old code used vertical FOV. The settings inspector offers only the three supported values.

## Verification

- Confirmed the tracked tree was clean and the plan was committed at the reviewed HEAD before testing. All five new test files were present. Existing tests and the real-time suite list were unchanged.
- Import exited 0. Typecheck reported `TYPECHECK DONE checked=120 bad=0`. Fixed-step GUT passed 383/383 tests across 75 scripts at 128 FPS. Real-time GUT passed 34/34 across three scripts.
- Traced time and delta formatting into the HUD, FOV conversion into camera setup and the overlay, and result tick rates into the run clock. Checked overlay discovery and replacement, gate and health-label visibility, idle caching, live edits, silent dummy respawn, result rebuilds and the hit-marker loops. No new gameplay sliders or hard-coded feel values appeared in the diff.
- Checked D2–D11 and P6 against the active instructions, design document and audit procedure. The quality-log edit is confined to step 6.
- Inspected Implement's main-scene screenshot. It shows the debug panel, gates and HUD at spawn. Dummy health text is outside the captured view, so visual verification of that item remains open. Its visibility and text updates passed the Godot tests. [Screenshot](../../.godot/proof/course_01.png)

## Verdict

fix and run round 2

## Filter result
| # | Verdict | Reason (one line) |
|---|---|---|
| 1 | keep | In tests/debug/test_debug_overlay_link.gd:86-96 the player is added after the host. Godot exits siblings in reverse order, so the overlay leaves first. Plan behaviour 2 asks for the host to leave first, so the test doesn't cover the required order. |
| 2 | keep | .claude/skills/ideas/SKILL.md:11 still says "(no `--force`)". The plan's grep proof wants the --force worktree rule only in implement/SKILL.md, and a search finds it in both files. |

Kept: 2 of 2.
