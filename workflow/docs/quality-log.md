# Quality log
Status: living document

Report-only quality audits of code and docs, one section per audit (newest at the bottom). Audits block nothing. Each finding starts as `Status: open`. The owner changes a code (`Q`) finding to `plan #N` (it becomes an issue through /ideas) or `accepted`, and a doc (`D`) finding to `applied` (/ideas makes the edit) or `accepted`. A finding that is `accepted`, `applied`, `plan #N` or `plan, pending` isn't reported again unless the text around it changed.

## How to run an audit

An audit runs every 10 merges to main, counted with `git rev-list --merges <hash>..main --count`, where `<hash>` is the commit in the newest section's header. It runs automatically from /implement Merge through the `auditor` subagent, or early with `/audit`. Start from a fresh context. Doc commits don't count as merges, so after a big design session run `/audit` early.

1. **Scope.** Two scopes, both from the commit named in the newest audit section. If there is no audit section yet, every file in each scope.
   - Code: `git diff --name-only <hash> HEAD -- src`.
   - Docs: `git diff --name-only <hash> HEAD -- AGENTS.md CLAUDE.md workflow/docs workflow/REVIEW.md .claude/skills .claude/agents .agents/skills`, minus this file. Plans, reviews, research and state notes are records or working notes: they stay out of scope. Check each changed doc against every other in-scope doc, changed or not: a contradiction needs both sides.
2. **Context.** Read AGENTS.md and every earlier finding whose status is `accepted`, `applied`, `plan #N` or `plan, pending`. Don't report any of them again unless the code or text around it changed since that audit's commit.
3. **Check.** Check each code file in scope against the smells and project checks below, and each doc in scope against the doc checks. Each is a judgement call. A rule in AGENTS.md or a decision in a plan wins over a smell or a doc check. Skip what check.ps1 already enforces (format, lint, types, warnings, complexity). For docs, read every line of each changed doc and report every hit, small ones included: the owner filters, not the auditor. A line that leaves a question open ("Open: …") contradicts another line that already answers it.
4. **Write.** Append `## YYYY-MM-DD, after <n> merges, commit <short hash>` (`manual, after <n> merges` when run from `/audit`), where `<short hash>` is main's HEAD at the start of the audit, so the next count starts there. Then a scope line, then one line per finding:
   `Q<n>. file:line. <smell or check>. <problem>. Fix: <suggested fix>. Status: open`
   Number findings on from the last `Q` id in this file. Then a `Docs` line and one line per doc finding:
   `D<n>. file:line. <doc check>. <problem>. Fix: <exact cut or rewrite>. Status: open`
   Number them on from the last `D` id in this file. For a Contradiction, Fix lists both sides (`A: file:line says …; B: file:line says …`) and picks neither.
   The scope line names both scopes; for an empty one it says `no src/ changes` or `no doc changes`. With both empty, still write the header plus `Scope: no src/ or doc changes since <hash>. No findings.`, so the count resets.
5. **Patterns.** List any pattern seen in 3 or more places under a `Patterns` line in the section, one per line: `- P<n>. <pattern>. Status: open`. The owner decides each one once (`keep`, `replace (plan #N)` or `helper (plan #N)`), and one line goes into AGENTS.md.
6. **Stop.** Change no other file, docs included: doc fixes are the owner's call, and /ideas applies them. The auditor commits only this file on main (`docs(quality): add quality audit <date>`) and doesn't push. It returns, for the owner, the section header, the commit hash, a table of findings with a recommendation (`Q`: `plan` or `accept`; `D`: `apply` or `accept`, or `ask` for a Contradiction) and a one-line reason each, and a recommended decision per pattern. Statuses in the log stay `open`; recommendations go only in the reply.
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

## Doc checks

1. **Contradiction**: two places say different things about the same fact or rule.
2. **Said twice**: the same rule or fact in two or more places. Fix names the file that owns it and what the others do (cut, or a one-line pointer). A deliberate pointer, such as AGENTS.md's one-line pitch linking to design.md, is not Said twice.
3. **History**: dates, "reworked from", "decided on", "it started as", when they guide no current work.
4. **Ghost**: a thing the project never had or has dropped (example: "rocket jumps are replaced by grenade jumps" when rocket jumps never existed).
5. **Stale claim**: a path, file, autoload, skill or command that the repo shows is missing or different.
6. **Filler**: a sentence that adds no fact or rule ("they could be anything", "somehow").

