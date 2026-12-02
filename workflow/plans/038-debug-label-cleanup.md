# Debug label and node reference cleanup
Issue: #38
Status: merged (ca5d34a, review fixes 1f39c69, 2026-12-02); first merge skipped review (wrong global /implement skill), r1+r2 run afterwards

Fixes from the 2026-12-01 trial quality audit (`workflow/docs/quality-log.md`): Q7, Q1, Q8, Q9 and pattern P2, plus #29 change 5 (one AGENTS.md line per pattern decision). Refactor only, under half a day. No gameplay or feel change. Every existing test stays unchanged and green. #39 (idle per-frame work and hit markers, Q2–Q5) also touches `hit_markers.gd`, `hit_feedback.gd` and `debug_overlay.gd`, so it builds after this one merges.

## Behaviour
The player sees no change: same health labels, debug spheres, hit marker, sounds and overlay.

### Q7 + Q1: the health label gets its own script
1. New `src/debug/debug_health_label.gd`, `class_name DebugHealthLabel extends Label3D`, attached to the `HealthLabel` node in `src/targets/dummy.tscn`. The node keeps its name and type (tests find it as `HealthLabel`).
2. `@export var target: Dummy`, set in dummy.tscn to the root `Dummy` (P2 rule, behaviour 9).
3. Font size 64, pixel size 0.004 and outline size 12 are already set on the Label3D in dummy.tscn. Dummy's three exports that copy them onto the label (`label_font_size`, `label_pixel_size`, `label_outline_size`) are deleted; the Label3D's own properties are the controls. `label_offset` moves to the label as `@export var head_gap: float = 0.3` (metres above the head).
4. Dummy drops everything about the label: `_overlay`, `_label`, the four label exports, `_process`, `_update_label`, and the label line in `_sync_config`. Dummy gains `signal resized(height: float)`, emitted inside the existing "only on change" size block of `_sync_config` (so also on the first sync in `_ready`). `height` is the applied capsule height (`maxf(config.height, config.width)`). Dummy keeps health, hits, config sync and its physics priority.
5. The label connects to `target.resized` in its own `_ready`. Children are ready before their parent, so it gets the first emit from `Dummy._ready`. On `resized` it sets `position.y = height + head_gap`: 2.129 m for the default dummy, as today. A `head_gap` edit applies at the next resize (debug only, not a player slider).
6. Each frame (`_process`): `visible = overlay != null and overlay.panel_visible`; only while visible, `text = str(ceili(target.health.health))`. Same output as today.
7. Q1, finding the overlay: one `get_first_node_in_group(DebugOverlay.GROUP)` in `_ready`. While there is none, the label listens to `get_tree().node_added`, takes the first node that `is DebugOverlay`, and disconnects. When that overlay leaves the tree (`tree_exiting`), the label drops it and listens again. `_process` never searches the tree. (`node_added` fires before the overlay's `_ready`; the label reads `panel_visible` only in `_process`, after it.)

### P2: typed `@export` node references
8. These name-string lookups become typed `@export` node variables, set in `src/player/player.tscn`:
   - `src/debug/hit_markers.gd:27-31`: `@export var overlay: DebugOverlay`, `@export var rifle: Rifle`, `@export var respawn: PlayerRespawn`.
   - `src/ui/hit_feedback.gd:27`: `@export var rifle: Rifle`.
   - `src/debug/debug_overlay.gd:62`: `@export var respawn: PlayerRespawn`. Its `get_parent() as SUCC` guard stays (P1, kept).
   A null export means that hookup is off, with no error, as a missing node is today (HitFeedback or HitMarkers alone in a test still works). Doc comments that say "listens to the sibling X" are updated to name the exports.
9. AGENTS.md gets the P2 rule (behaviour 12), so new code follows it.

### Q8, Q9
10. Q8: delete `HitMarkerFade.clear()` (`src/ui/hit_marker_fade.gd:35`, no caller in `src/` or `tests/`).
11. Q9: `src/debug/speed_utils.gd:3` reads: `## Small helpers for reading the player's speed in Source units (DebugOverlay's speedometer and stats).`

### AGENTS.md pattern lines (#29 change 5)
12. A new `## Patterns` section right after `## Rules`, exactly these five lines:
    - `Parent must be SUCC: \`get_parent() as SUCC\`; if null, \`push_error\` and switch off this script's callbacks. Write it inline in each script; no shared helper.`
    - `Node references in src/: reach a sibling or any other node in the same scene through a typed \`@export\` node variable set in the .tscn, never \`get_node\`/\`get_node_or_null\` with a name string. \`$Child\` for a script's own child nodes is fine. A node in another scene: a group (like \`DebugOverlay.GROUP\`).`
    - `Pure logic: logic that needs no scene goes in a \`RefCounted\` class that takes the tick or time from its caller (like \`FireTimer\`, \`TargetHealth\`), so its tests need no scene.`
    - `Live config: read the config Resource every tick or frame so edits apply live. Where a clamp would warn or a setter would reset state, apply the value only when it changed (a \`_last_*\` cache).`
    - `Config default: \`if config == null: config = XConfig.new()\` at the top of \`_ready\`.`

## Files to touch
- New: `src/debug/debug_health_label.gd`.
- Changed: `src/targets/dummy.gd`, `src/targets/dummy.tscn`, `src/debug/hit_markers.gd`, `src/ui/hit_feedback.gd`, `src/debug/debug_overlay.gd`, `src/player/player.tscn`, `src/ui/hit_marker_fade.gd`, `src/debug/speed_utils.gd`, `AGENTS.md`.
- New tests: `tests/debug/test_debug_health_label.gd`, `tests/debug/test_node_refs.gd`. Existing test files are not edited.
- Not Implement's job: the quality-log statuses (/ideas sets them to `plan #N` when the issue is filed) and the `fixed` status after merge.

## Sliders
No new feel values, none removed in effect.
- `head_gap` (DebugHealthLabel): default 0.3 m, was Dummy `label_offset`. Debug only.
- Label font size 64, pixel size 0.004, outline size 12: the Label3D's own properties in dummy.tscn (already set to these values), no longer copied from Dummy exports.

## How to test
- `check.ps1` green with every existing test unchanged, in particular `tests/targets/test_dummy.gd` (label at 2.129 / 2.3 / 3.3 m, text 100 / 75 / 1, hidden with the panel off, hidden with no overlay), `tests/debug/test_hit_markers.gd`, `tests/ui/test_hit_feedback.gd`, `tests/debug/test_debug_overlay.gd`, `tests/unit/test_hit_marker_fade.gd`, `tests/unit/test_speed_utils.gd`.
- New `tests/debug/test_debug_health_label.gd`:
  - Overlay arrives later (behaviour 7): a dummy with no player → label hidden; then add a player with the panel visible → after 1 tick, label visible with text `100`.
  - Overlay leaves (behaviour 7): player + dummy, panel visible → label visible; free the player → after 1 tick label hidden, no errors; add a new player → visible again.
  - Dummy needs no label (behaviours 4, Q7): a dummy whose `HealthLabel` was freed before it entered the tree takes hits, dies and respawns with no errors.
  - `resized` (behaviours 4, 5): emitted once per size change with the applied height (width 2.0 → 2.0; height 3.0 → 3.0), never on 16 idle ticks.
- New `tests/debug/test_node_refs.gd` (behaviour 8): in an instanced `player.tscn`, `HitMarkers.overlay/rifle/respawn`, `HitFeedback.rifle` and `DebugOverlay.respawn` are the `DebugOverlay`, `Rifle` and `Respawn` nodes.
- Hand-back grep proof: no `get_node_or_null("` left in the three P2 files; no `DebugOverlay` or `HealthLabel` in `dummy.gd`; no `func clear` in `hit_marker_fade.gd`; the five AGENTS.md lines present.
- Screenshot: `screenshot.ps1` on the main scene (overlay on), to show nothing changed visually. The label behaviour is proven by the tests.

## Out of scope
- Q2–Q5: #39. Q6 and Q10: accepted.
- A generic health label for phase 3 enemies (they don't exist yet; `target` stays typed `Dummy`).
- A "panel toggled" signal on DebugOverlay (the label still reads `panel_visible` each frame, as today).
- Name lookups of a script's own children (`$Panel`, `KEY_ACTIONS` key boxes): allowed by the P2 rule.
