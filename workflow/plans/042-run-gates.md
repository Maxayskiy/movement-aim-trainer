# Start and finish gates, run timer and restart
Issue: #42
Status: approved

Feature 1 of the roadmap's phase 2 order. Crossing an invisible start gate starts a timed run, and crossing a finish gate ends it. A HUD timer under the speedometer shows the time in `m:ss.mm`. R, falling off, or crossing the start gate backwards cancels the run. Targets in a run (item 2) and results with a session best (#20) come later and build on this feature's signals.

Branch `feat/042-run-gates` from main.

Approach (chosen): **gates are data, the run checks them.**
- `CourseGate` is a passive level piece: a rectangle with a forward direction. It knows nothing about the player.
- `CourseRun` reads the player's hull centre once per physics tick, after the player has moved. It tests that tick's path against each gate with pure `GateCrossing` math and drives a pure `RunClock`.
- A HUD label in the course scene shows `RunClock`'s time.
- design.md rule 11: the level holds the gates; the run (clock, result, reset) is a separate node, so stage chains and modes can reuse levels later.

Facts this plan relies on:
- Physics runs at 128 ticks per second (`project.godot:94`). `Engine.get_physics_frames()` counts ticks.
- `PlayerRespawn` (`src/player/respawn.gd`) handles R (`_unhandled_input`, `:32-35`) and falling below `kill_height` = −30 m (`_physics_process`, `:38-40`). Either one sets the velocity to 0, teleports the player to their start transform and emits `respawned` (`:23-29`). It is the `Respawn` child of the Player root (`src/player/player.tscn:73`).
- The player's collision hull is a box. Its `Collision` node sits 0.9145 m above the player's origin (`player.tscn:49-51`). Its global position is the hull centre.
- In `levels/movement_course/movement_course.tscn`:
  - The player spawns at (0, 0.11, 0), facing west (−X) (`:46-48`, checked by `tests/movement/test_movement_course.gd:49`).
  - The spawn pad is 10 × 6 m (x −5…5, z −3…3) (`:58-61`).
  - The strafe lane's walls are at x = −87 and −73, 107 m long, centred on z = −43.5 (`:68-77`), so the inside runs x −86.5…−73.5. Its distance lines run from z = 10 (`Line000`) to z = −90 (`Line100`) (`:82`, `:132`).
  - The HUD is `UI/HUD` (a full-rect Control on a CanvasLayer, layer 1) with the `+` `Crosshair` label at the screen centre (`:817-840`). Its theme is `assets/ui/hud_theme.tres`.
- The speedometer is a Label in `DebugOverlay` (layer 10), anchored to the screen centre, `offset_top` = 40 px, font size 28 (`src/debug/debug_overlay.tscn:31-43`, `debug_overlay.gd:26-29`).
- `DebugHealthLabel` (`src/debug/debug_health_label.gd`) finds the `DebugOverlay` through `DebugOverlay.GROUP` once, then again only if the overlay leaves or a new one is added (`node_added`). It shows itself while `overlay.panel_visible` is true.
- `CourseBox` (`src/level/course_box.gd`) is a `@tool` level piece. It builds its mesh as internal children, so a scene saves only its exports.
- `check.ps1` runs every test at `--fixed-fps 128`, apart from the three files in `$realTimeTests`. This plan's tests are all fixed-fps, so that list doesn't change.

