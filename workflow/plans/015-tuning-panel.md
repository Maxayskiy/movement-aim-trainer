# Dev tuning panel
Issue: #15
Status: approved

## Behaviour
A dev-only panel for tuning the movement values in `src/player/player_config.tres` live while playing, for the phase 1 gate playtest. Players never see it (design.md "Core: movement": players get no sliders for feel values).

1. **Debug builds only.** The panel exists in the editor and debug exports (`OS.is_debug_build()`). In a release build it removes itself in `_ready`.
2. **F1 toggles it** (new input action `toggle_tuning`). It starts closed. **Esc also closes it.**
3. **Open:** the mouse is freed (`MOUSE_MODE_VISIBLE`). Mouse look and the rifle stop by themselves: both already need a captured mouse (`addons/SUCC/scripts/succ_camera.gd:105`, `src/weapons/rifle.gd:116`). The game keeps running and the movement keys still work, so you can watch the speedometer while you drag.
4. **Clicks don't recapture the mouse while it is open.** SUCC recaptures on any click that reaches `_unhandled_input` (`succ.gd:246`), so a full-screen transparent backdrop behind the panel absorbs clicks outside the rows (`mouse_filter = STOP`).
5. **Close** (F1 or Esc): the panel hides and the mouse is captured again.
6. **One row per value:** a label, a slider, an editable number box (exact values can be typed) and the default value. Bool values get a checkbox instead of a slider and number box.
7. **Live:** moving a slider or typing a number writes the value to the player's `SUCCConfig` at once (`config.set(property, value)`). SUCC reads these values every tick, so the next tick uses them. Building or refreshing the rows never writes to the config (`set_value_no_signal`). Otherwise a default that isn't on a step, like stop speed 157.48 u/s or crouch 0.3333, would be rounded into the config just by opening the panel.
8. **Source units on screen, metres stored:** speeds in u/s, lengths in u, gravity in u/s² (1 m = 39.37 u, `SUCCConfig.SOURCE_MULT`). Unitless values (accelerations, friction, modifiers) show as stored. Example: gravity 20.32 m/s² shows as 800.
9. **Default** is the value in `player_config.tres` on disk, read with `ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)`. That makes it the file value even after edits to the cached copy or a scene reload.
10. **Reset to defaults** button: writes every default back to the config and updates the rows.
11. **Copy values** button: puts one line per value on the clipboard, in stored units with the Source value as a comment, for example `gravity = 20.32  # 800 u/s²`, ready to paste into `player_config.tres` by hand.
12. **Session only:** nothing is saved to disk. Edits survive R and falling off (respawn), and quitting loses them. `player_config.tres` on disk never changes.

Rows are built at start from a data list (`TuningList` holding `TuningEntry` resources). Adding a value or changing a range means editing `movement_tuning.tres` in the inspector, not the scene. The panel edits base values only. Later upgrades will apply on top of them (design.md rule 7), so the panel never needs to know about upgrades.

## Files to touch
- `src/debug/tuning_entry.gd` (new): `class_name TuningEntry extends Resource`. Fields: `property: StringName`, `label: String`, `unit` (enum NONE, U, U_PER_S, U_PER_S2), `min_value`, `max_value`, `step` (all in display units).
- `src/debug/tuning_list.gd` (new): `class_name TuningList extends Resource`, `@export var entries: Array[TuningEntry]`.
- `src/debug/movement_tuning.tres` (new): the 13 entries in "Sliders" below, in that order.
- `src/debug/tuning_units.gd` (new): `RefCounted`, static, pure logic with no scene. Converts stored ↔ display per unit, builds the copy text from a config and a list, and has `allowed(debug_build: bool) -> bool` for behaviour 1.
- `src/debug/tuning_panel.gd` + `src/debug/tuning_panel.tscn` (new): a CanvasLayer with the backdrop, a PanelContainer, a ScrollContainer of rows, and the Reset and Copy buttons. The parent must be SUCC (AGENTS.md pattern; on null, `push_error` and switch off callbacks). Exports: `tuning: TuningList`, `start_open: bool = false` (for the proof screenshot), and layout values (`panel_width`, `font_size`), applied when they change as the HUD layout pattern says. Rows are built in code. If that makes the file long, a `TuningRow` script (`src/debug/tuning_row.gd`) holds one row.
- `src/player/player.tscn`: add a `TuningPanel` child instance with `tuning = movement_tuning.tres`.
- `project.godot`: input action `toggle_tuning` = F1.
- `tests/debug/test_tuning_units.gd`, `tests/debug/test_movement_tuning_list.gd`, `tests/debug/test_tuning_panel.gd` (new).
- `tests/debug/tuning_panel_proof.tscn` (new): player.tscn on a floor with the panel's `start_open` on, for the screenshot.

## Sliders
The ranges are the feel decisions; the defaults come from `player_config.tres`. Display units:

