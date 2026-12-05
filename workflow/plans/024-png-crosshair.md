# PNG crosshair
Issue: #24
Status: approved

This replaces #24's old scope, a configurable crosshair (size, gap, thickness, colour, centre dot, outline). The crosshair builder and importing your own PNG in game stay in phase 4 customisation (design.md "Core: customisation"). Here the user supplies one PNG and the game draws it at the screen centre.

**Start from main.** Branch `feat/024-png-crosshair`.

**Prerequisite: the PNG.** The user sends the crosshair PNG in the Implement chat. Save it as `assets/ui/crosshair.png`. Add one row to the ledger in `workflow/state/assets.md` with the source, licence and author the user gives. The repo is public: if the user made it, or it is CC0 or credit-free, go on. If it comes from an installed game or has no clear licence, stop and tell the user (same rule as the #18 sounds). Don't make or download a crosshair yourself.

Facts this plan relies on:
- Today the crosshair is a `Label` with the text `+` at `UI/HUD/Crosshair` in both course scenes (`levels/course_01/course_01.tscn:320-335`, `levels/movement_course/movement_course.tscn:880-895`). Its anchors are all 0.5, with offsets −15, −15, 17, 13. It has `theme_type_variation = &"HUDCrosshair"`.
- The `HUDCrosshair` theme type is in `assets/ui/hud_theme.tres:23-27` (white, outline (0.16, 0.16, 0.18), size 5, font size 20). Nothing else uses it.
- `tests/movement/test_movement_course.gd:56-63` checks that `UI/HUD/Crosshair` exists and that `UI/HUD` uses the HUD theme. Keep the node name and path so this test still passes unchanged.
- The viewport is 2560 × 1440 with no stretch mode (`project.godot:32-33`), so UI sizes are real screen pixels. The screen centre (1280, 720) is a corner between pixels.
- The rifle fires through the exact screen centre. The hit marker X (`src/ui/hit_marker_view.gd`) is centred on `size / 2` of a full-rect Control, so (1280, 720) too.
- `src/ui/hit_feedback_config.gd:14` has a comment "Matches the crosshair outline" for the marker outline colour.

## Behaviour
1. **Shape.** The crosshair is the PNG, drawn as it is: its own colours and transparency, no tint, no outline added.
2. **Position.** The PNG's centre is on the screen centre. Drawn size = `round(texture size × crosshair_scale)` on each axis. The top-left corner = `floor((screen size − drawn size) / 2)`, so it always sits on whole pixels. An even-sized PNG (like 32 × 32) is exactly centred: at scale 1 its top-left is (1264, 704). An odd-sized PNG can't be exactly centred on an even screen: it sits half a pixel up and left (31 × 31 → top-left (1264, 704)).
3. **Sharp at scale 1.** At scale 1 each PNG pixel lands on exactly one screen pixel. At other scales it is smoothed (linear filter, no mipmaps).
4. **Scale.** `crosshair_scale` (default 1.0) scales it about the centre. Changes apply live while the game runs.
5. **Layers.** It draws in the course HUD, under the hit marker X and the F3 panel, as the `+` did. It never takes mouse input.
6. **No PNG.** If the texture is empty, nothing is drawn and there is no error.
7. **Both courses.** `course_01` and `movement_course` show the PNG crosshair. The `+` Label and the `HUDCrosshair` theme type are gone.

## Files to touch
New:
- `assets/ui/crosshair.png` (prerequisite) and its `.import`.
- `src/ui/crosshair.gd`: `class_name Crosshair extends Control`.
  - `@export var texture: Texture2D`, `@export_range(0.25, 4.0, 0.05) var crosshair_scale: float = 1.0`.
  - `static func draw_rect_for(area_size: Vector2, texture_size: Vector2, scale: float) -> Rect2`: behaviour 2. Pure, so tests call it without a scene.
  - `_draw`: if `texture` is null, return. Otherwise `draw_texture_rect(texture, draw_rect_for(size, texture.get_size(), crosshair_scale), false)`.
  - `_process`: call `queue_redraw()` only when `texture`, `crosshair_scale` or `size` changed since the last draw (`_last_*` cache, AGENTS.md "Live config").
  - Full-rect anchors, `mouse_filter = MOUSE_FILTER_IGNORE`, `texture_filter = TEXTURE_FILTER_LINEAR`, set in the scene.
- `src/ui/crosshair.tscn`: root `Crosshair` (Control) with the script, full-rect anchors, the settings above and `texture` = `assets/ui/crosshair.png`.
- `tests/ui/test_crosshair.gd`: see How to test.

Changed:
- `levels/course_01/course_01.tscn`, `levels/movement_course/movement_course.tscn`: replace the `Crosshair` Label with an instance of `src/ui/crosshair.tscn`, named `Crosshair`, at the same place in `UI/HUD` (same child order, so the run labels still draw over or under it as before).
- `assets/ui/hud_theme.tres`: remove the 5 `HUDCrosshair/*` lines.
- `src/ui/hit_feedback_config.gd:14`: reword the comment to say what the colour is ("Dark outline around the X"), not that it matches the crosshair.

## Sliders
| Name | Default | Range | Where |
|---|---|---|---|
| `crosshair_scale` | 1.0 | 0.25–4.0, step 0.05 | `@export` on `Crosshair` |

The PNG itself is the shape. Size, gap, colour and the rest are the PNG's job until the phase 4 builder.

## How to test
Unit tests, `tests/ui/test_crosshair.gd`:
- Behaviour 2: `draw_rect_for(Vector2(2560, 1440), Vector2(32, 32), 1.0)` is `Rect2(1264, 704, 32, 32)`. Odd size: `(31, 31)` at 1.0 is `Rect2(1264, 704, 31, 31)`. Scale: `(32, 32)` at 2.0 is `Rect2(1248, 688, 64, 64)`. Non-whole: `(32, 32)` at 1.5 is `Rect2(1256, 696, 48, 48)`. The position is always whole numbers (test 0.25, 0.35 and 4.0 too). The rect's centre is within 0.5 px of (1280, 720) in every case.
- Behaviour 3: the shipped `crosshair.tscn` has `texture_filter = TEXTURE_FILTER_LINEAR`, and at scale 1 the drawn size equals the texture size.
- Behaviour 4: changing `crosshair_scale` on a live instance changes the rect on the next frame (use a 2560 × 1440 `size`, await a frame, check the cached rect or a redraw counter).
- Behaviour 5: `mouse_filter` is `MOUSE_FILTER_IGNORE`. In both course scenes, `Crosshair` is a child of `UI/HUD`, and the hit feedback layer (2) and DebugOverlay (10) are above the HUD's CanvasLayer.
- Behaviour 6: an instance with `texture = null` draws without errors (no `push_error`, GUT reports no engine errors).
- Behaviour 7: both course scenes have `UI/HUD/Crosshair` as a `Crosshair` with a non-null texture, no `Label` named Crosshair, and `hud_theme.tres` has no `HUDCrosshair` type.
- The existing `test_crosshair_uses_hud_theme` passes unchanged.

Screenshot: `workflow/tools/screenshot.ps1` on `course_01` with the debug overlay on. Zoom on the centre: the PNG is centred, crisp at scale 1. A second shot with a hit marker showing (hit the first dummy) shows the X centred around the PNG.

## Out of scope
- A crosshair builder (size, gap, thickness, colour, centre dot, outline), picking a PNG in game, tint, opacity. Phase 4 customisation.
- Saving crosshair settings to disk (phase 4 save/load).
- Hiding the crosshair (menus, results panel) or changing it per weapon.
