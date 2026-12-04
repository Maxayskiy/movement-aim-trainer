# Review: 042-run-gates (#42), round 1

- Plan: workflow/plans/042-run-gates.md
- Reviewed commit: b30e346459d31b96eb1251cac97924580eadc1b2
- Diff reviewed: main...b30e346459d31b96eb1251cac97924580eadc1b2
- Reviewer: OpenAI Codex (GPT-6)
- check.ps1: passed in Implement at the reviewed commit, per the owner. Review independently ran the Godot steps.

## Findings

No findings.

- Verified the committed plan and clean tracked tree at HEAD before testing. The diff adds the planned run logic, HUD, scene wiring and tests. It preserves the existing tests and real-time test list.
- Checked swept crossings in both directions, inclusive rectangle edges, flying restarts, backwards cancellations, finish and reset signals, and same-tick start-before-finish ordering. Traced the actual player's hull and respawn signal through the course wiring. The movement tests check the crossing tick against recorded hull positions and exercise both a fall and a teleport through the start plane.
- Checked whole-tick results, centisecond truncation, frozen finish time, null references, live HUD settings and gate dimensions. The gate meshes have no collision, follow the F3 panel in play and stay visible in the editor. The course places the HUD timer independently of the debug overlay.
- Inspected the [spawn screenshot](../../.godot/proof/movement_course.png). It shows the green gate and direction marker with the debug panel open and the grey idle timer under the speedometer. Running and finished text and colours were verified by GUT. Separate screenshots of those states were unavailable for inspection. The owner playtest is scheduled after merge.

### Independent Godot output

Import exited 0. Godot logged a Windows root certificate store error at startup. Typecheck and both GUT processes completed successfully.

| Check | Output |
| --- | --- |
| Typecheck | `TYPECHECK DONE checked=79 bad=0` |
| GUT at 128 fixed FPS | 46 scripts, 253/253 tests passed, 5,267 assertions |
| GUT in real time | 3 scripts, 34/34 tests passed, 168 assertions |

## Minor, not fixing

- `src/ui/run_timer_label.gd:20` — If a level author sets the initial idle colour to transparent black, it equals the initial cached colour. The first update skips the override and the idle timer uses the theme colour until a different state colour is applied. The shipped course uses opaque grey, and players have no HUD colour control for this label.

## Verdict

ready to merge