## 2026-12-01, trial audit before phase 2 gate, commit 0bf9640
Scope: all of `src/` (no earlier audit section; no accepted findings). 17 scripts read; `.tscn`/`.tres` not checked.

Q1. src/targets/dummy.gd:114. Check 1 (per-frame work). With no DebugOverlay in the scene, `is_instance_valid(_overlay)` is false every frame, so each dummy calls `get_first_node_in_group` every frame. Fix: look the overlay up once (in `_ready`, or when it enters the group) and re-check only when it is freed. Status: fixed #38
Q2. src/ui/hit_feedback.gd:32. Check 1. `_process` re-assigns config and calls `queue_redraw()` every frame, including all the time the marker is at alpha 0. Fix: redraw only while alpha > 0, plus one final frame. Status: fixed #39
Q3. src/debug/debug_overlay.gd:94. Check 1. `_process` rebuilds the 13-line stats string, sets the label text and does 6 `get_node` lookups for the key boxes every frame, even when the F3 panel is hidden. Fix: skip the panel work while `_panel.visible` is false (the speedometer still updates). Status: fixed #39
Q4. src/debug/hit_markers.gd:16. Primitive Obsession / Data Clumps. Markers are `Array[Array]` entries read as `entry[0]` (node) and `_markers[0][1]` (spawn usec). Fix: a small inner class `Marker` with `node` and `spawned_usec`. Status: fixed #39
Q5. src/debug/hit_markers.gd:58 and :72. Duplicated Code. "Free the oldest marker" is written twice (expiry loop and cap loop); the `not _markers.is_empty()` at :72 is redundant after the `size() >= max_markers` test. Fix: one `_drop_oldest()`. Status: fixed #39
Q6. src/weapons/rifle.gd:95-101 (also src/player/respawn.gd:27). Message Chains. `_player.camera_rig.pitch`, `.camera.global_position` and `.view_height` are walked through two nodes, 3 times in `aim()`. Fix: read `var rig = _player.camera_rig` once at the top of `aim()`. (The chain can't move into SUCC: addons/ is read-only.) Status: accepted
Q7. src/targets/dummy.gd:22 and :113. Divergent Change. The target script also owns a debug label and knows `DebugOverlay`, so it changes for gameplay and for debug UI. Phase 3 enemies will want the same label. Fix: move the label into its own child script that finds the overlay; Dummy keeps only health and hit logic. Status: fixed #38
Q8. src/ui/hit_marker_fade.gd:35. Speculative Generality. `clear()` has no caller in `src/` or `tests/`. Fix: delete it. Status: fixed #38
Q9. src/debug/speed_utils.gd:3. Check 2 (stale comment). It says "used later by the speed meter"; DebugOverlay already uses it. Fix: reword to say what it is for now. Status: fixed #38
Q10. src/weapons/rifle.gd:122-149. Divergent Change (mild). `_fire` casts the ray, calls `take_hit` by duck typing (`has_method`/`call`, `result: Variant`, `called` flag), validates the return type and emits two signals, in 28 lines. Duck typing is deliberate (test targets such as tests/helpers/hit_target.gd rely on it). Fix: if it grows, split into `_cast()` and `_report()`. Status: accepted

Patterns
- P1. Parent-must-be-SUCC guard: `get_parent() as SUCC`, then `push_error` and switch off the callbacks (rifle.gd:47, respawn.gd:15, debug_overlay.gd:53). Each disables different callbacks, so a shared helper saves little.
- P2. Sibling lookup by node-name string: `get_node_or_null("Rifle")` and similar (hit_markers.gd:27, :28, :31; hit_feedback.gd:27; debug_overlay.gd:62). A rename silently turns the feature off.
- P3. Pure-logic `RefCounted` that takes the tick or time from its caller, so tests need no scene (FireTimer, TargetHealth, HitMarkerFade, PerfSampler, BhopTracker).
- P4. Config `Resource` polled every tick or frame, with an "only on change" guard where a clamp would warn or a setter would reset state (rifle.gd:110, dummy.gd:87-109, hit_feedback.gd:32-38 and :56).
- P5. `if config == null: config = XConfig.new()` default in `_ready` (rifle.gd:53, dummy.gd:44, hit_feedback.gd:21).

## 2026-12-04, after 10 merges, commit 9d72f15
Scope: code: 25 `.gd` scripts changed in `src/` since 0bf9640 (debug, player aim, run, targets/dummy, ui); `.tscn`/`.tres` not checked. Docs: AGENTS.md, `.claude/agents/auditor.md`, `.claude/skills/{audit,ideas,implement}`, design.md, roadmap.md and learning-path.md (deleted), checked against every other in-scope doc.

Q11. src/run/run_time_format.gd:8, :19, :28. Duplicated Code. The `ticks * 100 / tick_rate` centisecond step and the `centis / 100, centis % 100` split are written three times, each with its own `@warning_ignore`. Fix: one private `_centis(ticks, tick_rate)` (and one seconds/hundredths split) that all three formats call. Status: plan #44
Q12. src/run/course_gate.gd:100-130 and src/debug/debug_health_label.gd:36-67. Duplicated Code. The overlay lookup (`_find_overlay`, `_listen_for_overlay`, `_take_overlay`, `_on_node_added`, `_on_overlay_exiting`, plus the `_ready` deferred retry) is the same ~30 lines in both, so a fix to one must be copied to the other. Fix: one small `RefCounted` or child node (for example `DebugOverlayLink`) that finds the overlay and exposes `overlay`/`panel_visible`; both scripts own one. Status: plan #44
Q13. src/ui/run_kills_label.gd:31-36. Speculative Generality. `match run.clock.state` has one arm, and `color` is always `running_color`, so the `color` local and the `_last_color` pair are indirection for a single value. Fix: replace the `match` with `if run != null and run.clock.state == RunClock.State.RUNNING`, and compare `running_color` directly. Status: plan #44
Q14. src/player/fov_math.gd:12 and :30. Repeated Switches. `vertical()` and `describe()` both `match` on `AimSettings.FovType`; a new FOV type needs both edited. Fix: one const table keyed by `FovType` holding aspect and label. Status: plan #44
Q15. src/run/run_results_panel.gd:106-109. Check 1 (per-frame work). `_apply_style` builds a new 4-element `Array[Color]` every frame (also while the panel is hidden) just to compare it with `_last_colors`. Fix: compare the four colors against four `_last_*` fields, or skip `_apply_style` while `_shown` is null. Status: plan #44
Q16. src/debug/debug_health_label.gd:26-33. Check 1. `_update` runs every frame per dummy and, while the F3 panel is open, builds `str(ceili(health))` each frame although health changes only on a hit or respawn. Fix: set `text` from `target.damaged`/`respawned`, and keep only the `visible` line in `_process` (or cache the last health value). Status: plan #44
Q17. src/targets/dummy.gd:110-112. Check 1. `_sync_config` writes `_collision.position`, `_mesh_instance.position` and `_material.albedo_color` every physics tick for every dummy, though they change only when the config changes (a course has many dummies). Fix: put those three writes inside the existing `_last_width`/`_last_height` change block, plus a `_last_color` cache. Status: plan #44
Q18. src/debug/debug_overlay.gd:6. Check 2 (stale comment). It says "Dummy health labels find the overlay through this group", but CourseGate finds it the same way and the dummy no longer does. Fix: "Debug labels and gates find the overlay through this group: they're in another scene." Status: plan #44
Q19. src/ui/run_timer_label.gd:16. Check 2. "Finished: a placeholder until #20." Issue #20 is closed, and the results panel (#21) shows the final time. Fix: reword to "Finished: the final time's colour." Status: plan #44
Q20. src/debug/hit_markers.gd:67-70 and :85. Check 2. The `_drop_oldest` comment says its empty guard lets a cap loop with `max_markers <= 0` end, but the cap loop ends through its own `not _markers.is_empty()` test at :85; with that test the guard at :70 only serves `clear()` and the expiry loop, which both test too. One of the three checks is redundant. Fix: keep the guard in `_drop_oldest` and drop the loop tests, or the reverse, and make the comment say which. Status: plan #44
Q21. src/run/run_time_format.gd:6, :17, :25 (also src/run/run_penalty.gd:8, src/run/run_result.gd:8). Data Clumps. `ticks` and `tick_rate` always travel together as two ints, and `tick_rate` defaults to a literal 128 in `RunResult` instead of `Engine.physics_ticks_per_second`. Fix: a small `TickTime` type, or default `RunResult.tick_rate` from the engine; low value while there are only these callers. Status: plan #44

Patterns
- P6. Debug visuals shown only while the F3 panel is open: `visible = overlay != null and overlay.panel_visible` (debug_health_label.gd:31, course_gate.gd:77, hit_markers.gd:60 and :76). Two find the overlay by group, one through an `@export`. Status: helper (plan #44)
- P7. HUD Control with `top_offset` and `font_size` sliders re-applied from `_process` through `_last_*` caches (run_timer_label.gd:55-62, run_kills_label.gd:52-59, run_results_panel.gd:87-99). Status: keep

Docs
D1. workflow/docs/roadmap.md:56-60. Stale claim. #24 PNG crosshair is merged (9d72f15) but is step 1 of "Phase 2 order" and missing from the Done list. Fix: add `#24 PNG crosshair` to the Done list, delete step 1, renumber the other two. Status: applied
D2. workflow/docs/design.md:42. Filler. "Special cases (crossing it backwards, and so on) are settled in the feature plan." The gates are built (#42) and the plan settled them; the sentence guides no work now. Fix: cut it. Status: plan #44
D3. workflow/docs/design.md:42 and :45. Said twice. The start-gate re-cross restarting the run is stated in the Start gate line and again in "During a run". Fix: design.md:45 keeps the targets-stay-dead rule and the restart/fall-off reset; cut ", or re-crossing the start gate" there. Status: plan #44
D4. workflow/docs/design.md:106 and workflow/docs/roadmap.md:56. Contradiction. A: design.md:106 says a movement test course that feels right comes "before anything else is built"; B: roadmap.md:56 says phase 2 (rifle, dummies, gates, timed course) was "started before the phase 1 gate", and the gate is not passed yet. Fix: A: reword design.md:106 to match roadmap.md:56; B: roadmap.md:56 holds the phase 1 gate until the playtest and stops phase 2 work. Picks neither. Status: plan #44 (side A)
D5. AGENTS.md:32 (Layout). Stale claim. "tools/ (check and hook scripts)" omits `review.ps1`, `screenshot.ps1`, `typecheck_all.gd` and `screenshot.gd`. Fix: "tools/ (check, hook, review and screenshot scripts)". Status: plan #44
D6. AGENTS.md:40 (Naming, scopes). Stale claim. The scope list lacks `run`, which commit df2cd33 (`feat(run): ...`) uses. Fix: add `run` to the scope list. Status: plan #44
D7. AGENTS.md:17 (Rules, "Keep player.gd small") and workflow/docs/design.md:74. Stale claim. `src/player/player.gd` does not exist (the player is a SUCC node in player.tscn, `src/player/techs/` only holds `.gitkeep`); roadmap.md:34 says the first tech brings it. Fix: AGENTS.md "Keep player.gd small once it exists (the first tech adds it)"; design.md:74 "will be" instead of present tense. Status: plan #44
D8. workflow/REVIEW.md:3, .agents/skills/review/SKILL.md:8 and :15, .claude/skills/implement/SKILL.md:46-47. Said twice. The 3-round limit and "rounds 2 and 3 review only the diff since the previous round" are written in all four places. Fix: REVIEW.md:3 owns the limit; the review SKILL keeps the procedure only; implement keeps the flow and points to REVIEW.md. Status: plan #44
D9. .claude/skills/ideas/SKILL.md:11 and .claude/skills/implement/SKILL.md:60-64. Said twice. The worktree-removal rule (clean, HEAD merged into main, `git worktree remove`, no `--force`, report if Windows refuses) is written in both. Fix: implement/SKILL.md owns it; ideas/SKILL.md keeps one pointer line plus the dirty/unmerged question to the owner. Status: plan #44
D10. .claude/agents/auditor.md:34-38 and workflow/docs/quality-log.md:22. Said twice. The reply format (header, hash, table with recommendation, pattern lines) is described in both; the empty-folder line exists only in auditor.md. Fix: auditor.md owns the reply format; quality-log.md step 6 keeps "returns the section header, commit hash, findings table and pattern decisions (format in the auditor)". Status: plan #44
D11. .claude/skills/teach/SKILL.md:7. Stale claim (typo). "GotDot Engine". Fix: "Godot Engine". Status: plan #44
