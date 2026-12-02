# Idle per-frame work and hit marker storage
Issue: #39
Status: merged (46fa292, 2026-12-02); review r1 3 findings, all minor

Fixes from the 2026-12-01 trial quality audit (`workflow/docs/quality-log.md`): Q2, Q3, Q4, Q5. Refactor only, a few hours. No gameplay or feel change. Every existing test stays unchanged and green. Build after #38 (debug label cleanup) merges: both touch `hit_markers.gd`, `hit_feedback.gd` and `debug_overlay.gd`.

## Behaviour
The player sees no change. Only work that changes nothing on screen stops.

### Q2: hit marker redraws only while it shows
1. `src/ui/hit_feedback.gd` `_process`: compute the alpha first (`fade.alpha(now)` if `config.marker_enabled`, else 0). If it is 0 and the last drawn alpha was also 0, return: no config assignment, no `queue_redraw()`. Otherwise do today's work (duration, config, colour, alpha, `queue_redraw()`) and remember the drawn alpha. So the marker redraws every frame while visible, plus one final frame at alpha 0, then not at all until the next hit.
2. Live config edits still apply: while the marker shows, every frame; while idle, at the next hit (that redraw reads the config).

### Q3: debug panel work only while the panel shows
3. `src/debug/debug_overlay.gd` `_process`: the speedometer text and `sampler.add_frame` run every frame as today (fps and ms are ready the moment the panel opens). The stats string, `_stats.text` and the key box alphas run only while `_panel.visible`.
4. F3 opens the panel in `_unhandled_input`, which runs before `_process` in the same frame, so the first visible frame already shows current stats and keys.
5. The six key box Labels are looked up once in `_ready` (from `KEY_ACTIONS`, own children of the overlay scene), not with `get_node` every frame.

### Q4 + Q5: hit marker storage
6. `src/debug/hit_markers.gd`: an inner class `Marker` with `node: MeshInstance3D` and `spawned_usec: int`; `_markers: Array[Marker]`. No more `entry[0]` / `entry[1]` reads or `Array[Array]`.
7. One `_drop_oldest()` frees the oldest marker's node and removes it; the expiry loop and the cap loop both call it.
8. The audit called the cap loop's `not _markers.is_empty()` redundant. It is not when `max_markers <= 0`: without it, an empty list still passes `size() >= max_markers` and the loop never ends. Keep the loop finite (the empty check stays, in the loop or in `_drop_oldest()`). Today's result with `max_markers = 0` stays: a hit leaves exactly 1 marker.

## Files to touch
- Changed: `src/ui/hit_feedback.gd`, `src/debug/debug_overlay.gd`, `src/debug/hit_markers.gd`.
- New tests: `tests/ui/test_hit_feedback_idle.gd`, `tests/debug/test_debug_overlay_idle.gd`, `tests/debug/test_hit_markers_cap.gd`. Existing test files are not edited.
- Not Implement's job: the quality-log statuses (/ideas sets `plan #N` when the issue is filed).

## Sliders
None added, changed or removed.

## How to test
- `check.ps1` green with every existing test unchanged, in particular `tests/ui/test_hit_feedback.gd` (fade in game, alpha 0 after the fade), `tests/debug/test_debug_overlay.gd` (stats, keys, toggle, respawn clears stats) and `tests/debug/test_hit_markers.gd` (cap 64 drops the oldest, lifetime, respawn clears, hidden with the panel).
- New `tests/ui/test_hit_feedback_idle.gd` (behaviours 1, 2): count the marker view's `draw` signal. Before any hit, 0 draws over 30 frames. After a hit, draws happen during the fade; once the fade has ended, the view's alpha is 0 and there are 0 draws over the next 30 frames. A second hit draws again.
- New `tests/debug/test_debug_overlay_idle.gd` (behaviours 3, 4, 5): panel hidden, player moving and `jump` pressed (`Input.action_press`) → the stats text and the `KeyJump` alpha don't change over 10 frames, while the speedometer text does. Show the panel → after 1 frame the stats show the current speed and `KeyJump` is lit.
- New `tests/debug/test_hit_markers_cap.gd` (behaviour 8): with `max_markers = 0` and the panel visible, a hit leaves 1 marker and the test finishes (no hang); a second hit still leaves 1.
- Hand-back grep proof: no `Array[Array]`, `[0][0]` or `[0][1]` in `hit_markers.gd`; one `queue_free` call site in it.
- Screenshot: `screenshot.ps1` on the main scene (overlay on), to show nothing changed visually.

## Out of scope
- Skipping the speedometer text while `show_speedometer` is off (same smell, not in the audit; follow-up if wanted).
- A redraw-on-change setter in `HitMarkerView`.
- Q1, Q7–Q9, P2: #38. Q6, Q10: accepted.
