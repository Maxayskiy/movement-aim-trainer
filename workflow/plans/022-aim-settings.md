# Raw input, sensitivity and FOV
Issue: #22
Status: approved

Phase 2 order item 1. Branch `feat/022-aim-settings` from main.

Mouse look stays raw. Sensitivity works like TF2. FOV becomes a setting with a type, so a value from another game means the same view here. Settings are edited in the inspector (`aim_settings.tres`) for now. The in-game menu comes with #15 or phase 4.

Grilling decisions (2026-12-04):
- Values live in a new `aim_settings.tres`, edited in the inspector. No in-game menu in this feature.
- Sensitivity is TF2's system: one `sensitivity` value × 0.022° per mouse count (`m_yaw`). There is no game list, no cm/360 entry and no DPI setting.
- FOV is one value plus `fov_type`: horizontal at 4:3 (default; TF2, CS2, Apex, Titanfall 2), horizontal at 16:9 (Valorant, Overwatch 2) or vertical (Godot). It converts to Godot's vertical angle, so a 4:3 value keeps the same vertical view on any screen shape (ultrawide is wider, not cropped).
- Default FOV 110 horizontal at 4:3: 93.93° vertical, 124.59° horizontal at 16:9. Today the camera has `fov = 90` vertical, which is 121.28° horizontal at 16:9. Range 60–130 in the chosen type.
- No FOV-based sensitivity scaling (monitor distance or zoom matching). That waits for a weapon with a scope.
- `sensitivity` default 3.0 (today's turn speed), range 0.05–20, step 0.01.
- The 0.022° per mouse count is a named constant (`DEGREES_PER_COUNT`), not a setting. It only fixes what sensitivity units mean (TF2's), so `sensitivity` already covers every turn speed. It is not a feel value, so it doesn't break the AGENTS.md slider rule. Pitch uses the same factor.
- Invert Y moves into `aim_settings.tres` too, so every mouse setting is in one place.
- Changing `fov_type` keeps the number. Only its meaning changes.
- The F3 overlay shows `sens 3.00` and `fov 110 h4:3 (94° v, 125° h)`. The horizontal figure is for the current window shape.
- Raw input is proven by the research facts below. There is no manual ruler check.
- `aim_settings.tres` is the only place to set sensitivity. Our code copies it into SUCC's `player_config.tres` mouse fields when it changes (the `_last_*` pattern). Nobody edits those fields by hand.

Approach (chosen, A): **a settings Resource plus a small node that copies it into SUCC.** `AimSettings` holds the values. `PlayerAimSetup`, a child of the player, copies sensitivity and invert Y into SUCC's config and camera rig and sets the camera's FOV, only when a value changed. The pure `FovMath` does the angle math. SUCC is not copied or edited. (Rejected, B: copying `succ_camera.gd` into `src/` so it reads the settings directly. It means keeping a third-party copy up to date for no gain here.)

Facts this plan relies on:
- SUCC mouse look (`addons/succ/scripts/succ_camera.gd:102-113`): it ignores motion unless the mouse is captured. It turns by `motion.screen_relative × config.mouse_sensitivity × deg_to_rad(config.degrees_per_unit)`. Defaults: `mouse_sensitivity = 3.0`, `degrees_per_unit = 0.022` (`addons/succ/scripts/succ_config.gd:151-156`). SUCC calls it from `_unhandled_input` (`addons/succ/scripts/succ.gd:240-244`).
- Headless Godot can't capture the mouse, so SUCC's handler ignores motion in tests. Tests turn the camera through `tests/helpers/motion_turner.gd` and `camera_rig.turn()` instead.
- `PlayerInputSetup` (`src/player/input_setup.gd`) sets `Input.use_accumulated_input = false`.
- The camera is `CameraRig/Camera3D` in `src/player/player.tscn:59-61`, `fov = 90.0`. Godot's `Camera3D.fov` is vertical, and `keep_aspect` defaults to `KEEP_HEIGHT` (Hor+).
- Raw input (Godot 4.7.2 source, `platform/windows/display_server_windows.cpp`): captured mode registers raw input devices and reads WM_INPUT. WM_MOUSEMOVE is skipped while captured. Raw counts come before Windows pointer ballistics, so "Enhance pointer precision" and pointer speed don't apply. `screen_relative` equals the raw count in captured mode and ignores content scale (`core/input/input_event.cpp`, `xformed_by` changes `relative` only).
- Yaw per count at sensitivity 1: TF2, CS2, Apex, Titanfall 2 and Quake Champions use 0.022, Valorant 0.07, Overwatch 2 0.0066. These are community-measured.
- `SUCC.camera_rig` is an `@onready` (`addons/succ/scripts/succ.gd:102`). A child's `_ready` runs before its parent's, so `camera_rig` is still null in `PlayerAimSetup._ready`. Apply values in `_process` instead (the first frame applies everything).
- SUCC never sets `Camera3D.fov` itself (no `fov` in `addons/succ/scripts/`). `invert_mouse_y` is an `@export` on `SUCCCamera` (`addons/succ/scripts/succ_camera.gd:15`).
- `DebugOverlay` (`src/debug/debug_overlay.gd`) builds the F3 panel text in `_stats_text()` from `_line(label, value)` = `"%-8s %s"` (`:119-147`). It reaches a sibling through a typed `@export` (`respawn: PlayerRespawn`, `:22`), set in `player.tscn`. The panel text is only rebuilt while the panel is visible (#39).
- Tests run every `tests/**/test_*.gd` file. Only the files in check.ps1's `$realTimeTests` run in real time. New files here need no wall clock, so they run in the fast run with no list change.
- Conversion: v = 2·atan(tan(h/2) / A), and h = 2·atan(tan(v/2) · A). A = 4/3 or 16/9.

## Behaviour
1. **Raw input (no code change).** On Windows, with the mouse captured, mouse look reads raw mouse counts. Windows "Enhance pointer precision" and pointer speed don't change the turn, and neither does the window size or resolution. This is how Godot 4.7.2 and SUCC already work (see Facts), and the feature keeps it so: SUCC's `screen_relative` handler stays the only mouse-look path.
2. **Sensitivity.** The view turns `sensitivity × 0.022°` per mouse count, left/right and up/down alike. Default 3.0 = 0.066° per count, which is today's turn speed. A TF2 or CS2 sensitivity typed in here turns exactly as it does there. `AimSettings.DEGREES_PER_COUNT = 0.022` is a constant, not a setting.
3. **Invert Y.** `invert_y` on: moving the mouse forward looks down. Default off.
4. **FOV.** One `fov` value and its `fov_type`:
   - `HORIZONTAL_4_3` (default): the horizontal angle on a 4:3 screen, as in TF2, CS2, Apex and Titanfall 2.
   - `HORIZONTAL_16_9`: the horizontal angle on a 16:9 screen, as in Valorant and Overwatch 2.
   - `VERTICAL`: the vertical angle, as in Godot.
   The camera gets the vertical angle: v = 2·atan(tan(fov/2) / A), A = 4/3 or 16/9. `VERTICAL` passes through unchanged. Examples:

   | fov | type | camera (vertical) | horizontal at 16:9 |
   |---|---|---|---|
   | 110 | h4:3 | 93.93° | 124.59° |
   | 90 | h4:3 | 73.74° | 106.26° |
   | 103 | h16:9 | 70.53° | 103.00° |
   | 90 | vertical | 90.00° | 121.28° |
5. **Any screen shape (Hor+).** The vertical angle doesn't depend on the window shape. A wider window shows more on the sides; nothing is cropped. The camera keeps Godot's default `keep_aspect = KEEP_HEIGHT`.
6. **Changing the type keeps the number.** Switching `fov_type` from h4:3 to vertical with `fov` 110 gives a 110° vertical view. Only the meaning changes.
7. **Live edits.** Edits to `aim_settings.tres` in the inspector while the game runs (remote tree) apply from the next frame. Values are applied only when they changed (`_last_*` cache).
8. **One place to set them.** `PlayerAimSetup` writes `mouse_sensitivity` and `degrees_per_unit` into the player's `SUCCConfig`, `invert_mouse_y` into the camera rig, and `fov` into `Camera3D`. Values set there by hand (`player_config.tres`, `player.tscn`'s `fov = 90`) are overwritten on the first frame.
9. **F3 panel.** Two new lines at the end of the stats:
   - `sens     3.00` (two decimals).
   - `fov      110 h4:3 (94° v, 125° h)`: the value with no decimals, the type (`h4:3`, `h16:9` or `v`), then the vertical angle and the horizontal angle at the current window shape, both rounded to whole degrees.
   - With no `aim_setup` set on the overlay, both values show `—`.
10. **Missing pieces.** `settings` null: `PlayerAimSetup` uses `AimSettings.new()` (all defaults). Parent not a SUCC: `push_error` and processing off; nothing else breaks.

## Files to touch
New:
- `src/player/aim_settings.gd`: `class_name AimSettings extends Resource`.
  - `enum FovType { HORIZONTAL_4_3, HORIZONTAL_16_9, VERTICAL }`.
  - `const DEGREES_PER_COUNT: float = 0.022`.
  - The Sliders below as `@export`s.
  - `func radians_per_count() -> float` = `deg_to_rad(sensitivity * DEGREES_PER_COUNT)`.
- `src/player/aim_settings.tres`: an `AimSettings` with the defaults.
- `src/player/fov_math.gd`: `class_name FovMath extends RefCounted`, all static, angles in degrees:
  - `vertical(fov: float, type: AimSettings.FovType) -> float` (behaviour 4).
  - `horizontal_at(vertical_deg: float, aspect: float) -> float` = 2·atan(tan(v/2) · aspect).
  - `describe(fov: float, type: AimSettings.FovType, aspect: float) -> String` (behaviour 9's text after `fov`).
- `src/player/aim_setup.gd`: `class_name PlayerAimSetup extends Node`.
  - `@export var settings: AimSettings`.
  - `_ready`: `if settings == null: settings = AimSettings.new()`; parent check (`get_parent() as SUCC`, else `push_error` and `set_process(false)`).
  - `_process`: reads `settings` every frame. When `sensitivity` changed, sets `config.mouse_sensitivity` and `config.degrees_per_unit = AimSettings.DEGREES_PER_COUNT`. When `invert_y` changed, sets `camera_rig.invert_mouse_y`. When `fov` or `fov_type` changed, sets `camera_rig.camera.fov = FovMath.vertical(...)`. The caches start empty so the first frame applies all three. Skips quietly while `camera_rig` or `camera` is null.
- Tests: see How to test.

Changed:
- `src/player/player.tscn`: add `AimSetup` (`PlayerAimSetup`, `settings = aim_settings.tres`) next to `InputSetup`. Set `DebugOverlay.aim_setup` to it.
- `src/debug/debug_overlay.gd`: `@export var aim_setup: PlayerAimSetup` (null: values show `—`). `_stats_text()` appends the two lines of behaviour 9. The aspect is the viewport's visible rect width ÷ height.

Not touched: `addons/` (SUCC's camera and config), `player_config.tres`, `input_setup.gd`, the rifle, every existing test, `check.ps1`.

## Sliders
| Name | Where | Default | Range | Notes |
|---|---|---|---|---|
| `sensitivity` | `aim_settings.tres` | 3.0 | 0.05–20, step 0.01 | TF2/CS units: × 0.022° per mouse count. |
| `fov` | `aim_settings.tres` | 110 | 60–130, step 1 | Degrees, measured as `fov_type` says. |
| `fov_type` | `aim_settings.tres` | `HORIZONTAL_4_3` | enum | `HORIZONTAL_4_3`, `HORIZONTAL_16_9`, `VERTICAL`. |
| `invert_y` | `aim_settings.tres` | false | bool | |

## How to test
Run `powershell -NoProfile -ExecutionPolicy Bypass -File workflow/tools/check.ps1`. It must pass. Angles are checked to ±0.01°.

**`tests/unit/test_fov_math.gd`** (pure):
- `vertical`: (110, h4:3) → 93.93; (90, h4:3) → 73.74; (103, h16:9) → 70.53; (90, vertical) → 90.00; (60, h4:3) → 46.83; (130, h4:3) → 116.26. (4)
- Same number, three types: (110, vertical) → 110.00, and it differs from (110, h4:3). (6)
- `horizontal_at` (input from `vertical`, not rounded): (vertical(110, h4:3), 16/9) → 124.59; (vertical(90, h4:3), 16/9) → 106.26; (vertical(90, h4:3), 4/3) → 90.00; (vertical(103, h16:9), 16/9) → 103.00; at 21/9 wider than at 16/9. (4, 5)
- `describe` at 16/9: (110, h4:3) → `110 h4:3 (94° v, 125° h)`; (103, h16:9) → `103 h16:9 (71° v, 103° h)`; (90, vertical) → `90 v (90° v, 121° h)`. (9)

**`tests/unit/test_aim_settings.gd`** (pure):
- A new `AimSettings`: sensitivity 3.0, fov 110, type `HORIZONTAL_4_3`, invert_y false. (2, 3, 4)
- `DEGREES_PER_COUNT` is 0.022. `radians_per_count()` at 3.0 = `deg_to_rad(0.066)`; at 1.5 = `deg_to_rad(0.033)`. (2)

**`tests/player/test_aim_setup.gd`** (instances `player.tscn` with its own `AimSettings.new()`, so the shared `.tres` isn't changed):
- After one frame: `config.mouse_sensitivity` 3.0, `config.degrees_per_unit` 0.022, `camera_rig.invert_mouse_y` false, `Camera3D.fov` 93.93 (not the scene's 90). (2, 4, 8)
- Live: set sensitivity 1.5, fov 90, invert_y true; after one frame `mouse_sensitivity` 1.5, `fov` 73.74, `invert_mouse_y` true. (3, 7)
- Type switch: fov_type `VERTICAL` with fov 110; after one frame `Camera3D.fov` 110. (6)
- Turn amount: `camera_rig.turn(Vector2(100, 0) * settings.radians_per_count())` with sensitivity 3.0 turns the player's yaw by 6.6° (100 counts × 0.066°). This checks the radians per count SUCC is given; SUCC's own handler can't run headless (behaviour 2).
- `settings` null before adding to the tree: after one frame, `fov` 93.93 and `mouse_sensitivity` 3.0. (10)
- A `PlayerAimSetup` under a plain `Node`: one `push_error` (asserted with GUT's error check), no crash, processing off. (10)

**`tests/debug/test_debug_overlay_aim.gd`** (new file, fast run, panel visible):
- The stats text contains `sens     3.00` and `fov      ` + `FovMath.describe(110, HORIZONTAL_4_3, <viewport aspect>)`. (9)
- After setting sensitivity 0.75 and fov 90: `sens     0.75` and the new describe text. (7, 9)
- With `aim_setup` null: `sens     —` and `fov      —`. (9)

**Raw input (behaviour 1):** no automated test. Headless Godot can't capture the mouse, and you decided against a manual ruler check. The proof is the Godot source facts above. The review checks that no new mouse-look path was added (nothing in `src/` reads `InputEventMouseMotion.relative`).

**Screenshot:** `powershell -NoProfile -ExecutionPolicy Bypass -File workflow/tools/screenshot.ps1` on `course_01` with the F3 panel open, showing `sens     3.00` and `fov      110 h4:3 (94° v, 125° h)` (2560×1440 is 16:9) and the wider view.

## Out of scope
- An in-game settings menu (#15, phase 4) and saving settings to disk (phase 4).
- Game presets, cm/360 entry or display, mouse DPI.
- An `m_yaw` setting (it's the constant `DEGREES_PER_COUNT`).
- FOV-based sensitivity scaling (monitor distance or zoom matching): waits for a scoped weapon.
- Separate up/down sensitivity (`m_pitch`).
- Gamepad look.