## Behaviour
1. **Gate shape.** A gate is a flat rectangle, `size.x` wide and `size.y` high. Its bottom edge is centred on the gate's origin, and it lies in the gate's local XY plane. Forward is the gate's local −Z. The gate's scale stays 1; `size` alone sets the rectangle.
2. **Crossing.** Each tick the run takes the hull centre's position before the tick (P0) and after it (P1), both in the gate's local space. It is a **forward** crossing if `P0.z > 0 ≥ P1.z` and a **backwards** crossing if `P0.z ≤ 0 < P1.z`. In both cases the point where the segment meets the plane (z = 0) must lie inside the rectangle (|x| ≤ size.x / 2 and 0 ≤ y ≤ size.y, edges included). Otherwise there is no crossing. Because the whole path between two ticks is tested, no speed can skip a gate (a 50 m jump in one tick still counts).
3. **Start gate, forward.** It starts the run from any state: idle, running or finished. The start tick is the tick of the crossing, and the time counts from 0. A forward crossing during a run restarts it from 0 at once, with no teleport. Flying starts are allowed (no speed cap).
4. **Start gate, backwards.** While running or finished, it leaves the run: the run goes to idle and the timer shows 0. No teleport. While idle, it does nothing.
5. **Finish gate, forward.** While running, it finishes the run on that tick. The raw time is finish tick − start tick, in whole ticks. The timer freezes on it until the next forward start crossing, a backwards start crossing, or a respawn. While idle or finished, it does nothing.
6. **Finish gate, backwards.** It does nothing.
7. **Respawn.** On `respawned` (R or a fall), the run goes to idle and the timer shows 0. `respawn.gd` doesn't change.
8. **Teleports never cross.** On `respawned`, the run takes the player's new position as P0, so the teleport's path never counts as a crossing, even if it passes through a gate.
9. **Order within a tick.** The run checks the player after the player has moved that tick (`process_physics_priority` is higher than the player's). It checks the start gate first, then the finish gate. Levels must not place the two gates so that one tick's path can cross both (no guard for it).
10. **Signals** (design.md rule 8). `CourseRun` emits:
    - `run_started(tick: int)` on every forward start crossing;
    - `run_finished(result: RunResult)` on a finish;
    - `run_reset` when a backwards start crossing or a respawn moves a running or finished run to idle. Nothing is emitted when the run is already idle.
11. **Run result** (design.md rule 11). `RunResult` is plain data: `raw_ticks: int`, `tick_rate: int` (the physics ticks per second at the finish) and `seconds() -> float`. A later stage chain can list and add up results.
12. **Timer text.** `m:ss.mm`, truncated, never rounded: centiseconds = ticks × 100 ÷ tick_rate in integer division. Minutes grow past 9 (`10:00.00`). Examples at 128 Hz: 0 → `0:00.00`, 127 → `0:00.99`, 128 → `0:01.00`, 1 234 → `0:09.64`, 7 680 → `1:00.00`, 76 800 → `10:00.00`.
13. **Timer display.** A label centred horizontally, `top_offset` px below the screen centre. The default puts it just under the speedometer. It is always visible, also when the speedometer or F3 panel is hidden. While idle it shows `0:00.00`. While running it shows the live time (current tick − start tick). While finished it shows the raw time.
14. **Timer colour.** Idle: `idle_color` (slightly grey). Running: `running_color` (brighter grey, not quite white). Finished: `finished_color`, a placeholder (white) that #20 will replace. All three are read every frame, so edits apply live.
15. **Debug view.** In the game, a gate is invisible unless the F3 panel is open. Then it shows as a see-through, unshaded quad of its rectangle (green for start, red for finish) with an arrow from its centre pointing forward. In the editor it always shows, so gates can be placed. Gates have no collision: the player passes through, and shots pass through.
16. **Course layout (temporary until #21).**
    - Start gate just west of the spawn pad, facing west: centre at (−6, 0, 0), size 8 × 6 m.
    - Finish gate across the north end of the strafe lane, facing north (−Z): centre at (−80, 0, −92), size 13 × 10 m.
    - Spawning on the pad never crosses the start gate, and the default spawn → strafe lane path crosses start, then finish.

## Files to touch
New, in `src/run/`:
- `gate_crossing.gd`: `class_name GateCrossing extends RefCounted`.
  - `enum Direction { NONE, FORWARD, BACKWARD }`.
  - `static func test(from_local: Vector3, to_local: Vector3, size: Vector2) -> Direction`: behaviour 2. Pure, no scene.
- `run_clock.gd`: `class_name RunClock extends RefCounted`. Pure state, given ticks by the caller (like `FireTimer`).
  - `enum State { IDLE, RUNNING, FINISHED }` and a read-only `state`.
  - `start(tick: int) -> void`: to RUNNING from any state, with start tick = tick.
  - `finish(tick: int) -> RunResult`: only while RUNNING. It moves to FINISHED and returns the result, using `Engine.physics_ticks_per_second` as `tick_rate`. In any other state it returns null and changes nothing.
  - `reset() -> bool`: to IDLE. It returns true if the state changed.
  - `elapsed_ticks(now_tick: int) -> int`: 0 while idle, now − start while running, finish − start while finished.
- `run_result.gd`: `class_name RunResult extends RefCounted`: `raw_ticks`, `tick_rate`, `seconds()` (behaviour 11).
- `run_time_format.gd`: `class_name RunTimeFormat extends RefCounted` with `static func format(ticks: int, tick_rate: int) -> String` (behaviour 12).
- `course_gate.gd`: `@tool`, `class_name CourseGate extends Node3D`.
  - `enum Kind { START, FINISH }`, `@export var kind: Kind`, and `@export var size: Vector2 = Vector2(8, 6)`, with a setter that rebuilds the visual.
  - The visual is internal children, as in `CourseBox`: a `MeshInstance3D` with a `QuadMesh` of `size`, raised by `size.y / 2`, and a thin box arrow (0.1 × 0.1 × 1.5 m) from the quad's centre along −Z. Both use an unshaded, transparent, double-sided material in the kind's colour: start (0.2, 0.9, 0.3), finish (0.95, 0.25, 0.25), alpha 0.25 for the quad and 0.8 for the arrow. These are debug colours, so constants are fine.
  - Visibility: always in the editor (`Engine.is_editor_hint()`). In the game it follows `overlay.panel_visible`, finding the overlay the same way `DebugHealthLabel` does (once, then on `node_added` or the overlay leaving). There is no per-frame group lookup.
  - `func to_gate_local(global_point: Vector3) -> Vector3`: returns `to_local(global_point)`.
- `course_run.gd`: `class_name CourseRun extends Node`.
  - `@export var start_gate: CourseGate`, `@export var finish_gate: CourseGate`, `@export var tracked: Node3D` (in the course: `Player/Collision`), `@export var respawn: PlayerRespawn` (in the course: `Player/Respawn`; null means no respawn reset).
  - Signals as in behaviour 10. `var clock: RunClock`, and `func elapsed_ticks() -> int` using `Engine.get_physics_frames()`.
  - `_ready`: if `tracked` or either gate is null, `push_error` and turn off physics processing. Set `process_physics_priority = 100`, store P0 and connect `respawn.respawned`.
  - `_physics_process`: read P1, test the start gate, then the finish gate, act per behaviours 3 to 6, then P0 = P1.
  - On `respawned`: `clock.reset()` (emit `run_reset` if it returned true), then P0 = the tracked position (behaviour 8).
- `src/ui/run_timer_label.gd`: `class_name RunTimerLabel extends Label`.
  - `@export var run: CourseRun` and the Sliders below.
  - `_process`: sets the text from `RunTimeFormat.format(run.elapsed_ticks(), Engine.physics_ticks_per_second)` and the colour by `run.clock.state`, and applies `top_offset` (to both `offset_top` and `offset_bottom`, like the speedometer) and the font size only when they change (a `_last_*` cache).
  - If `run` is null it shows `0:00.00` in `idle_color` and raises no error.
- Tests: see How to test.

Changed:
- `levels/movement_course/movement_course.tscn`:
  - Add a `Gates` Node3D with `StartGate` and `FinishGate` (`CourseGate`, behaviour 16).
  - Add a `CourseRun` node at the root (not under `Gates`), with `start_gate`, `finish_gate`, `tracked = Player/Collision` and `respawn = Player/Respawn`.
  - Add `UI/HUD/RunTimer` (`RunTimerLabel`, `run = CourseRun`), anchored to the screen centre, 400 px wide, centred text, using the HUD theme.

Not touched: `src/player/` (including `respawn.gd`), `src/debug/`, every existing test, anything in `addons/`, `check.ps1`.

## Sliders
| Name | Where | Default | Range | Notes |
|---|---|---|---|---|
| `size` | `CourseGate` | 8 × 6 m | 0.5–100 m each | Per gate, set in the level. |
| `top_offset` | `RunTimerLabel` | 80 px | 0–500, step 1 | Below the screen centre. Not `offset_top`: `Label` already has that property. Sets both `offset_top` and `offset_bottom`; the speedometer's top is at 40 px with a 28 px font. |
| `font_size` | `RunTimerLabel` | 28 | 12–96, step 1 | |
| `idle_color` | `RunTimerLabel` | (0.6, 0.6, 0.6, 1) | any | Slightly grey. |
| `running_color` | `RunTimerLabel` | (0.85, 0.85, 0.85, 1) | any | Brighter grey, not quite white. |
| `finished_color` | `RunTimerLabel` | (1, 1, 1, 1) | any | Placeholder until #20. |

## How to test
Run `powershell -NoProfile -ExecutionPolicy Bypass -File workflow/tools/check.ps1`. It must pass. Positions are checked to ±0.001 m, and ticks exactly.

**`tests/unit/test_gate_crossing.gd`** (pure, size 8 × 6 unless stated):
- (0, 1, 1) → (0, 1, −1): FORWARD. (0, 1, −1) → (0, 1, 1): BACKWARD. (2)
- Both points on one side ((0, 1, 2) → (0, 1, 0.5); (0, 1, −2) → (0, 1, −0.5)): NONE. No movement: NONE. (2)
- Edge rules: (0, 1, 0.5) → (0, 1, 0) is FORWARD; (0, 1, 0) → (0, 1, 0.5) is BACKWARD; (0, 1, 0) → (0, 1, −0.5) is NONE. (2)
- Rectangle: crossing at x = 4 (on the edge) counts, at x = 4.01 doesn't; at y = 0 and y = 6 counts, at y = −0.01 and 6.01 doesn't. (2)
- Slanted path: (−10, 1, 5) → (10, 1, −5) meets the plane at x = 0: FORWARD. (−10, 1, 1) → (−2, 1, −1) meets it at x = −6: NONE. (2)
- High speed: (0, 1, 50) → (0, 1, −50): FORWARD. (2)

**`tests/unit/test_run_clock.gd`** (pure):
- New clock: IDLE, `elapsed_ticks(500)` = 0, `finish(10)` returns null and stays IDLE, `reset()` returns false. (5, 10)
- `start(100)`: RUNNING, elapsed at 228 = 128. `start(300)` while running restarts it: elapsed at 310 = 10. (3)
- `start(100)`, `finish(1334)`: the result's `raw_ticks` = 1234, `tick_rate` = 128, `seconds()` = 9.640625. FINISHED, and elapsed at 5000 is still 1234. A second `finish(2000)` returns null and the time stays 1234. (5, 11)
- `reset()` from RUNNING and from FINISHED returns true, goes to IDLE, and elapsed = 0. (4, 7)
- `start` from FINISHED goes to RUNNING with the new start tick. (3)

**`tests/unit/test_run_time_format.gd`** (pure): every example in behaviour 12, plus 1 → `0:00.00` and 6 399 → `0:49.99` at 128 Hz, and 100 → `0:01.00` at 100 Hz. (12)

**`tests/run/test_course_run.gd`** (a scene built in code: two `CourseGate`s, a plain `Node3D` as `tracked`, and a `CourseRun`. The test moves `tracked` and waits one `physics_frame` per step. Ticks come from `Engine.get_physics_frames()`. `watch_signals` is on `CourseRun`):
- Start gate at the origin facing −Z, finish gate at (0, 0, −20) facing −Z, both 8 × 6.
- **Start:** move from z = 1 to z = −1: `run_started` once, RUNNING. (3, 10)
- **Finish:** after the start, wait 10 ticks, then cross the finish: `run_finished` once with `raw_ticks` = finish tick − start tick (recorded in the test), and FINISHED. A second finish crossing does nothing. (5, 10)
- **Frozen time:** after the finish, `elapsed_ticks()` stays the same over 20 more ticks. (5)
- **Restart:** during a run, cross the start gate forward again (go back around it, outside its rectangle, then through it): a second `run_started`, and elapsed restarts from 0. (3)
- **Backwards start:** while running, cross the start gate backwards: `run_reset` once, IDLE, `elapsed_ticks()` = 0. Do the same after a finish: `run_reset`, IDLE. While idle: no signal. (4, 10)
- **Finish backwards:** while running, cross the finish gate backwards: nothing changes. While idle, cross the finish gate forward: no `run_finished`. (5, 6)
- **High speed:** move `tracked` from z = 30 to z = −30 in one tick (through both gates, start first). `run_started` fires, then `run_finished` fires on the same tick with `raw_ticks` = 0. This documents behaviour 9's order; levels must avoid it. (2, 9)
- **Miss:** cross the start gate's plane at x = 5 (outside its 8 m width): no signal. (2)
- **No gates:** a `CourseRun` with a null gate raises `push_error` (assert the error) and doesn't crash. (Robustness)

**`tests/run/test_course_run_respawn.gd`** (MovementRig with `player.tscn`, a start gate and a finish gate, and a `CourseRun` with `tracked` = the player's `Collision` and `respawn` = its `Respawn`):
- **Order:** the player starts 0.5 m behind the start gate and gets 10 m/s forward. The run starts on the tick the hull centre first passes the plane. Record each tick's position: the start tick is the first tick whose position is past the plane. (2, 9)
- **Respawn resets:** during a run, call `respawn.respawn()`: `run_reset` once, IDLE, timer 0. (7)
- **Teleport doesn't cross:** in its own test, the player is created with its transform at z = −5 (on the start gate's forward side, before the finish gate), so that is its respawn point. While idle, set `global_position` to z = +10 (behind the start gate) and wait a tick. Then call `respawn.respawn()`: the teleport path +10 → −5 passes forward through the start gate. Over the next 5 ticks no `run_started` fires and the run stays IDLE. (8)
- **Fall:** drop the player below −30 m during a run: `run_reset`, IDLE. (7)

**`tests/ui/test_run_timer_label.gd`** (a `CourseRun` scene as above plus a `RunTimerLabel` with `run` set):
- `test_default_layout`: a new label has `top_offset` 80 and font size 28. (13, Sliders)
- Idle: text `0:00.00`, colour `idle_color`. (13, 14)
- Running: after starting and waiting 128 ticks, the text is `0:01.00` (or `0:01.01` if a frame of the label passes between the tick and the read; assert the text equals `format(run.elapsed_ticks(), 128)`). Colour `running_color`. (13, 14)
- Finished: text = `format(result.raw_ticks, 128)`, colour `finished_color`, and the same 30 frames later. (13, 14)
- Live: change `running_color` while running; the next frame uses it. Change `top_offset` to 120; the label's `offset_top` and `offset_bottom` are 120. (14, Sliders)
- No run: `run` null, no error, text `0:00.00`. (13)

**`tests/movement/test_course_gates.gd`** (loads `movement_course.tscn`):
- `Gates/StartGate` is START at (−6, 0, 0) facing −X, 8 × 6. `Gates/FinishGate` is FINISH at (−80, 0, −92) facing −Z, 13 × 10. (16)
- `CourseRun`'s exports point at the two gates, `Player/Collision` and `Player/Respawn`. `UI/HUD/RunTimer.run` is the `CourseRun`. (16)
- The player's spawn hull centre is on the start gate's back side (local z > 0), and the run is still IDLE after 10 ticks of standing still. (16)
- With the F3 panel hidden, both gates' visuals are hidden; after toggling it on, they're visible. (15)

**Stop-and-report rule** (as in earlier plans): if a test can't pass as written, stop and report measured against expected. Don't change tolerances, expected numbers or `addons/`. The user decides.

**Screenshot proof** (debug overlay on):
1. `workflow/tools/screenshot.ps1` on the movement course: the player at spawn facing west, the green start gate quad and arrow in view, and the timer `0:00.00` in grey under the speedometer.
2. With the game running (godot-ai), after walking through the start gate: the timer running in brighter grey.
3. At the strafe lane's north end, after crossing the finish gate: the red finish gate in view and the frozen time in white.

**Playtest** (by the user, after the merge): run spawn → start → strafe lane → finish. Check that R and falling reset the timer, that walking back through the start gate cancels the run, and that a flying start through the start gate restarts at 0.

## Out of scope
- Targets in a run, the miss penalty and "targets left" on the HUD (phase 2 item 2).
- Results, session best and finish colours by personal best (#20).
- Stage chains, per-stage splits and cumulative timers.
- Sub-tick crossing offsets (a fraction of a tick, as shavit's bhoptimer does). Times stay whole ticks.
- Start-zone speed caps or standing starts (surf-timer style start boxes).
- The real timed course (#21). The gates here are a temporary layout.

## Research: CS:S surf timers and Momentum Mod
Sources: shavit's bhoptimer, the Momentum Mod `game` repo (develop branch), GOKZ.
- **Zones:** box volumes (trigger brushes or boxes placed by a plugin), not planes. The timer starts when the player leaves the start zone (shavit resets it on every tick inside) and stops on the tick they enter the end zone. Run time = end tick − start tick.
- **Start-zone speed limits:** Momentum caps speed at 260 inside the zone and 350 on exit. Shavit has a max prestrafe and needs the player on the ground for 0.5 s. We allow flying starts on purpose, so none of this is used.
- **Sub-tick offsets:** shavit sweeps the player hull between the two ticks and adds the crossing fraction. Momentum has the same code, but every call to it is commented out, so its times are whole ticks.
- **Display:** Momentum stores whole ticks and truncates; its HUD shows 2 decimals.
- **Stages (for later chains):** a split counts only if its stage number is higher than the last one, and each stage's ticks are kept next to the total.
- **Box vs plane (decided: plane):** a plane gives the direction for free and a swept test can't be skipped at any speed. A box's main use is a start zone with speed rules, which we don't want.