| Property | Label | Unit | Default (shown) | Min | Max | Step |
|---|---|---|---|---|---|---|
| gravity | Gravity | u/s² | 800 | 200 | 2000 | 10 |
| jump_height | Jump height | u | 45 | 10 | 120 | 1 |
| bhop_buffered_jump | Buffered jump | bool | on | — | — | — |
| acceleration | Ground accel | none | 7.5 | 1 | 20 | 0.5 |
| friction | Friction | none | 4 | 0 | 12 | 0.1 |
| stop_speed | Stop speed | u/s | 157 | 0 | 300 | 1 |
| max_speed | Max speed | u/s | 400 | 100 | 1000 | 5 |
| air_acceleration | Air accel | none | 100 | 0 | 500 | 5 |
| max_air_speed | Max air speed | u/s | 30 | 0 | 100 | 1 |
| enforce_max_velocity | Cap velocity | bool | off | — | — | — |
| max_velocity | Velocity cap | u/s | 5000 | 500 | 10000 | 100 |
| crouch_speed_modifier | Crouch speed × | none | 0.33 | 0.1 | 1.0 | 0.01 |
| sprint_speed_modifier | Sprint speed × | none | 1.0 | 1.0 | 3.0 | 0.05 |

Left out on purpose: collider sizes (SUCC applies them only in `apply_config()`, and changing them mid-run breaks contacts), camera, bob and tilt (all zeroed), and mouse (owned by `AimSettings`).

Not feel values, but exports: `panel_width` (default 420 px, 240–800), `font_size` (default 16, 10–32), `start_open` (false).

## How to test
Tests that change a config work on a `duplicate()` of it, never on the cached `player_config.tres`, so no edit leaks into other tests in the same run.

- **test_tuning_units.gd (pure):** stored → display and back for each unit (20.32 m/s² → 800 u/s²; 10.16 m/s → 400 u/s; 1.143 m → 45 u; 7.5 none → 7.5); a round trip keeps the value within 1e-4. Copy text has one line per entry in list order, in the `name = stored  # display unit` form (behaviour 11). `allowed(true)` is true and `allowed(false)` is false (behaviour 1).
- **test_movement_tuning_list.gd:** `movement_tuning.tres` has the 13 entries in the order above. Each `property` exists on `SUCCConfig` (in `get_property_list()`), and its type fits the entry (bool entries only on bool properties). For each float entry, min < max, step > 0, and the `player_config.tres` default shown in display units is inside [min, max].
- **test_tuning_panel.gd (scene):** builds a player rig with a duplicated config.
  - It starts closed. A `toggle_tuning` press opens it, a second press closes it, and Esc closes it (behaviour 2).
  - Open requests `MOUSE_MODE_VISIBLE`, close requests `MOUSE_MODE_CAPTURED`. If headless can't change the mouse mode, assert the mode the panel requested, through a field it exposes (behaviours 3, 5).
  - The backdrop covers the screen with `mouse_filter == STOP` (behaviour 4).
  - There is one row per entry, each showing its default (behaviour 6).
  - After the panel builds and opens, every config value still equals the file value exactly (behaviour 7, no rounding).
  - Setting the Max speed row to 600 makes `config.max_speed` 600 ÷ 39.37 on the same frame (behaviours 7, 8).
  - Reset restores every value to the file value (behaviours 9, 10).
  - After edits, `player_config.tres` loaded with `CACHE_MODE_IGNORE` still has its original values, and an edited value is still set after the player respawns (behaviour 12).
- **Movement check (scene):** set Max speed to 600 through the panel, hold forward on flat ground until speed settles, and check horizontal speed ≈ 600 u/s (±5). Then set Gravity to 400 through the panel, jump on flat ground, and check that the airtime (ticks from takeoff to landing) is about √2 times the airtime at 800 (ratio 1.41 ± 0.05). The apex can't be the check: SUCC sets the jump impulse to sqrt(2·g·h) (`succ.gd:480`), so the apex height is always `jump_height` whatever the gravity, and airtime is 2·sqrt(2h/g). This proves the panel drives real movement live.
- **Screenshot:** `workflow/tools/screenshot.ps1 -Scene res://tests/debug/tuning_panel_proof.tscn`: the panel open with all 13 rows, units and defaults visible, next to the debug overlay.

## Out of scope
- Saving tuned values to disk, and presets (phase 4 save/load, if ever, for dev values).
- Changing the defaults in `player_config.tres` (that's a separate change: `test_config_values` asserts them, so it needs test approval).
- Aim, rifle, target, hit feedback or run values on the panel. The `TuningList` design allows adding them later as another list.
- Upgrades or modifiers on top of base values (a phase 5+ item system, design.md rule 7).
- Any player-facing settings menu.
- Pausing the game while the panel is open.
