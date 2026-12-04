# Targets in a run
Issue: #43
Status: approved

Feature 2 of the roadmap's phase 2 order (now item 1, as #42 is merged). Run targets appear when a run starts, stay dead when killed, and disappear when the run ends. Each one not killed adds a time penalty at the finish. A HUD line under the timer counts kills, and at the finish it shows the penalty instead. Results with a session best (#20), moving targets (#19) and the real course (#21) come later.

Branch `feat/043-run-targets` from main.

Approach (chosen, B): **the level holds the targets, the run holds the timing and penalty** (design.md rule 11).
- `RunTargets` is a passive level piece: a `Node3D` whose `Dummy` children are the run's targets. It spawns and despawns them and counts kills. It knows nothing about gates or time.
- `CourseRun` gets a nullable `targets: RunTargets` export and calls it on start, reset and finish. It owns the penalty slider and puts the kill counts and penalty into `RunResult`.
- The pure `RunPenalty` does the tick math.
- `Dummy` gets a `run_owned` mode: no auto-respawn, plus `spawn()` and `despawn()`.
- This is the contract #19's moving target must also meet: `spawn()`, `despawn()`, `run_owned` and the `died` signal.

Facts this plan relies on:
- Physics runs at 128 ticks per second (`project.godot:94`). Physics priorities: `Dummy` −1 (`src/targets/dummy.gd:34-37`), the rifle 0, `CourseRun` 100 (`src/run/course_run.gd:13-14`, `:30`). So within one tick a dummy respawns, then the rifle fires and kills land, then the run checks the gates.
- `CourseRun` (`src/run/course_run.gd`):
  - `_physics_process` (`:44-57`) tests the start gate, then the finish gate. A forward start calls `clock.start(tick)` and emits `run_started`. A backwards start calls `_reset()`. A forward finish calls `clock.finish(tick)` and emits `run_finished(result)` if the result isn't null.
  - `_reset()` (`:64-66`) emits `run_reset` only if `clock.reset()` returned true.
  - `_on_respawned()` (`:70-72`) calls `_reset()`, then stores P0.
- `RunClock.finish` (`src/run/run_clock.gd:24-29`) returns `RunResult.new(raw_ticks, Engine.physics_ticks_per_second)`.
- `RunResult` (`src/run/run_result.gd`) has only `raw_ticks`, `tick_rate` and `seconds()`.
- `RunTimeFormat.format(ticks, tick_rate)` (`src/run/run_time_format.gd`) returns `m:ss.mm`, truncated.
- `RunTimerLabel` (`src/ui/run_timer_label.gd:32-48`) shows `run.elapsed_ticks()` every frame: live while running, `finish − start` while finished. It caches the text and colour, and applies `top_offset` (`offset_top` and `offset_bottom`) and `font_size` only when they change (`:51-58`).
- `Dummy` (`src/targets/dummy.gd`):
  - `take_hit` (`:56-65`): on a kill it hides itself, disables `$Collision` and emits `died`.
  - `_physics_process` (`:68-73`): calls `health.tick(tick)`. When that returns true (respawn delay over) it shows itself, enables collision and emits `respawned`.
  - `health` is a `TargetHealth` (`src/targets/target_health.gd`). `reset()` (`:44-46`) makes it alive at full health. `take` on a dead target returns IGNORED (`:51-52`).
  - Its `HealthLabel` child (`DebugHealthLabel`) is hidden whenever the dummy is hidden (child of a hidden Node3D).
- `DummyConfig` (`src/targets/dummy_config.gd`): `width`, `height`, `max_health` (100), `respawn_delay` (1.0), `color` (orange (1, 0.45, 0)). The shared `src/targets/dummy_config.tres` is used by the Target Range's five dummies.
- In `levels/movement_course/movement_course.tscn`:
  - `Targets` (`:803-818`) holds the five Target Range dummies at x 46–54, z −35…−90, checked by `tests/targets/test_target_range.gd` (the node must keep exactly those five children).
  - `Gates/StartGate` is at (−6, 0, 0) facing west and `Gates/FinishGate` at (−80, 0, −92) facing north (`:820-830`).
  - `CourseRun` is at the root (`:832-837`). `UI/HUD/RunTimer` is centred, 400 px wide, 80 px below the screen centre (`:868-884`).
  - The strafe lane's inside runs x −86.5…−73.5 and z 10…−97 (walls at `:71-80`). The floor between the start gate and the lane (x −10…−70, z −15…15) is empty: the seams station starts at z ≈ −28 and the crouch tunnel is at z 31.
  - `tests/movement/test_movement_course.gd:66-84` requires every StaticBody3D under `Floor` and `Stations` to be a `CourseBox`. Dummies at the root (as in `Targets`) are not checked by it.
