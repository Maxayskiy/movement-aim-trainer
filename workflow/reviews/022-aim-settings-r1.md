# Review: 022-aim-settings (#22), round 1

- Plan: workflow/plans/022-aim-settings.md
- Reviewed commit: ec904152fabd463845c236a2afaaa1f069068c12
- Diff reviewed: main...ec904152fabd463845c236a2afaaa1f069068c12
- Reviewer: Codex (GPT-6)
- check.ps1: passed in Implement at the reviewed commit, per the supplied result.

## Findings

1. **Plan mismatch** — `tests/player/test_aim_setup.gd:44`. The type-switch test sets `VERTICAL` before spawning the player. Dropping the `_last_fov_type` comparison from the setup would still pass this test and the pure math tests. In the remote inspector, switching a running player from h4:3 to vertical at 110 would then leave the camera at 93.93° while F3 reports 110° vertical. Let the first frame apply h4:3, change only the type, and assert the actual camera reaches 110° on the next process frame.

2. **Plan mismatch** — `tests/player/test_aim_setup.gd:20`. The first-frame test starts with SUCC's mouse values already at the expected defaults. For example, deleting the assignment to `degrees_per_unit` leaves the suite green, including the turn test, which supplies radians directly. A player config starting at 0.044 would then turn 13.2° for 100 counts at sensitivity 3.0. Seed a per-test copy of the config and the camera rig with conflicting mouse values before the first process frame, then assert that all three are overwritten. Exercise the cache condition from behaviour 7 as well by changing a destination after setup and checking that an unchanged setting leaves it alone on the next frame.

3. **Plan mismatch** — `tests/unit/test_fov_math.gd:33`. The ultrawide assertion covers the formula, but no test checks the projection mode of the player camera. Setting the scene camera to `KEEP_WIDTH` would pass the angle and overlay assertions while a player widening the window would lose vertical view. Assert `Camera3D.KEEP_HEIGHT` on the instantiated camera to cover behaviour 5.

## Minor, not fixing

- `src/player/aim_setup.gd:29` — Clearing the entire settings reference in the remote inspector after startup causes a null access each process frame until a resource is assigned again. Playing the course and editing the four settings use an assigned resource.

## Verification

- The working tree was clean and the plan was committed before testing. Godot 4.7.2 import exited 0. Typecheck printed `TYPECHECK DONE checked=112 bad=0`. Fixed-FPS GUT passed 354/354 tests across 69 scripts. Real-time GUT passed 34/34 across three scripts. Godot also logged a Windows root certificate store read error during startup. All four steps exited 0.
- Traced captured motion through SUCC's `screen_relative` handler, sensitivity scaling and pitch inversion. Checked the slider ranges, resource defaults, FOV conversions, scene wiring, live update guards, startup fallbacks and F3 formatting. The diff contains only planned source, scene, resource and new test files with their Godot UIDs. Existing tests, addons and the real-time test list had no changes.
- Inspected the existing 1920×1080 course screenshot. The F3 panel displays `sens     3.00` and `fov      110 h4:3 (94° v, 125° h)`. [Course screenshot](../../.godot/proof/course_01.png)

## Verdict

fix and run round 2

## Filter result

| # | Verdict | Reason |
|---|---|---|
| 1 | keep | `test_fov_type_switch_keeps_number` sets VERTICAL before spawn, so no live h4:3 to vertical switch is tested (behaviour 6). Dropping the `_last_fov_type` check at `aim_setup.gd:36` leaves the suite green. |
| 2 | keep | The test starts at SUCC's defaults (3.0, 0.022), so deleting the `degrees_per_unit` write still passes (behaviour 8). The turn test passes radians directly. |
| 3 | minor | Code is correct: no `keep_aspect` override in `src/`, `levels/` or `tests/`. The plan's test list doesn't ask for this assertion. |

Kept: 2 of 3.
