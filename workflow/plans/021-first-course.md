# First timed course with results
Issue: #21
Status: approved

Phase 2 order items 1 and 2, combined. A new grey-box course, `course_01`, becomes the game's main scene. It is an original compact loop: a bhop hall, a gap yard with a ledge climb, and a surf ramp back to a finish next to the start. At the finish a results panel shows raw time, penalty, final time, the session best and the difference to it. #20's old aim stats and score are out (see Out of scope).

Branch `feat/021-first-course` from main.

Approach (chosen, B): **results listen to the run.** A new `RunResults` node sits next to `CourseRun`, outside the level, and connects to its signals. It owns a pure `SessionBest` and builds a plain `RunSummary` for each finish. A `RunResultsPanel` shows `RunResults.last_summary`. `CourseRun` doesn't change. This follows design.md rule 8 (listeners react to signals) and rule 11 (results live outside the level). A later stage chain becomes just another listener.

Decisions from grilling (2026-12-04):
- The course is an original layout, not a copy of another game's level. It uses current movement only.
- The kills line goes empty at the finish; the panel is the one place the penalty shows. The user approved the matching change to `tests/ui/test_run_kills_label.gd`.
- The main scene becomes `course_01.tscn`. The user approved changing `test_main_scene_is_course` (`tests/movement/test_movement_course.gd:34`).
- The timer's `finished_color` stays white. There is no new-best timer colour.
- The session best lives in memory, per course scene. A respawn doesn't reload the scene, so the best lasts until the game quits (no scene switching exists yet).

Facts this plan relies on:
- Physics runs at 128 ticks per second. 1 ups = 0.0254 m/s.
- Player movement (`src/player/player_config.tres`, SUCC defaults): max ground speed 10.16 m/s (400 ups), jump apex 1.143 m and 85 ticks airtime (`tests/movement/test_jump_numbers.gd:80-84`), step height 0.45 m. The highest ledge a jump climbs is 1.613 m (`tests/movement/test_jump_ledge.gd:5`).
- Gap clears on equal heights, from `tests/movement/test_bhop_gaps.gd:7`: 400 ups clears 7.73 m and 450 ups clears 8.73 m.
- Surf: `player.tscn` sets `max_floor_angle` 45° and `ramp_angle_threshold` 0.7954 rad (45.57°). A face steeper than that is a surf ramp when `enable_surf` is on (`addons/SUCC/scripts/succ.gd:815-830`). The movement course's surf ramps are 53.13° (`movement_course.tscn:421-431`).
- `PlayerRespawn` (`src/player/respawn.gd`) stores the player's transform at `_ready` as the respawn point. R or falling below `kill_height` (−30 m) teleports there and emits `respawned`.
- `player.tscn` already holds the `DebugOverlay`, `Rifle`, `HitMarkers` and `HitFeedback`. A course scene adds the environment, geometry, gates, targets, run, and the HUD (`UI/HUD` with `Crosshair`, `RunTimer`, `RunKills`), as `movement_course.tscn` does (`:43-55`, `:830-900`).
- `CourseRun` (`src/run/course_run.gd`): signals `run_started(tick)`, `run_finished(result: RunResult)`, `run_reset` (`:8-11`). `run_reset` fires only when a running or finished run goes to idle (`:85-90`). `last_result` (`:30`).
- `RunResult` (`src/run/run_result.gd`): `raw_ticks`, `tick_rate`, `targets_total`, `targets_killed`, `penalty_ticks`, `missed()`, `final_ticks()`.
- `RunTimeFormat` (`src/run/run_time_format.gd`): `format(ticks, rate)` → `m:ss.mm` and `format_penalty(ticks, rate)` → `+s.cc`, both truncated.
- `RunKillsLabel` (`src/ui/run_kills_label.gd`): while FINISHED it shows `_finished_text()` (`:57-64`) in `finished_color` (`:15`, `:40`).
- `RunTargets` (`src/run/run_targets.gd`) takes its direct `Dummy` children as run targets. Run targets use `src/targets/run_dummy_config.tres` (cyan). A dummy is 0.813 m wide and 1.829 m tall (`src/targets/dummy_config.gd:7-9`).
- `CourseBox` (`src/level/course_box.gd`) is a box of `size` with a `material`. The movement course's materials are in `levels/movement_course/materials/`.
- `workflow/tools/screenshot.ps1` opens `run/main_scene` by default (`:39`), so after this change it opens `course_01`. Use `-Scene` for the movement course.