- `check.ps1` runs every test at `--fixed-fps 128`, apart from the three files in `$realTimeTests`. This plan's tests are all fixed-fps, so that list doesn't change.

## Behaviour
1. **Run targets.** A run's targets are the `Dummy` children of a `RunTargets` node (direct children only; other children, such as a sign, are ignored). `RunTargets` sets `run_owned = true` on each in its `_ready` and despawns them. The Target Range dummies are not run targets and keep respawning after 1 s.
2. **Hidden while idle.** A despawned target is invisible and its collision is disabled, so shots pass through it. On load, and whenever the run is idle, all run targets are despawned.
3. **Spawn on start.** Every forward start crossing (from idle, running or finished) spawns every run target: visible, collision on, alive at full health. So a restart mid-run brings killed targets back, and a damaged but not killed target heals. The kill count goes back to 0. Targets spawn before `run_started` is emitted.
4. **Stay dead.** A run-owned target that is killed stays dead (hidden, no collision) until the next spawn. `respawn_delay` doesn't apply to it.
5. **Kill count.** `RunTargets` counts the deaths of its targets since the last spawn. A target can only die once per spawn (a dead target ignores hits), so the count never passes the total. Each kill emits `kills_changed(killed, total)`, and so does each `spawn_all()` (with killed 0).
6. **Kill on the finish tick.** A kill on the same tick as the finish crossing counts. Nothing is needed for this: the rifle (priority 0) runs before `CourseRun` (priority 100).
7. **Finish.** On a finish, `CourseRun` fills the result from the clock and the targets, then despawns all targets, then emits `run_finished(result)`:
   - `targets_total` = the number of run targets, `targets_killed` = the kill count;
   - missed = total − killed;
   - `penalty_ticks` = `RunPenalty.ticks(missed, miss_penalty_seconds, tick_rate)` = missed × round(miss_penalty_seconds × tick_rate). The slider is read at the finish, so edits apply to the next finish. At 128 Hz and 2.0 s, one miss = 256 ticks.
   - `final_ticks()` = raw_ticks + penalty_ticks.
   - Killing all targets does nothing special: the run still needs the finish crossing.
8. **Reset.** A backwards start crossing or a respawn (R, falling) despawns all targets, whatever the run's state. The kill count stays until the next spawn, but nothing shows it while idle.
9. **No targets.** With `targets` null, or a `RunTargets` with no `Dummy` children, the total is 0, the penalty is 0 and `final_ticks()` equals `raw_ticks`. Everything from #42 behaves as before.
10. **Last result.** `CourseRun.last_result: RunResult` is the result of the current finish while FINISHED, and null otherwise (set to null on every start and every reset).
11. **Timer at the finish.** While finished, `RunTimerLabel` shows `RunTimeFormat.format(run.last_result.final_ticks(), tick_rate)`: the final time, penalty included. Idle and running are unchanged.
12. **Kills line.** A new HUD label under the timer, centred, `top_offset` px below the screen centre:
    - Idle: empty.
    - Running: `killed/total`, counting kills up: `0/4` at the start, `4/4` when all are dead. Empty if total is 0.
    - Finished: `+<penalty> (<missed> missed)` if missed > 0, e.g. `+4.00 (2 missed)`. Empty if missed is 0.
    - The word "targets" is never shown.
