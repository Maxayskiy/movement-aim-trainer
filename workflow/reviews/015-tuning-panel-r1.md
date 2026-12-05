# Review: 015-tuning-panel (#15), round 1

- Plan: workflow/plans/015-tuning-panel.md
- Reviewed commit: 36a9c509ebb3011e66d70e918794fd770c7a0077
- Diff reviewed: main...36a9c509ebb3011e66d70e918794fd770c7a0077
- Reviewer: Codex (GPT-6)
- check.ps1: passed in Implement at the reviewed commit, per the supplied result. Review independently ran Godot import, typecheck and both GUT runs.

## Findings

1. **Bug** — `src/debug/tuning_panel.gd:69`. Esc leaves the panel open while editing a number. The focused LineEdit consumes the key before the panel's unhandled-input callback. In the proof scene, I focused Gravity, entered a value and sent a physical Escape key event through the viewport. The panel stayed open. A playtester needs a second press to resume mouse look. The existing Esc test starts with no focused field.

2. **Plan mismatch** — `src/debug/tuning_row.gd:84`. Typing only updates movement on submission or focus loss. With Gravity selected, I replaced 800 with 400 and kept the field focused. The config still held 20.32 m/s², so the next physics tick used the old gravity. The typed-number test explicitly emits `text_submitted`, skipping the interval when behaviour 7 requires the edit to be live.

3. **Bug** — `src/debug/tuning_row.gd:55`. The number field bypasses the entry's bounds. Entering 0 for Gravity writes 0 into the config while the slider stops at 200 u/s². A playtester who drops a digit can disable both downward acceleration and jump impulse. Exact entries between slider steps should remain possible within the configured range.

4. **Bug** — `src/debug/tuning_units.gd:53`. Display rounding changes values during copying and editing. With Max air speed set to 0.1 u/s, Copy produced `max_air_speed = 0  # 0.1 u/s`. Loading the pasted resource gave 0, losing the tuned value. The same formatter also feeds the number field back into the config on focus loss: submitting Gravity 801.003 in a focused field left 801.0 u/s². Preserve the underlying number across submission and clipboard serialization.

5. **Plan mismatch** — `src/debug/tuning_panel.gd:121`. The row minimum widths override the exported panel width. At the default font size, Godot reported a 483 px panel for both the 420 px default and the 240 px minimum. A playtester trying to reclaim screen space with the layout control sees no change across that part of its range.

6. **Plan mismatch** — `tests/debug/test_tuning_panel_movement.gd:75`. The approved movement check asks for a higher apex at 400 u/s² than at 800. The test asserts equal apex within tolerance and longer airtime. SUCC computes jump impulse as `sqrt(2 * gravity * jump_height)`, so the implemented test reflects how the controller works. The owner should reconcile the acceptance criterion with that movement contract before round 2. Changing the controller to satisfy the current wording would change jump behaviour beyond this panel.

## Minor, not fixing

- `src/debug/tuning_panel.gd:61` — In the desktop proof scene, the child requests a visible mouse before the SUCC parent's ready callback captures it. This affects interactive use of the start-open proof scene. The normal player opens the panel with F1 after startup.

## Verification

- Confirmed a clean tracked tree, a committed plan and the requested HEAD before testing. Checked all 13 entries, input and scene wiring, the release gate, mouse-look and rifle guards, disk defaults, reset, copy, respawn and the movement tests. The diff adds tests and leaves the real-time test list intact.
- Godot 4.7.2 import passed. Typecheck printed `TYPECHECK DONE checked=133 bad=0`. Fixed-FPS GUT passed 430/430 tests across 81 files. Real-time GUT passed 34/34 across three files.
- Inspected the existing [proof screenshot](../../.godot/proof/tuning_panel_proof.png). All 13 rows, defaults, applicable units and both buttons are visible beside the debug overlay.

## Verdict

fix and run round 2

## Filter result

| # | Verdict | Reason |
|---|---|---|
| 1 | keep | `_unhandled_input` (tuning_panel.gd:69) only sees Esc if the focused LineEdit doesn't consume it; reproduced in the proof scene; breaks behaviour 2. |
| 2 | minor | Row writes on Enter or focus loss (tuning_row.gd:84, 117); "at once" read as satisfied on submit. |
| 3 | minor | `set_display_value` does not clamp (tuning_row.gd:55); plan states no bound; dev panel, Reset fixes it. |
| 4 | minor | `format_number` turns stored values under 0.005 into "0" (tuning_units.gd:38); only extreme values hit it. |
| 5 | minor | `panel_width` is overridden by the rows' minimum widths (tuning_panel.gd:121); dev layout export only. |
| 6 | keep | Plan asks for a higher apex at 400 than at 800; test asserts equal apex. The owner must reconcile plan and SUCC (apex = sqrt(2*g*h)). |

Kept: 2 of 6.
