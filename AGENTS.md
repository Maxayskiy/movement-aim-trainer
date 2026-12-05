# Movement aim trainer

First-person movement course game (timed courses with targets, like Titanfall 2's Gauntlet) in Godot 4.7.2+ (typed GDScript). Source-style movement on top of the SUCC addon. Vision: workflow/docs/design.md. Build order: workflow/docs/roadmap.md.

## Check your work
- Run `powershell -NoProfile -ExecutionPolicy Bypass -File workflow/tools/check.ps1` after every step. It must pass before you say you're done.
- Show proof: test output, plus a screenshot with debug overlays for anything visual.
- Never edit or delete a test to make it pass. If you think a test is wrong, stop and tell me.
- Changing check.ps1's real-time test list (`$realTimeTests`) is a test change: it needs my approval.
- Godot is `$env:GODOT`, else `C:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe`. Call it `& $godot` below.
- One test file: `& $godot --headless --path . -s res://addons/gut/gut_cmdln.gd -gtest=res://tests/<dir>/<file>.gd -gexit`
- Run the game: `& $godot --path .`

## Rules
- Godot 4 APIs only. Never Godot 3 (KinematicBody, yield, deg2rad, move_and_slide(velocity)).
- Use static types everywhere.
- One movement tech per file in src/player/techs/. Keep player.gd small once it exists (the first tech adds it).
- Every gameplay value that affects feel must be an @export or a settings value, never a hard-coded number.
- Work only on what the issue's plan (`workflow/plans/NNN-slug.md`) lists. List anything else as a follow-up.
- Never edit files in addons/ (third-party code). To change one, copy it into src/ or levels/ first.
- Don't add addons or downloads without asking.

## Patterns
- Parent must be SUCC: `get_parent() as SUCC`; if null, `push_error` and switch off this script's callbacks. Write it inline in each script; no shared helper.
- Node references in src/: reach a sibling or any other node in the same scene through a typed `@export` node variable set in the .tscn, never `get_node`/`get_node_or_null` with a name string. `$Child` for a script's own child nodes is fine. A node in another scene: a group (like `DebugOverlay.GROUP`).
- Pure logic: logic that needs no scene goes in a `RefCounted` class that takes the tick or time from its caller (like `FireTimer`, `TargetHealth`), so its tests need no scene.
- Live config: read the config Resource every tick or frame so edits apply live. Where a clamp would warn or a setter would reset state, apply the value only when it changed (a `_last_*` cache). HUD Controls apply their layout sliders (`top_offset`, `font_size`) the same way.
- Config default: `if config == null: config = XConfig.new()` at the top of `_ready`.
- Debug overlay link: a node in another scene than the DebugOverlay finds it through a `DebugOverlayLink`, and shows debug visuals only while `panel_visible()` is true.
- Hits: every cause builds a fresh `Hit` and delivers it with `HitEvents.send(target, hit)`; a receiver implements `take_hit(hit: Hit) -> void` and fills in `hit.result` and `hit.dealt`; listeners use `HitEvents.hit_resolved`, never a weapon's signal.

## Layout
- The game: project.godot, src/ code, levels/ scenes, tests/ tests, assets/, addons/ (third-party, read-only).
- Everything else is in workflow/, which Godot ignores: docs/ (design, roadmap, quality log), plans/, reviews/, state/, research/, tools/ (check, hook, review and screenshot scripts), REVIEW.md.
- workflow/state/ holds working notes for the /assets and /teach skills. They are not specs: workflow/docs/design.md and the issue's plan win.

## Naming
Every feature or bug starts as a GitHub issue. Its number, padded to 3 digits (`NNN`), plus a short kebab-case slug, names everything about it. Example: issue #12 Bhop.
- Plan: `workflow/plans/NNN-slug.md` (`workflow/plans/012-bhop.md`). Its second line is `Issue: #N`.
- Branch: `feat/NNN-slug` for features, `fix/NNN-slug` for bugs. Throwaway experiments: `spike/slug`.
- Review reports: `workflow/reviews/NNN-slug-r<round>.md` (`workflow/reviews/012-bhop-r1.md`).
- Commits: Conventional Commits, `type(scope): summary (#N)`, e.g. `feat(movement): add bhop speed cap (#12)`. Types: feat, fix, test, docs, refactor, chore. Scopes: movement, aim, ui, debug, run, tools, docs, plans, quality (quality-log commits). Work with no issue (setup, chores) leaves out `(#N)`.
- Merge to main: the merge commit message ends with `Closes #N`, so GitHub closes the issue on push.

## Review
Reviews follow `.agents/skills/review/SKILL.md` and the rules in workflow/REVIEW.md. Reports go to `workflow/reviews/NNN-slug-r<round>.md` (see Naming).