## Behaviour
### Course
All positions are in metres. +Y is up, and the player spawns facing −Z. "Top" is the height of a box's top face. Every solid piece is a `CourseBox`. Nothing lies below the course: falling off any edge drops you past −30 m, which respawns you and resets the run (design.md "During a run").

1. **Spawn and start.** The player spawns at (0, 0.11, 8) facing −Z, on a 6 × 4 m spawn pad (top 0.1). The start gate is at (0, 0, 0), facing −Z, 10 × 6 m, so it spans the hall's full width. Standing at spawn never starts the run.
2. **Bhop hall, leg 1** (forward −Z). The floor runs x −5…5 and z +12…−72 (top 0). Walls are 1 m thick and top out at 4 m: the west wall runs x −6…−5, z +12…−73, and the east wall runs x 5…6, z −4…−62. Three hurdles 0.6 m high and 0.5 m deep span the hall at z −15, −30 and −45. 0.6 m is above the step height (0.45 m), so you must jump, and well below the jump apex.
3. **Bhop hall, leg 2** (turn right, forward +X). The floor runs x 5…60, z −62…−72 (top 0). The outer (north) wall runs x −5…61, z −72…−73. The inner wall runs x 6…50, z −61…−62. The end wall runs x 60…61, z −62…−72. Two hurdles as in leg 1 span leg 2 at x 20 and x 35.
4. **Gap yard** (turn right, forward +Z). Platforms are 10 m wide (x 50…60) with top 0, over the void:
   - P2 at z −57…−47: a 5 m gap from leg 2's floor edge (z −62).
   - P3 at z −40.5…−30.5: a 6.5 m gap.
   - P4 at z −22.5…−12.5: an 8 m gap.
   - 5 m and 6.5 m clear at max ground speed (under 7.73 m). 8 m needs speed carried from the hall (between 400 and 450 ups).
5. **Ledge climb.** Three ledges, then the top platform, all x 50…60, each rising 1.2 m (under the 1.613 m climb limit):
   - L1 at z −12.5…−8.5, top 1.2.
   - L2 at z −8.5…−4.5, top 2.4.
   - L3 at z −4.5…−0.5, top 3.6.
   - The top platform at z −0.5…9.5, top 4.8.
   - Each box's bottom is at −1.
   - A flat accent `EntryMark` (3 × 0.02 × 3 m, centred at (51.5, 4.81, 6.5)) shows where to drop onto the ramp.
6. **Surf return** (turn left, forward −X). One surf ramp runs from x 50 to x 12, 38 m long:
   - Its top face is a 38 × 7.5 m rectangle with normal (0, 0.6, −0.8), which is 53.13° steep: above the 45.57° threshold, so it is surfable.
   - Its high edge is at y 4.2 along z 8, and its low edge is at y −1.8 along z 3.5.
   - The box is 0.6 m thick under the face: size (38, 0.6, 7.5), centred at (31, 1.02, 5.99).
   - You drop 0.6 m from the top platform's west edge onto the high part, and hold strafe into the ramp (+Z) to stay on it.