13. **Penalty text.** `RunTimeFormat.format_penalty(ticks, tick_rate)`: `+` then whole seconds, a dot and two-digit centiseconds, truncated (centiseconds = ticks × 100 ÷ tick_rate in integer division). No minutes. At 128 Hz: 512 → `+4.00`, 256 → `+2.00`, 38 → `+0.29`, 0 → `+0.00`, 8 192 → `+64.00`.
14. **Kills line colour.** `running_color` while running, `finished_color` while finished. Both are read every frame, so edits apply live.
15. **Signals** (design.md rule 8). New: `RunTargets.kills_changed(killed: int, total: int)`. `CourseRun`'s `run_started`, `run_finished` and `run_reset` are unchanged; `run_finished`'s result now carries the target counts and penalty.
16. **Look.** Run targets use `dummy.tscn` with their own config `src/targets/run_dummy_config.tres`: like `dummy_config.tres` (same size, 100 health) but cyan, (0.1, 0.8, 0.9). Its `respawn_delay` is unused (behaviour 4).
17. **Course layout (temporary until #21).** A `RunTargets` node at the course root with four dummies, feet positions:
    - `R1` (−25, 0, −8) and `R2` (−50, 0, 8): on the open floor between the start gate and the lane, left and right of the straight path.
    - `R3` (−85, 0, −30): against the lane's west wall, 1.5 m in from its inside face.
    - `R4` (−75, 0, −65): against the lane's east wall, 1.5 m in from its inside face.

## Files to touch
New:
- `src/run/run_targets.gd`: `class_name RunTargets extends Node3D`.
  - `signal kills_changed(killed: int, total: int)`.
  - Read-only `total: int` and `killed: int`.
  - `_ready`: collect the direct `Dummy` children (`get_children()` filtered with `is Dummy`). On each, set `run_owned = true`, call `despawn()` and connect `died`.
  - `spawn_all()`: `spawn()` each, killed = 0, emit `kills_changed(0, total)`.
  - `despawn_all()`: `despawn()` each. The kill count doesn't change.
  - On a child's `died`: killed += 1, emit `kills_changed(killed, total)`.
- `src/run/run_penalty.gd`: `class_name RunPenalty extends RefCounted` with `static func ticks(missed: int, seconds_each: float, tick_rate: int) -> int` = `missed * roundi(seconds_each * tick_rate)` (behaviour 7). Missed below 0 counts as 0.
- `src/targets/run_dummy_config.tres`: a `DummyConfig` (behaviour 16).
- `src/ui/run_kills_label.gd`: `class_name RunKillsLabel extends Label`.
  - `@export var run: CourseRun` and the Sliders below.
  - `_process`: builds the text per behaviour 12 from `run.clock.state`, `run.targets` and `run.last_result`, and the colour per behaviour 14. It sets the text and colour only when they change, and applies `top_offset` (to `offset_top` and `offset_bottom`) and `font_size` only when they change (a `_last_*` cache, as in `RunTimerLabel`).
  - If `run` is null, it shows nothing and raises no error.
- Tests: see How to test.

Changed:
- `src/targets/dummy.gd`:
  - `var run_owned: bool = false` (a plain property, set by `RunTargets`, not an export).
  - In `_physics_process`, skip the `health.tick` respawn while `run_owned` is true.
  - `spawn()`: `health.reset()`, visible, collision on.
  - `despawn()`: hidden, collision off. Neither one emits `died` or `respawned`.
- `src/run/run_result.gd`: add `targets_total: int = 0`, `targets_killed: int = 0`, `penalty_ticks: int = 0`, `func missed() -> int` (total − killed) and `func final_ticks() -> int` (raw + penalty). The constructor keeps its signature.
- `src/run/course_run.gd`:
  - `@export var targets: RunTargets` (null: no targets).
  - `@export_range(0.0, 10.0, 0.1) var miss_penalty_seconds: float = 2.0`.
  - `var last_result: RunResult`.
  - Forward start: `targets.spawn_all()` (if set), `last_result = null`, then start the clock and emit.
  - Finish: fill the result (behaviour 7), `last_result = result`, `targets.despawn_all()`, emit.
  - `_reset()`: `targets.despawn_all()` (if set) and `last_result = null` always, then the clock reset and signal as now.
- `src/run/run_time_format.gd`: add `static func format_penalty(ticks: int, tick_rate: int) -> String` (behaviour 13).
- `src/ui/run_timer_label.gd`: while FINISHED and `run.last_result` isn't null, the ticks shown are `run.last_result.final_ticks()` (behaviour 11).
- `levels/movement_course/movement_course.tscn`:
  - Add `RunTargets` (`RunTargets`) at the root with `R1`–`R4` (`dummy.tscn` instances, `config = run_dummy_config.tres`), behaviour 17.
  - Set `CourseRun.targets` to it.
  - Add `UI/HUD/RunKills` (`RunKillsLabel`, `run = CourseRun`), anchored to the screen centre, 400 px wide, centred text, using the HUD theme.

Not touched: `Targets` and its five dummies, `dummy_config.tres`, `target_health.gd`, `src/player/`, `src/debug/`, `src/weapons/`, every existing test, `check.ps1`, anything in `addons/`.

## Sliders
| Name | Where | Default | Range | Notes |
|---|---|---|---|---|
| `miss_penalty_seconds` | `CourseRun` | 2.0 s | 0–10, step 0.1 | Per target not killed. Read at the finish. Applied in whole ticks. |
| `top_offset` | `RunKillsLabel` | 115 px | 0–500, step 1 | Below the screen centre; the timer is at 80 px with a 28 px font. Sets `offset_top` and `offset_bottom`. |
| `font_size` | `RunKillsLabel` | 22 | 12–96, step 1 | |
| `running_color` | `RunKillsLabel` | (0.85, 0.85, 0.85, 1) | any | Same as the timer's running colour. |
| `finished_color` | `RunKillsLabel` | (1, 0.5, 0.45, 1) | any | The penalty line. Placeholder until #20. |
| `color` | `run_dummy_config.tres` | (0.1, 0.8, 0.9, 1) | any | Run targets' colour. Width, height and health as `dummy_config.tres`. |

## How to test
Run `powershell -NoProfile -ExecutionPolicy Bypass -File workflow/tools/check.ps1`. It must pass. Positions are checked to ±0.001 m, and ticks exactly. Kills in tests come from `take_hit(1000.0)` unless stated.

**`tests/unit/test_run_penalty.gd`** (pure):
- At 128 Hz: 0 missed, 2.0 s → 0. 1 missed, 2.0 s → 256. 2 missed, 2.0 s → 512. 1 missed, 0.3 s → 38 (round 38.4). 3 missed, 0.3 s → 114. 2 missed, 0.0 s → 0. −1 missed → 0. (7)
- At 100 Hz: 2 missed, 2.0 s → 400. (7)

**`tests/unit/test_run_result_targets.gd`** (pure):
- A new `RunResult(1234, 128)`: total 0, killed 0, penalty 0, `missed()` 0, `final_ticks()` 1234. (9)
- total 4, killed 2, penalty 512: `missed()` 2, `final_ticks()` 1746. (7)

**`tests/unit/test_run_time_format_penalty.gd`** (pure): every example in behaviour 13, plus 100 → `+1.00` at 100 Hz. (13)

**`tests/targets/test_run_dummy.gd`** (a `dummy.tscn` instance in the tree, `respawn_delay` 1.0):
- `run_owned` defaults to false, and an unowned dummy still respawns after 128 ticks (no regression). (1)
- Run-owned, killed: still hidden, collision disabled and dead after 300 ticks. (4)
- `despawn()` on a live dummy: hidden, collision disabled, `health.alive` still true, and no `died` emitted. (2)
- `spawn()` after a kill: visible, collision on, alive, health 100. `spawn()` after 40 damage: health 100. Neither emits `respawned`. (3)

**`tests/run/test_run_targets.gd`** (a `RunTargets` built in code with 3 dummies and one plain `Node3D` child; `watch_signals` on it):
- After `_ready`: `total` 3 (the Node3D is ignored), every dummy `run_owned`, hidden and with collision disabled. (1, 2)
- `spawn_all()`: all visible and alive, `killed` 0, `kills_changed(0, 3)`. (3, 5)
- Kill one: `killed` 1, `kills_changed(1, 3)`. Hit it again: `killed` stays 1 and no new signal. (5)
- `despawn_all()`: all hidden, `killed` still 1. `spawn_all()`: all alive, `killed` 0. (3, 8)
- No dummy children: `total` 0, and `spawn_all()` emits `kills_changed(0, 0)`. (9)

**`tests/run/test_course_run_targets.gd`** (the scene from `test_course_run.gd`: start gate at the origin facing −Z, finish gate at (0, 0, −20), a plain `Node3D` as `tracked`, plus a `RunTargets` with 4 dummies set as `CourseRun.targets`, all placed away from the tracked path):
- **Idle:** after load, all 4 hidden; `last_result` null. (2, 10)
- **Start:** a forward start crossing spawns all 4, and they are visible when `run_started` arrives (check inside a handler connected to it). (3)
- **Finish with misses:** kill 2, wait 10 ticks, cross the finish. The result has total 4, killed 2, `penalty_ticks` 512 and `final_ticks()` = raw + 512. All 4 are hidden after the finish, and `last_result` is the emitted result. (7, 10)
- **Penalty live:** set `miss_penalty_seconds` to 1.0 during a run, finish with 2 missed: `penalty_ticks` 256. (7)
- **All killed:** kill all 4: still RUNNING, no finish. Then cross the finish: penalty 0, `final_ticks()` = raw. (7)
- **Kill on the finish tick:** `Dummy`'s physics priority < the rifle's (0) < `CourseRun.PHYSICS_PRIORITY`. In the test, kill the last live target and move `tracked` through the finish before awaiting the same physics frame: the result counts the kill. (6)
- **Restart:** kill 1, then cross the start gate forward again: all 4 alive and visible, `killed` 0, `last_result` null. (3, 10)
- **Backwards start:** during a run, and again after a finish, a backwards start crossing leaves all 4 hidden and `last_result` null. (8, 10)
- **No targets:** `targets` null: a finish gives total 0, penalty 0, `final_ticks()` = raw. (9)

**`tests/run/test_course_run_targets_respawn.gd`** (the MovementRig setup from `test_course_run_respawn.gd`, plus a `RunTargets` with 2 dummies):
- During a run with targets visible, `respawn.respawn()`: both hidden, run IDLE. (8)
- During a run, drop the player below −30 m: both hidden. (8)

**`tests/ui/test_run_kills_label.gd`** (the `CourseRun` scene above with 4 targets, plus a `RunKillsLabel` with `run` set):
- `test_default_layout`: `top_offset` 115, font size 22. (Sliders)
- Idle: empty text. (12)
- Running: `0/4`; after 1 kill `1/4`; after 4 kills `4/4`. Colour `running_color`. (12, 14)
- Finished with 2 missed: `+4.00 (2 missed)`, colour `finished_color`, the same 30 frames later. (12, 13, 14)
- Finished with 0 missed: empty. (12)
- Live: change `running_color` while running and the next frame uses it. Change `top_offset` to 150 and `offset_top` and `offset_bottom` become 150. (14, Sliders)
- `targets` null on the run: running shows empty. `run` null: no error, empty. (9, 12)

**`tests/ui/test_run_timer_label_penalty.gd`** (the same scene plus a `RunTimerLabel`):
- Finish with 2 missed: the text equals `RunTimeFormat.format(result.raw_ticks + 512, 128)`. (11)
- After a backwards start crossing: `0:00.00`. (11)

**`tests/movement/test_course_run_targets_layout.gd`** (loads `movement_course.tscn`):
- `RunTargets` exists at the root with exactly `R1`–`R4`, each a `dummy.tscn` instance at its behaviour 17 position, using `run_dummy_config.tres`, whose colour is (0.1, 0.8, 0.9, 1) and whose width, height and max health equal `dummy_config.tres`'s. (16, 17)
- `CourseRun.targets` is that node; `UI/HUD/RunKills.run` is the `CourseRun`. (17)
- After 10 ticks of standing at spawn: all four hidden, the five `Targets` dummies visible. (1, 2)
- `CourseRun.miss_penalty_seconds` is 2.0. (Sliders)

**Stop-and-report rule** (as in earlier plans): if a test can't pass as written, stop and report measured against expected. Don't change tolerances, expected numbers or `addons/`. The user decides.

**Screenshot proof** (debug overlay on):
1. `workflow/tools/screenshot.ps1` on the movement course at spawn facing west: no cyan targets in view, and the timer `0:00.00` with an empty kills line.
2. With the game running, after crossing the start gate: R1 and R2 visible in cyan, the kills line reading `0/4` under the running timer.
3. After crossing the finish with 2 missed: no cyan targets, the timer frozen on the final time in white, and `+4.00 (2 missed)` under it.

**Playtest** (by the user, after the merge): run start → R1, R2 → lane → R3, R4 → finish. Check that killed targets stay dead, that R, a fall and walking back through the start gate hide them, that a restart brings them back, and that missing some adds 2 s each.

## Out of scope
- Results screen, session best, and final-vs-raw breakdown beyond the one penalty line (#20).
- Moving targets (#19). They will meet the same `spawn`/`despawn`/`run_owned`/`died` contract.
- The real course and its target placement (#21). The four positions here are temporary.
- Shields, targets that refuse hits, and `take_hit` results beyond health (phase 2 item 7).
- Targets that change the course (doors, walls), stage chains and per-stage target counts.
- Sounds or effects for spawn and despawn.
- Changing the Target Range dummies or `TargetHealth`.
