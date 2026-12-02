# Quality log
Status: living document

Report-only code quality audits, one section per roadmap phase gate (newest at the bottom). Audits block nothing. Each finding starts as `Status: open`; the owner changes it to `plan #N` (it becomes an issue through /ideas) or `accepted`. An accepted finding isn't reported again unless the code around it changed.

## How to run an audit

Run it in a fresh chat at a phase gate. The first audit runs at the end of phase 2, before phase 3 tech files start. Earlier gates (the phase 1 gate playtest, even if it's held later) don't start the log.

1. **Scope.** The `src/` files changed since the commit named in the newest audit section: `git diff --name-only <hash> HEAD -- src`. If there is no audit section yet, all of `src/`.
2. **Context.** Read AGENTS.md and every earlier finding marked `accepted`.
3. **Check.** Check each file in scope against the smells and project checks below. Each is a judgement call. A rule in AGENTS.md or a decision in a plan wins over a smell. Skip what check.ps1 already enforces (format, lint, types, warnings, complexity).
4. **Write.** Append `## YYYY-MM-DD, phase N gate, commit <short hash>`, a scope line, then one line per finding:
   `Q<n>. file:line. <smell or check>. <problem>. Fix: <suggested fix>. Status: open`
   Number findings on from the last `Q` id in this file.
5. **Patterns.** List any pattern seen in 3 or more places under a `Patterns` line in the section. The owner decides each one once (keep, replace, or make a helper), and one line goes into AGENTS.md.
6. **Stop.** Change no other file. Hand the section to the owner.
7. **Optional, owner only.** The owner may run `/improve-codebase-architecture` afterwards for deepening ideas. If the owner wants any of its candidates kept, the chat adds them to the same section as findings, with `Architecture` as the smell or check.

## Smells

Fowler's code smells (*Refactoring*, ch. 3), as listed in Matt Pocock's `code-review` skill, github.com/mattpocock/skills, commit bbadaa6, MIT. Restated for GDScript.

1. **Mysterious Name**: a name that doesn't say what the thing does or holds → rename it.
2. **Duplicated Code**: the same logic in two or more places → one function that both call.
3. **Feature Envy**: a function that uses another object's data more than its own → move it to that object.
4. **Data Clumps**: the same few values always passed or stored together → one type (a Resource or inner class).
5. **Primitive Obsession**: a plain int, float or String standing in for a game concept → a small type or an enum.
6. **Repeated Switches**: the same `match` or if-chain on the same value in several places → one shared table, or one method per type.
7. **Shotgun Surgery**: one change needs edits in many files → gather what changes together into one script.
8. **Divergent Change**: one script changes for several unrelated reasons → split it.
9. **Speculative Generality**: hooks, parameters or abstractions that no plan needs → delete them.
10. **Message Chains**: long `a.b.c.d` walks through other nodes → one method on the first object.
11. **Middle Man**: a script that mostly forwards calls → call the target directly.
12. **Refused Bequest**: a script that `extends` a class but ignores or overrides most of it → use composition.

## Project checks

1. Work done every frame or tick while nothing it depends on changed.
2. A comment that no longer matches the code.
3. Code that breaks a pattern line in AGENTS.md.

## 2026-12-01, trial audit before phase 2 gate, commit 0bf9640
Scope: all of `src/` (no earlier audit section; no accepted findings). 17 scripts read; `.tscn`/`.tres` not checked.

Q1. src/targets/dummy.gd:114. Check 1 (per-frame work). With no DebugOverlay in the scene, `is_instance_valid(_overlay)` is false every frame, so each dummy calls `get_first_node_in_group` every frame. Fix: look the overlay up once (in `_ready`, or when it enters the group) and re-check only when it is freed. Status: plan, pending
Q2. src/ui/hit_feedback.gd:32. Check 1. `_process` re-assigns config and calls `queue_redraw()` every frame, including all the time the marker is at alpha 0. Fix: redraw only while alpha > 0, plus one final frame. Status: plan, pending
Q3. src/debug/debug_overlay.gd:94. Check 1. `_process` rebuilds the 13-line stats string, sets the label text and does 6 `get_node` lookups for the key boxes every frame, even when the F3 panel is hidden. Fix: skip the panel work while `_panel.visible` is false (the speedometer still updates). Status: plan, pending
Q4. src/debug/hit_markers.gd:16. Primitive Obsession / Data Clumps. Markers are `Array[Array]` entries read as `entry[0]` (node) and `_markers[0][1]` (spawn usec). Fix: a small inner class `Marker` with `node` and `spawned_usec`. Status: plan, pending
Q5. src/debug/hit_markers.gd:58 and :72. Duplicated Code. "Free the oldest marker" is written twice (expiry loop and cap loop); the `not _markers.is_empty()` at :72 is redundant after the `size() >= max_markers` test. Fix: one `_drop_oldest()`. Status: plan, pending
Q6. src/weapons/rifle.gd:95-101 (also src/player/respawn.gd:27). Message Chains. `_player.camera_rig.pitch`, `.camera.global_position` and `.view_height` are walked through two nodes, 3 times in `aim()`. Fix: read `var rig = _player.camera_rig` once at the top of `aim()`. (The chain can't move into SUCC: addons/ is read-only.) Status: accepted
Q7. src/targets/dummy.gd:22 and :113. Divergent Change. The target script also owns a debug label and knows `DebugOverlay`, so it changes for gameplay and for debug UI. Phase 3 enemies will want the same label. Fix: move the label into its own child script that finds the overlay; Dummy keeps only health and hit logic. Status: plan, pending
Q8. src/ui/hit_marker_fade.gd:35. Speculative Generality. `clear()` has no caller in `src/` or `tests/`. Fix: delete it. Status: plan, pending
Q9. src/debug/speed_utils.gd:3. Check 2 (stale comment). It says "used later by the speed meter"; DebugOverlay already uses it. Fix: reword to say what it is for now. Status: plan, pending
Q10. src/weapons/rifle.gd:122-149. Divergent Change (mild). `_fire` casts the ray, calls `take_hit` by duck typing (`has_method`/`call`, `result: Variant`, `called` flag), validates the return type and emits two signals, in 28 lines. Duck typing is deliberate (test targets such as tests/helpers/hit_target.gd rely on it). Fix: if it grows, split into `_cast()` and `_report()`. Status: accepted

Patterns
- P1. Parent-must-be-SUCC guard: `get_parent() as SUCC`, then `push_error` and switch off the callbacks (rifle.gd:47, respawn.gd:15, debug_overlay.gd:53). Each disables different callbacks, so a shared helper saves little.
- P2. Sibling lookup by node-name string: `get_node_or_null("Rifle")` and similar (hit_markers.gd:27, :28, :31; hit_feedback.gd:27; debug_overlay.gd:62). A rename silently turns the feature off.
- P3. Pure-logic `RefCounted` that takes the tick or time from its caller, so tests need no scene (FireTimer, TargetHealth, HitMarkerFade, PerfSampler, BhopTracker).
- P4. Config `Resource` polled every tick or frame, with an "only on change" guard where a clamp would warn or a setter would reset state (rifle.gd:110, dummy.gd:87-109, hit_feedback.gd:32-38 and :56).
- P5. `if config == null: config = XConfig.new()` default in `_ready` (rifle.gd:53, dummy.gd:44, hit_feedback.gd:21).
