# Audit cleanup (2026-12-04 audit)
Issue: #44
Status: approved

Fixes every open finding of the 2026-12-04 quality audit (`workflow/docs/quality-log.md`): Q11–Q21, pattern P6, and docs D2–D11. D1 is not here: /ideas applies it with the roadmap update that files this issue. Refactor and doc edits only, about half a day. No gameplay or feel change. Every existing test stays unchanged and green. If the work runs past half a day, stop after the code part and tell the owner: the docs part (D2–D11) then becomes its own issue.

## Behaviour
The player sees no change. Code gets shorter, idle frames do less work, and each doc rule lives in one place.

### Code
1. **Q11** `src/run/run_time_format.gd`: one private static `_centis(ticks: int, tick_rate: int) -> int` holds the only `ticks * 100 / tick_rate` step and its `@warning_ignore`. `format`, `format_penalty` and `format_delta` (with `absi(ticks)`) call it. Same for the seconds/hundredths split: one helper returns `"%d.%02d"` of a centisecond count, used by `format_penalty` and `format_delta`. Output text is unchanged for every input.
2. **Q12 + P6** New `src/debug/debug_overlay_link.gd`: `class_name DebugOverlayLink extends RefCounted`. It takes the host `Node` in `_init`, and `start()` (called from the host's `_ready`) does today's lookup: find the overlay in `DebugOverlay.GROUP`; if none, listen to `node_added` and retry once deferred; on the overlay's `tree_exiting`, forget it and listen again, but only while the host is inside the tree. It exposes `overlay: DebugOverlay` and `panel_visible() -> bool` (false without an overlay). `src/run/course_gate.gd` and `src/debug/debug_health_label.gd` each own one link and lose their own `_find_overlay`, `_listen_for_overlay`, `_take_overlay`, `_on_node_added`, `_on_overlay_exiting` and the deferred retry in `_ready`. CourseGate still skips the lookup in the editor. `src/debug/hit_markers.gd` keeps its `@export var overlay` (same scene, AGENTS.md "Node references").
3. **Q13** `src/ui/run_kills_label.gd`: the one-arm `match` becomes `if run != null and run.clock.state == RunClock.State.RUNNING`. The `color` local goes; `_last_color` compares `running_color` directly.
4. **Q14** `src/player/fov_math.gd`: one const table keyed by `AimSettings.FovType` holds each type's aspect and label (`HORIZONTAL_4_3`: 4/3, "h4:3"; `HORIZONTAL_16_9`: 16/9, "h16:9"; `VERTICAL`: no aspect, "v"). `vertical()` and `describe()` read the table; neither has a `match` on the type. Adding a type means one table entry.
5. **Q15** `src/ui/run_results_panel.gd` `_apply_style`: no `Array[Color]` is built per frame. The four colours (`text_color`, `better_color`, `worse_color`, `new_best_color`) are compared with four `_last_*` fields. `_rebuild` forces the next style pass (a dirty flag or reset caches), because `_delta_negative` may have changed. Live colour edits still apply in the next frame.
6. **Q16** `src/debug/debug_health_label.gd`: while the panel is visible, the label builds `str(ceili(health))` only when the health value differs from the last one shown (a `_last_health` cache). It must not rely on the `damaged`/`respawned` signals alone: `Dummy.spawn()` (a run restart) resets health and emits nothing. Opening the panel shows the current health in the first visible frame.
7. **Q17** `src/targets/dummy.gd` `_sync_config`: `_collision.position` and `_mesh_instance.position` are written only inside the existing width/height change block. `_material.albedo_color` is written only when `config.color` differs from a new `_last_color` cache (start value `Color(NAN, NAN, NAN, NAN)`, so the first sync writes it). Live resize and live colour edits still apply in the next tick.
8. **Q18** `src/debug/debug_overlay.gd:6` comment: "Debug labels and gates find the overlay through this group: they're in another scene."
9. **Q19** `src/ui/run_timer_label.gd:16` comment: "Finished: the final time's colour."
10. **Q20** `src/debug/hit_markers.gd`: the empty check lives in the loops, not in `_drop_oldest`. The audit's other option (keep the guard, drop the loop tests) would hang: with `max_markers <= 0` and no markers, `size() >= max_markers` stays true and a guarded `_drop_oldest` does nothing. So: remove the `if _markers.is_empty(): return` guard from `_drop_oldest`, keep `not _markers.is_empty()` in `clear()`, the expiry loop and the cap loop, and the comment says "Callers make sure the list isn't empty." With `max_markers = 0` a hit still leaves exactly 1 marker.
11. **Q21** `src/run/run_result.gd`: `tick_rate` and the `_init` `rate` default come from `Engine.physics_ticks_per_second`, not a literal 128. The audit's other option, a `TickTime` type for `ticks` + `tick_rate`, is not done (few callers).

### Docs
Load the `writing-for-agents` skill before editing AGENTS.md, skills or agent files.

12. **D2** `workflow/docs/design.md:42`: cut "Special cases (crossing it backwards, and so on) are settled in the feature plan."
13. **D3** `workflow/docs/design.md:45`: cut ", or re-crossing the start gate" (the Start gate line owns that rule).
14. **D4** (Contradiction, side A, chosen with this plan's approval) `workflow/docs/design.md:106`: reword to match the roadmap: "A movement test course that feels right is the first finished piece. The roadmap's phase 1 gate checks it." roadmap.md:56 stays.
15. **D5** `AGENTS.md:32`: "tools/ (check, hook, review and screenshot scripts)".
16. **D6** `AGENTS.md:40`: add `run` to the scope list.
17. **D7** `AGENTS.md:17`: "Keep player.gd small once it exists (the first tech adds it)." `workflow/docs/design.md:74`: "One player script (`player.gd`, extends SUCC) will own the order things happen in each tick."
18. **D8** The 3-round limit and "rounds 2 and 3 review only the diff since the previous round": `workflow/REVIEW.md:3` keeps them. `.agents/skills/review/SKILL.md:8` and `:15` keep only the procedure (what to read and diff in each round) and point to REVIEW.md for the limit. `.claude/skills/implement/SKILL.md:46-47` keeps the flow (fix, run the next round, stop after the last) and points to REVIEW.md for the limit instead of restating "Round 3 … no round 4".
19. **D9** The worktree-removal rule: `.claude/skills/implement/SKILL.md` (Merge step 8) owns it. `.claude/skills/ideas/SKILL.md:11` keeps one pointer line ("remove each worktree that implement/SKILL.md Merge step 8 would remove, and report it") plus the dirty/unmerged and `claude/*` questions to the owner and their removal steps.
20. **D10** The audit reply format: `.claude/agents/auditor.md` owns it. `workflow/docs/quality-log.md:22` step 6 keeps: "It returns the section header, commit hash, findings table and pattern decisions (format in `.claude/agents/auditor.md`)." Don't touch the log's audit sections.
21. **D11** `.claude/skills/teach/SKILL.md:7`: "GotDot Engine" → "Godot Engine".
22. **P6** `AGENTS.md` `## Patterns`: add "Debug overlay link: a node in another scene than the DebugOverlay finds it through a `DebugOverlayLink`, and shows debug visuals only while `panel_visible()` is true."

## Files to touch
- New: `src/debug/debug_overlay_link.gd`.
- Changed code: `src/run/run_time_format.gd`, `src/run/course_gate.gd`, `src/debug/debug_health_label.gd`, `src/ui/run_kills_label.gd`, `src/player/fov_math.gd`, `src/ui/run_results_panel.gd`, `src/targets/dummy.gd`, `src/debug/debug_overlay.gd`, `src/ui/run_timer_label.gd`, `src/debug/hit_markers.gd`, `src/run/run_result.gd`.
- Changed docs: `workflow/docs/design.md`, `AGENTS.md`, `workflow/REVIEW.md`, `.agents/skills/review/SKILL.md`, `.claude/skills/implement/SKILL.md`, `.claude/skills/ideas/SKILL.md`, `.claude/agents/auditor.md` (only if its reply section needs a word to stay the owner), `workflow/docs/quality-log.md` (step 6 only), `.claude/skills/teach/SKILL.md`.
- New tests: `tests/debug/test_debug_overlay_link.gd`, `tests/debug/test_debug_health_label_idle.gd`, `tests/targets/test_dummy_idle.gd`, `tests/ui/test_run_results_panel_idle.gd`, `tests/unit/test_run_result_rate.gd`. Existing test files are not edited.
- Not Implement's job: quality-log finding statuses and roadmap.md (/ideas sets them).

## Sliders
None added, changed or removed.

## How to test
- `check.ps1` green with every existing test unchanged. These cover behaviours 1–5, 7 and 10 as they are today: `tests/unit/test_run_time_format.gd`, `test_run_time_format_penalty.gd`, `test_run_time_format_delta.gd` (1); `tests/debug/test_debug_health_label.gd` (overlay arrives later, leaves and returns, freeing the whole scene raises no error) and `tests/movement/test_course_gates.gd` `test_gates_show_only_with_the_f3_panel` (2); `tests/ui/test_run_kills_label.gd` (3); `tests/unit/test_fov_math.gd` (4); `tests/ui/test_run_results_panel.gd` incl. `test_live_sliders` (5); `tests/targets/test_dummy.gd` incl. `test_live_resize`, `test_unchanged_config_leaves_the_shape_alone` (7); `tests/debug/test_hit_markers_cap.gd` (10).
- New `tests/debug/test_debug_overlay_link.gd` (2): a host node with a link finds an overlay that is already in the group; finds one added later; forgets it when it leaves and finds the next one; `panel_visible()` is false with no overlay and follows the panel with one; freeing the host's whole scene (host leaves the tree before the overlay) raises no error.
- New `tests/debug/test_debug_health_label_idle.gd` (6): panel visible, set the label's `text` to a marker string; over 10 frames with no hit it stays the marker. After a hit it shows the new health. After a kill and `spawn()` (no signal) it shows full health. Hide the panel, hit, show it: the first visible frame shows the current health.
- New `tests/targets/test_dummy_idle.gd` (7): after the first sync, set the Collision node's position and the material's `albedo_color` to marker values; over 10 ticks with the config unchanged they stay. Change `config.height`: the positions update next tick. Change `config.color`: the colour updates next tick.
- New `tests/ui/test_run_results_panel_idle.gd` (5): after a finish, set the Time label's `font_color` override to a marker; over 10 frames with no colour change it stays. Change `text_color`: applied next frame. A finish faster than the best gives the delta `better_color`, then a slower one gives `worse_color` (rebuild forces the style pass).
- New `tests/unit/test_run_result_rate.gd` (11): set `Engine.physics_ticks_per_second` to 60, `RunResult.new().tick_rate` is 60, restore it after the test.
- Hand-back grep proof: in `run_time_format.gd`, `* 100 /` appears once; `_find_overlay` and `node_added` appear in neither `course_gate.gd` nor `debug_health_label.gd`; `match` appears in neither `fov_math.gd` nor `run_kills_label.gd`; no `Array[Color]` in `_apply_style`; `128` no longer in `run_result.gd`; `GotDot` nowhere in the repo; "placeholder until #20" gone; "3 review rounds" (or "Max 3") only in `workflow/REVIEW.md`; "--force" worktree rule text only in `implement/SKILL.md`.
- Screenshot: `screenshot.ps1` on the main scene (overlay on), showing gates, dummy health labels and HUD unchanged.

## Out of scope
- A `TickTime` type (Q21's other option).
- P7 (HUD sliders through `_last_*` caches): kept as is; the owner's pattern decision goes into AGENTS.md through /ideas, not this plan.
- D1 (roadmap Done list): /ideas applies it when filing this issue.
- Any other smell or doc line the audit did not list: write it down as a follow-up.