7. **Landing and finish.** A landing pad at x 5…12, z 2…12 (top 0) joins the spawn floor. The finish gate is at (7, 0, 7), facing −X, 10 × 8 m (z 2…12, y 0…8). A south wall at x −6…12, z 12…13 closes the back of the spawn area. The finish sits about 7 m from the start gate: after a finish, press R or walk through the start gate to go again.
8. **Targets.** Ten run targets, `T01`–`T10` (feet positions), each on a wall top or on a 2 × 1 × 2 m pillar `CourseBox` (accent material) with its top at the feet height:
   - Hall: `T01` (−5.5, 4, −22) on the west wall, `T02` (5.5, 4, −37) on the east wall, `T03` (−5.5, 4, −52) on the west wall, `T04` (28, 4, −72.5) on the north wall.
   - Yard (pillars 6 m east of the yard): `T05` (66, 0, −52), `T06` (66, 1, −35.5), `T07` (66, 2, −17.5).
   - Surf (pillars inside the loop, below the ramp's low edge): `T08` (38, 2, −4), `T09` (24, 1, −4), `T10` (14, 0, −2).
   - No target or pillar stands on the path.
9. **Pace.** A clean run should take about 25–35 s. All positions are starting values for playtests.
10. **Looks.** Reuse the movement course's materials:
    - floor and landing pad: `floor`;
    - walls: `lane`;
    - hurdles: `bhop`;
    - yard platforms: `ledges`;
    - ledges and top platform: `steps`;
    - ramp: `surf`;
    - spawn pad, pillars and `EntryMark`: `accent`.

    Copy the movement course's `WorldEnvironment` and `DirectionalLight3D`.

### Results
11. **Session best.** `SessionBest` keeps the lowest final time (raw + penalty, in ticks) recorded so far. Only a strictly lower time replaces it. A run with misses can set it. It starts empty.
12. **Summary.** On each `run_finished`, `RunResults` builds a `RunSummary` before it records the run:
    - `result` is the run's `RunResult`;
    - `previous_best_ticks` is the best before this run, −1 if none;
    - `is_new_best` is true if this run set the best (always true on the first finish).

    `best_ticks()` is the best after this run. `delta_ticks()` is final − previous best, and is only valid when there was a previous best. `RunResults` stores it as `last_summary` and emits `summary_ready(summary)`.
13. **Clearing.** On `run_started` and `run_reset`, `last_summary` becomes null and `summary_cleared` is emitted (only if it wasn't already null). So the panel hides on a restart, a backwards start crossing, R and a fall.
14. **Panel.** While `last_summary` isn't null, a centred panel shows `top_offset` px below the screen centre, under the timer and kills line. It is `panel_width` px wide, with a `background_color` background (dark, semi-transparent) and one line per item:
    - `Time 0:24.31`: raw time.
    - `Penalty +4.00 (2 missed)`, or `Penalty +0.00` when nothing was missed.
    - `Final 0:28.31`.
    - `Best 0:27.90`: the session best after this run.
    - The delta line, only when there was a previous best: `RunTimeFormat.format_delta(delta_ticks)`, e.g. `+0.41` or `-0.42`. It is drawn in `better_color` when negative and `worse_color` when zero or positive.
    - `NEW BEST` in `new_best_color`, only when `is_new_best`.
    - All other lines use `text_color`.
15. **Panel hidden** while the run is idle or running (`last_summary` null), and when `results` is null (no error).
16. **Delta text.** `RunTimeFormat.format_delta(ticks, tick_rate)`: a `-` when ticks < 0, otherwise `+`, then the absolute value as in `format_penalty` (seconds, a dot and two-digit centiseconds, truncated). At 128 Hz: −54 → `-0.42`, 141 → `+1.10`, 0 → `+0.00`, −128 → `-1.00`, 8 192 → `+64.00`, −1 → `-0.00` (a new best by under 0.01 s still shows its sign).
17. **Kills line at the finish.** While finished, `RunKillsLabel` shows nothing. Running and idle are unchanged. `finished_color` and the finished text go away.
18. **Live sliders.** The panel reads its sliders every frame. It rebuilds its lines only when `last_summary` changes (an identity cache), and applies colours, offset, width and font size only when they change (`_last_*` caches).
19. **Signals** (design.md rule 8). New: `RunResults.summary_ready(summary: RunSummary)` and `RunResults.summary_cleared`.
20. **Both courses.** `course_01` and the movement course each get a `RunResults` node and the panel, so the penalty still shows on the movement course.

## Files to touch
New:
- `src/run/session_best.gd`: `class_name SessionBest extends RefCounted`.
  - Read-only `best_ticks: int = -1`.
  - `has_best() -> bool`.
  - `record(final_ticks: int) -> bool`: returns true and stores the time if it is the first, or strictly lower than the best (behaviour 11).
- `src/run/run_summary.gd`: `class_name RunSummary extends RefCounted`: `result: RunResult`, `previous_best_ticks: int = -1`, `is_new_best: bool`, `has_previous_best() -> bool`, `best_ticks() -> int`, `delta_ticks() -> int` (behaviour 12). Plain data.
- `src/run/run_results.gd`: `class_name RunResults extends Node`.
  - `@export var run: CourseRun`.
  - `var best: SessionBest = SessionBest.new()` and `var last_summary: RunSummary`.
  - Signals as in behaviour 19.
  - `_ready`: if `run` is null, `push_error` and return. Otherwise connect the run's three signals.
  - On `run_finished(result)`: build the summary, call `best.record(result.final_ticks())`, store, emit (behaviour 12).
  - On `run_started` / `run_reset`: clear (behaviour 13).
- `src/ui/run_results_panel.gd`: `class_name RunResultsPanel extends PanelContainer`.
  - `@export var results: RunResults` and the Sliders below.
  - The background is a `StyleBoxFlat` set as the `panel` override, with its `bg_color` from `background_color`.
  - Lines are the child Labels of `$Lines` (a `VBoxContainer`): `Time`, `Penalty`, `Final`, `Best`, `Delta`, `NewBest`. `Delta` and `NewBest` hide when they don't apply.
  - Anchored to the screen centre and centred horizontally: `offset_left` = −`panel_width`/2, `offset_right` = +`panel_width`/2, `offset_top` = `top_offset`.
  - `mouse_filter` is ignore.
- `src/ui/run_results_panel.tscn`: the `PanelContainer` with `run_results_panel.gd`, `Lines`, and the six Labels. It uses the HUD theme (`assets/ui/hud_theme.tres`).
- `levels/course_01/course_01.tscn`, root `Course01` (`Node3D`):
  - `WorldEnvironment`, `DirectionalLight3D` (copied), and `Player` (`player.tscn`, behaviour 1).
  - `Geometry` (`Node3D`) with `Hall`, `Yard`, `Surf` and `Pillars` groups (`Node3D`), holding every `CourseBox` from behaviours 1–8. Suggested names: `Floor`, `SpawnPad`, `WallWest`, `WallEast`, `WallNorth`, `WallInner`, `WallEnd`, `WallSouth`, `Hurdle1`–`Hurdle5`, `LegTwoFloor`, `P2`–`P4`, `L1`–`L3`, `TopPlatform`, `EntryMark`, `SurfRamp`, `LandingPad`, `Pillar05`–`Pillar10`.
  - `Gates` with `StartGate` and `FinishGate` (`CourseGate`).
  - `RunTargets` with `T01`–`T10` (`dummy.tscn`, `config = run_dummy_config.tres`).
  - `CourseRun` (`start_gate`, `finish_gate`, `tracked = Player/Collision`, `respawn = Player/Respawn`, `targets = RunTargets`, `miss_penalty_seconds` 2.0).
  - `RunResults` (`run = CourseRun`).
  - `UI` (`CanvasLayer`) / `HUD` (full-rect `Control`, HUD theme) with `Crosshair`, `RunTimer`, `RunKills` (as in the movement course) and `ResultsPanel` (`run_results_panel.tscn`, `results = RunResults`).
- Tests: see How to test.

Changed:
- `src/run/run_time_format.gd`: add `format_delta` (behaviour 16).
- `src/ui/run_kills_label.gd`: remove `finished_color` and `_finished_text()`; FINISHED shows empty text (behaviour 17).
- `levels/movement_course/movement_course.tscn`: add `RunResults` (`run = CourseRun`) at the root and `UI/HUD/ResultsPanel` (`results = RunResults`) (behaviour 20).
- `project.godot`: `run/main_scene` = `res://levels/course_01/course_01.tscn`.
- `tests/movement/test_movement_course.gd`: `test_main_scene_is_course` expects the `course_01` path. Approved by the user; change only that assertion.
- `tests/ui/test_run_kills_label.gd`: `test_finished_with_misses` expects `""` instead of `+4.00 (2 missed)`, and its two `finished_color` assertions go. Approved by the user; nothing else in the file changes.

Not touched: `CourseRun`, `RunResult`, `RunTimerLabel`, `RunTargets`, `Dummy`, `src/player/`, `src/weapons/`, `src/debug/`, every other existing test, `check.ps1`, anything in `addons/`.

## Sliders
| Name | Where | Default | Range | Notes |
|---|---|---|---|---|
| `top_offset` | `RunResultsPanel` | 150 px | 0–600, step 1 | Below the screen centre. The kills line is at 115 px. |
| `panel_width` | `RunResultsPanel` | 320 px | 160–800, step 1 | |
| `font_size` | `RunResultsPanel` | 20 | 12–96, step 1 | All lines. |
| `background_color` | `RunResultsPanel` | (0, 0, 0, 0.55) | any | Alpha is the opacity. |
| `text_color` | `RunResultsPanel` | (1, 1, 1, 1) | any | Time, Penalty, Final, Best. |
| `better_color` | `RunResultsPanel` | (0.4, 0.9, 0.45, 1) | any | Negative delta. |
| `worse_color` | `RunResultsPanel` | (1, 0.5, 0.45, 1) | any | Zero or positive delta. |
| `new_best_color` | `RunResultsPanel` | (1, 0.85, 0.3, 1) | any | `NEW BEST`. |
| Course geometry | `course_01.tscn` | as in Behaviour | — | Positions and sizes of every piece and target are level data, tuned in playtests. The gap widths, ledge rise, ramp angle and hurdle height are the feel values; their tests read them from the scene. |
| `miss_penalty_seconds` | `CourseRun` in `course_01` | 2.0 s | 0–10 | Existing slider. |

## How to test
Run `powershell -NoProfile -ExecutionPolicy Bypass -File workflow/tools/check.ps1`. It must pass. Positions are checked to ±0.001 m and ticks exactly, unless stated.

**`tests/unit/test_session_best.gd`** (pure):
- New: `has_best()` false, `best_ticks` −1. (11)
- `record(1000)` → true, best 1000. `record(1200)` → false, best 1000. `record(1000)` (tie) → false. `record(999)` → true, best 999. (11)

**`tests/unit/test_run_summary.gd`** (pure):
- result final 1100, previous 1000, not new: `has_previous_best()` true, `delta_ticks()` 100, `best_ticks()` 1000. (12)
- result final 900, previous 1000, new: `delta_ticks()` −100, `best_ticks()` 900. (12)
- result final 1000, previous −1, new: `has_previous_best()` false, `best_ticks()` 1000. (12)

**`tests/unit/test_run_time_format_delta.gd`** (pure): every example in behaviour 16, plus 100 → `+1.00` at 100 Hz. (16)

**`tests/run/test_run_results.gd`** (the scene from `tests/run/test_course_run_targets.gd`: start gate at the origin facing −Z, finish gate at (0, 0, −20), a plain `Node3D` as `tracked`, a `RunTargets` with 4 dummies, plus a `RunResults` with `run` set; `watch_signals` on `RunResults`):
- **Idle:** `last_summary` null. (13)
- **First finish:** `summary_ready` once. `previous_best_ticks` −1, `is_new_best` true, `best_ticks()` = `final_ticks()`. (11, 12)
- **Slower second run:** wait more ticks before the finish: not a new best, `delta_ticks()` = final 2 − final 1 > 0, `best.best_ticks` still final 1. (11, 12)
- **Faster third run:** new best, `delta_ticks()` < 0. (11, 12)
- **Penalty counts:** run A finishes faster raw with 2 missed (+512). Run B is slower raw by 100 ticks with 0 missed. B is a new best. (11)
- **Clear on restart:** after a finish, a forward start crossing: `last_summary` null, `summary_cleared` once. (13)
- **Clear on backwards start:** after a finish, a backwards start crossing: `summary_cleared`, null. While idle, another backwards crossing emits nothing. (13)
- **Null run:** `push_error` (assert it), no crash. (Robustness)

**`tests/run/test_run_results_respawn.gd`** (the MovementRig setup from `tests/run/test_course_run_respawn.gd`, plus a `RunResults`): after a finish, `respawn.respawn()` → `summary_cleared`, `last_summary` null. (13)

**`tests/ui/test_run_results_panel.gd`** (the `test_run_results.gd` scene plus an instance of `run_results_panel.tscn` with `results` set):
- `test_default_layout`: the slider defaults from the table. (Sliders)
- Idle and running: hidden. (15)
- First finish with 2 missed:
  - visible;
  - `Time` = `Time ` + `format(raw)`;
  - `Penalty` = `Penalty +4.00 (2 missed)`;
  - `Final` = `Final ` + `format(raw + 512)`;
  - `Best` = `Best ` + the same;
  - `Delta` hidden;
  - `NewBest` visible with text `NEW BEST`, in `new_best_color`. (14)
- Second, slower finish with 0 missed:
  - `Penalty +0.00`;
  - `Delta` = `format_delta(delta)`, starting with `+`, in `worse_color`;
  - `NewBest` hidden;
  - `Best` unchanged. (14, 16)
- Third, faster finish: `Delta` starts with `-`, in `better_color`. `NewBest` is visible. `Best` = this final. (14)
- A restart hides the panel. (13, 15)
- Live: change `background_color`, and the stylebox's `bg_color` follows next frame. Set `top_offset` to 200, and `offset_top` becomes 200. Set `panel_width` to 400: `offset_left` −200, `offset_right` 200. (18)
- `results` null: hidden, no error. (15)

**`tests/ui/test_run_kills_label.gd`** (approved change): `test_finished_with_misses` expects empty text at the finish and 30 frames later. (17)

**`tests/movement/test_course_01.gd`** (loads `course_01.tscn`):
- **Wiring:**
  - `CourseRun` points at `Gates/StartGate`, `Gates/FinishGate`, `Player/Collision`, `Player/Respawn` and `RunTargets`.
  - `RunResults.run` is `CourseRun`.
  - `UI/HUD/RunTimer.run` and `UI/HUD/RunKills.run` are `CourseRun`.
  - `UI/HUD/ResultsPanel.results` is `RunResults`.

  (1, 20)
- **Spawn:** the player is at (0, 0.11, 8), facing −Z. Its hull centre is on the start gate's back side. The run is IDLE after 10 ticks standing. (1)
- **Gates:** start at (0, 0, 0) facing −Z, 10 × 6, START. Finish at (7, 0, 7) facing −X, 10 × 8, FINISH. (1, 7)
- **Bodies:** every `StaticBody3D` under `Geometry` is a `CourseBox`, and there is no CSG. (Behaviour intro)
- **Hurdles:** each of `Hurdle1`–`Hurdle5` is 0.6 m high, above the player's `step_height` and below the jump apex 1.143. (2, 3)
- **Gaps:** read from the boxes' edges, the yard gaps are 5, 6.5 and 8 m. 5 and 6.5 are under 7.73 (cleared at 400 ups), and 8 is between 7.73 and 8.73. (4)
- **Ledges:** the tops are 1.2, 2.4, 3.6 and 4.8, and each rise is under 1.613. (5)
- **Ramp:** the `SurfRamp` top face normal is (0, 0.6, −0.8) to ±0.001, its angle from up is above `ramp_angle_threshold`, and its high and low edges match behaviour 6. (6)
- **Targets:** `RunTargets` has exactly `T01`–`T10`, each at its behaviour 8 position, using `run_dummy_config.tres`. All are hidden after 10 ticks at spawn. (8)
- **Clear path:** none of the 10 targets or 6 pillars overlap a box spanning the hall floor's interior x −4.5…4.5 for leg 1, or leg 2's z −62.5…−71.5, from y 0 to 3. (8)

**`tests/movement/test_course_01_surf.gd`** (loads `course_01.tscn`, real-time not needed; it drives the player with a `SUCCInput` set as `player.command`, the way `MovementRig` does):
- **Ramp is surfable:** place the player 0.1 m above the ramp face's centre with zero velocity. Within 5 ticks its `floor_type` is the ramp type (surf), not floor. (6)
- **Ridable:** place the player 0.3 m above the face at x 49, 1 m down-slope from the high edge, with velocity (−10.16, 0, 0), yaw facing −X, and the strafe key toward +Z held. Over 4 s it reaches x ≤ 12 while above y 0, then lands on the landing pad (feet at 0 ± 0.01). (6, 7)
- **Off without input:** the same start with no input: the player leaves the face past its low edge before x 30 (shows that surfing needs the strafe input). (6)

  If the "Ridable" case fails, **stop and report** the measured path (x, y, z every 16 ticks). The geometry is the user's to tune; don't change the ramp to make it pass.

**Stop-and-report rule** (as in earlier plans): if a test can't pass as written, stop and report measured against expected. Don't change tolerances, expected numbers, unapproved tests or `addons/`. The user decides.

**Screenshot proof** (debug overlay on):
1. `workflow/tools/screenshot.ps1` (now opens `course_01`): the player at spawn facing −Z, the green start gate and the bhop hall with its first hurdle in view, and the timer at `0:00.00`.
2. With the game running (godot-ai): on the top platform looking −X down the surf ramp, with the cyan surf targets in view.
3. After a finish with misses: the results panel showing Time, Penalty, Final, Best and `NEW BEST`.
4. After a second, slower finish: the panel with a `+` delta in `worse_color` and no `NEW BEST`.
5. `screenshot.ps1 -Scene res://levels/movement_course/movement_course.tscn`: the movement course still loads, with the timer under the speedometer.

**Playtest** (by the user, after the merge): run the course several times. Check the hurdle rhythm, whether the 8 m gap is fair, the climb, staying on the ramp, and the landing. Check that the panel shows after each finish, that "new best" appears only on improvements, and that R, a fall or the start gate hides it. Write down pace and anything that feels off.

## Out of scope
- #20's old body: aim stats (shots, hits, accuracy, time to kill) and a score number. A backlog issue only if the user asks for one.
- Saving best times to disk (comes with save/load, phase 4).
- A new-best timer colour, sounds or effects.
- Splits or per-section times, ghosts, replays.
- Course select or switching scenes in game (phase 4). The movement course is opened from the editor or with `screenshot.ps1 -Scene`.
- Moving targets (#19), wall run, and any phase 3 tech; the course will be rebuilt as techs arrive.
- Surface kinds (hard and surfable). The ramp is surfable by angle alone, as SUCC decides today.
- Signs, art and decoration beyond `EntryMark`.
