# Hit contract
Issue: #45
Status: approved

## Behaviour
Nothing changes for the player today. This feature sets the **hit contract**: the agreement between anything that causes damage and anything that can take it. It has four parts: how a cause finds a receiver, what it passes in, what comes back, and who hears about it.

**Goal (owner):** simple, lightweight, and built for the future, not for today's two targets. New damage causes (rifle shots, grenade explosions, drowning, hazards, enemy bullets on the player) and odd health rules (shields, armour, a grenade that detonates when shot, life steal, damage items) must fit without changing the contract or any existing cause or receiver. design.md "Room to change" rule 10 asks for it: one contract, so shields can refuse or change a hit and a shot can detonate a grenade.

**Scope decided:** the hit contract only. The detachable rifle moves to the gun throw's first step (phase 3 grapple): the gun throw's open questions (what counts as a catch, can the gun be an anchor) decide its shape.

### How it works today
- `Rifle._fire` (`src/weapons/rifle.gd:122-149`) casts a ray. If the collider has `take_hit` (`has_method`), it calls `take_hit(damage())` with a bare float. It types the return as `Variant`, warns on a non-int, and emits `target_hit(collider, killed)` for DAMAGED or KILLED.
- The return type is `TargetHealth.Result { IGNORED, DAMAGED, KILLED }` (`src/targets/target_health.gd:6`), an enum owned by the health class.
- Receivers: `Dummy.take_hit(damage: float) -> TargetHealth.Result` (`src/targets/dummy.gd:62-71`), which emits its own `damaged`/`died` (RunTargets and DebugHealthLabel listen), and the test helper `HitTarget` (`tests/helpers/hit_target.gd`).
- `HitFeedback` (`src/ui/hit_feedback.gd:13`, `:28-29`) has `@export rifle: Rifle` and connects to `target_hit`. `player.tscn:100-101` sets it.
- Nothing passes where the hit landed, from which direction, what caused it, or who gets credit. Non-shot damage (explosions, drowning) has no path.

### The picture (both approaches)
Every hit from any cause is one **parcel**, a `Hit` object, delivered to a receiver. Causes only build and send parcels; receivers only open them. Neither knows the other.

```
 ANY CAUSE                 THE PARCEL (Hit)               ANY RECEIVER
 rifle shot     ─┐        damage                        ┌─ dummy
 grenade blast  ─┼─build─▶ source      (what did it)    ─▶ receives the hit ─┤  player
 drowning       ─┤        instigator  (who gets credit)                      ├─ grenade
 enemy bullet   ─┘        direction, has_point, position, normal, shape      └─ shielded target
                          ── filled in by the receiver ──
                          result  (IGNORED / DAMAGED / KILLED)
                          dealt   (damage that really counted)
                                        │
                                        ▼
                  delivered by HitEvents.send(target, hit), which then announces
                  HitEvents.hit_resolved(target, hit)
                  HUD, kill sound, stats, life steal listen here
```

How future cases fit without contract changes:

| Case | How |
|---|---|
| Grenade blast | One fresh parcel per receiver in the radius (a body with several shapes is one receiver), falloff damage, `direction` from the blast centre, `has_point` false, `source` the grenade, `instigator` the thrower. |
| Drowning, hazards | A parcel per tick to the player, `has_point` false, `instigator` null. |
| Shot detonates a grenade | The grenade's receiver ignores damage, detonates, answers KILLED. |
| Shield | Behind the receiver, it lowers the damage that reaches health; `hit.damage` stays the offered damage, `dealt` reports what health really lost. |
| Life steal | A listener on `hit_resolved`: `instigator == player`, heal by `dealt`. |
| Damage-boost item | Applied in `HitEvents.send` before delivery (instigator-owned modifiers), so no cause changes; base values are never written (rule 7). Not built now. |
| Self-damage | `instigator == target`. |
| Headshot | The rifle passes the ray's `shape` index; the receiver checks which shape was hit. |
| Separate hurtbox body (shield plate, head) | Its own `take_hit` forwards the parcel to its owner; nothing else changes. |

### Decisions (grilled, owner said yes)
1. **Parcel:** `Hit` (`RefCounted`). Fields set by the cause: `damage: float` (the offered damage; receivers never change it), `source: Object` (what hit: rifle, grenade, water), `instigator: Node` (who gets credit: player, enemy, or null), `direction: Vector3` (world-space travel direction toward the receiver; zero = unknown, set even without a contact point, like a blast), `has_point: bool`, `position` and `normal` (`Vector3`; zero when `has_point` is false), `shape: int` (the hit collision shape index from the ray; -1 = unknown). Fields set by the receiver: `result: Hit.Result` (default IGNORED), `dealt: float` (default 0; health really lost, overkill and shields removed). No damage-type enum until something reads one. Constructor `Hit.new(damage := 0.0)`. One fresh `Hit` per delivery: never reuse or keep one.
2. **One result enum:** `Hit.Result { IGNORED, DAMAGED, KILLED }`. `TargetHealth.Result` is deleted; `TargetHealth.take(damage: float, t: int)` returns `Hit.Result` and stays pure logic (it gets a number, not a `Hit`). No `BLOCKED` until shields need it.
3. **Write-back:** the receiver writes the answer into `hit.result` and `hit.dealt` and returns nothing. The parcel holds the whole story for every listener.
4. **One sender:** `HitEvents.send(target: Object, hit: Hit) -> bool` is the only way a cause delivers a hit. (On `HitEvents`, not a static `Hit.send`, so `Hit` stays pure data with no dependency on the autoload.) It finds the receiver by duck typing (approach A), delivers, then emits `hit_resolved(target, hit)`. Returns false, delivers nothing and announces nothing when the target is null or freed (`is_instance_valid`), can't take hits (a wall), or `hit` is null (null hit also `push_error`s). It is the only place that emits `hit_resolved`, so no receiver can forget. Delivery is synchronous: `take_hit`, the receiver's own signals and `hit_resolved` all happen inside the call. A receiver that removes itself inside `take_hit` uses `queue_free`, never `free`, so it is still valid for the announcement. Later, instigator-owned damage modifiers (items) go here, before delivery.
5. **One announcement:** `HitEvents` autoload (a Node, no `class_name`, registered as `HitEvents` in project.godot) with `signal hit_resolved(target: Object, hit: Hit)` and `send`. Listeners read the `Hit` and never change it. Every delivered hit is announced, IGNORED too; listeners filter. The rifle loses `target_hit` and keeps `shot_fired` (that is about the shot, not the hit; HitMarkers uses it). Fact: autoloads load under `-s` scripts (checked: `_mcp_game_helper` is a root child), so GUT tests see `HitEvents`.
6. **Hit feedback:** the X marker and sounds react to any `hit_resolved` with `hit.instigator == player` and result DAMAGED or KILLED, whatever the source (a future grenade kill plays the kill sound). `HitFeedback` swaps `@export rifle: Rifle` for `@export player: SUCC`.
7. **No layer system now** (shield → armour → health). The shield feature's first step builds it, behind the receiver. The dummy uses `TargetHealth` directly.

### Approach (owner picked A, 2026-12-05; a Codex review agreed)

**A. Front door (chosen).** A receiver is any object with a method `take_hit(hit: Hit) -> void`. `HitEvents.send` finds it by duck typing: `target.has_method("take_hit")`, then `target.call("take_hit", hit)`.
- For: smallest change (2 new small files, no scene restructuring). A new receiver is one method. Works on any body type (StaticBody dummy, RigidBody grenade, CharacterBody player). Like Source's `OnTakeDamage(CTakeDamageInfo)` and Unreal's `TakeDamage(..., FDamageEvent, ...)`: one method, one info object; those get type safety from a shared base class, which GDScript can't give across body types.
- Against: the method name is a string; a typo or wrong signature fails at run time, not at parse time. `HitEvents.send` keeps that risk in one function, and every receiver has a test that sends it a hit.
- Later: when shields arrive, a receiver's `take_hit` can hand the parcel to a shared component behind the door (B's `Damageable`) with no cause changing.

**B. Damageable component (rejected).** A typed `Damageable` child node on every receiver, owning `take_hit` and health. Rejected for now: a node per receiver even with no health (a grenade only detonates), scene changes now, and it builds the layers' home before shields need it. It stays possible later behind A's `take_hit`, with no cause changing.

## Files to touch
New:
- `src/hits/hit.gd`: `class_name Hit extends RefCounted`. Enum `Result`, the fields of decision 1, `_init(hit_damage: float = 0.0)`. Pure data: no reference to `HitEvents`. Doc comment states the contract in a few lines: who sets which field, one fresh `Hit` per delivery, nobody keeps or changes it after delivery, and `HitEvents.send` is the only delivery path.
- `src/hits/hit_events.gd`: `extends Node`, no `class_name`. `signal hit_resolved(target: Object, hit: Hit)` and `func send(target: Object, hit: Hit) -> bool` (decision 4). Nothing else.

Changed:
- `project.godot`: `[autoload]` `HitEvents="*res://src/hits/hit_events.gd"`. Commit only that change; leave the editor's unrelated warning-line reorder out of the commit. First step: add the autoload and one script that references `HitEvents`, and run check.ps1 to prove its typecheck step accepts the autoload name.
- `workflow/tools/typecheck_all.gd` (amended 2026-12-05, after the first-step gate failed): rename `func _init() -> void:` to `func _initialize() -> void:` and nothing else; update the header comment to say why. `_init` runs before autoloads are registered, so any script that names an autoload fails with "Identifier not found: HitEvents"; `_initialize()` runs after. Checked in a scratch worktree with Godot 4.7.2: with `_init`, a script calling `HitEvents.send` is BAD; with `_initialize`, it passes, a script naming an undeclared identifier is still BAD (exit 1), and all 122 project scripts pass. Prove it in the PR: check.ps1 passes, and a one-off run (not committed) on a list holding one deliberately broken script still prints `TYPECHECK BAD` and exits 1.
- `src/targets/target_health.gd`: delete `enum Result`; `take` returns `Hit.Result`.
- `src/targets/dummy.gd`: `take_hit(hit: Hit) -> void`. It calls `health.take(hit.damage, Engine.get_physics_frames())`, writes `hit.result`, and writes `hit.dealt = health.last_damage` for DAMAGED or KILLED (0 for IGNORED). Signals and hide logic unchanged. Update the class and method doc comments.
- `src/weapons/rifle.gd`: delete `target_hit` and its doc comment. In `_fire`, when the ray hit a collider: build a `Hit` (`damage = damage()`, `source = self`, `instigator = _player`, `direction = shot.direction`, `has_point = true`, `position`, `normal` and `shape` from the ray result) and call `HitEvents.send(collider, hit)` **before** `shot_fired`, as `take_hit` is today: damage, the dummy's `died` and `hit_resolved` come first, then `shot_fired`, all on the same tick. Physics priorities stay (dummy -1, rifle 0, course run 100). Delete the `Variant` result, `called` flag and non-int warning.
- `src/ui/hit_feedback.gd`: `@export player: SUCC` replaces `rifle`. In `_ready` connect `HitEvents.hit_resolved`. The handler returns unless `player != null`, `hit.instigator == player`, and `hit.result` is DAMAGED or KILLED; then the old feedback with `killed = hit.result == Hit.Result.KILLED`. Update the doc comment.
- `src/player/player.tscn`: HitFeedback `node_paths` `player`, `player = NodePath("..")`, drop `rifle`.
- `AGENTS.md` `## Patterns`: one line: "Hits: every cause builds a fresh `Hit` and delivers it with `HitEvents.send(target, hit)`; a receiver implements `take_hit(hit: Hit) -> void` and fills in `hit.result` and `hit.dealt`; listeners use `HitEvents.hit_resolved`, never a weapon's signal."
- `workflow/docs/design.md` rule 10: "Anything that can be damaged takes hits through one contract (`take_hit` with a `Hit`), from any cause, not only shots, so ..." (rest unchanged).

## Sliders
None. The contract carries values; it tunes no feel. Damage stays the rifle's `RifleConfig.dps` ÷ fire rate.

## How to test
Run `check.ps1`; it must pass. Behaviour tests (new unless noted):

`tests/unit/test_hit.gd` (no scene except plain receiver objects):
- A new `Hit` has `result` IGNORED, `dealt` 0, `has_point` false, zero `direction`, `position` and `normal`, `shape` -1, null `source` and `instigator`; `Hit.new(25.0).damage == 25.0`. (1)
- `HitEvents.send` on an object with `take_hit`: calls it once with the same `Hit` instance, then emits `hit_resolved` once with (target, hit), after the call (the receiver's write-back is visible to the listener). Returns true. (4, 5)
- `HitEvents.send` on an object without `take_hit`, on null and on a freed object: returns false, no call, no `hit_resolved`. With a null hit: also a `push_error` (`assert_push_error`). (4)
- A receiver that writes nothing: still announced, with `result` IGNORED and `dealt` 0. (3, 5)
- A receiver that calls `queue_free()` on itself inside `take_hit`: still announced, with that receiver as `target`. (4)
- A receiver that sends a second hit to another receiver inside its own `take_hit` (a future grenade blast): the inner `hit_resolved` comes before the outer one, both once. (4)

`tests/targets/test_dummy_hit_result.gd` (migrated, kind 2): four `Hit.new(25.0)` on a 100-health dummy give DAMAGED, DAMAGED, DAMAGED, KILLED in `hit.result` with `dealt` 25 each; a fifth (dead) gives IGNORED, `dealt` 0; `Hit.new(0.0)` on a live dummy gives IGNORED. New case: a 30-health dummy hit by `Hit.new(100.0)` gives KILLED, `dealt` 30 (overkill removed). (2, 3)

`tests/weapons/test_rifle_target_hit.gd` (rewritten, kind 3; same scene setup):
- Killing a 100-health dummy with Rifle1: 4 `hit_resolved`, results DAMAGED ×3 then KILLED; on each shot's tick the order is the dummy's `damaged` (and `died` on the 4th), then `hit_resolved`, then `shot_fired`. Each `Hit` has `damage` 25, `dealt` 25, `source` the rifle, `instigator` the player, `direction` equal to the shot's direction, `has_point` true, `position` equal to the shot's `hit_position`, unit `normal` facing the shooter, `shape` 0. (rifle part of 1, 4, 5)
- Plain wall and miss: `shot_fired`, no `hit_resolved`. (4)
- `HitTarget` answering IGNORED: one `hit_resolved` with result IGNORED (announced, unlike before). (5)
- `Rifle` has no `target_hit` signal (`has_signal` false). (5)
- The old non-int-return test is deleted: that check no longer exists.

`tests/ui/test_hit_feedback.gd` (unchanged): fires the real rifle in the real player scene, so it must pass as is once player.tscn sets `HitFeedback.player`. If it fails, stop and report; don't edit it.

`tests/ui/test_hit_feedback_sources.gd` (new; real player scene, hits sent with `HitEvents.send` to a dummy, no rifle shot):
- `instigator` = the player, `source` = a plain test Node, `has_point` false, killing damage: kill marker colour and `killsound_played`. (6)
- Same with DAMAGED: hit colour and `hitsound_played`. (6)
- `instigator` null, and `instigator` another Node: no marker, no sound. (6)
- A hit answered IGNORED with `instigator` the player: no marker, no sound. (6)
- `HitFeedback.player` set to null, then a killing hit with `instigator` the player: no marker, no sound, no error. (6)

Listener hygiene: tests connect to `HitEvents.hit_resolved` in `before_each` and disconnect the same callable in `after_each` (the autoload outlives each test). Tests that keep a `Hit` from a listener only read it.

Test migrations approved by the owner on 2026-12-05. Change nothing else in tests:
- Kind 1, call shape only (`x.take_hit(N)` → `x.take_hit(Hit.new(N))`, same assertions): `tests/debug/test_debug_health_label.gd` (except line 84), `tests/debug/test_debug_health_label_idle.gd`, `tests/run/test_course_run_targets.gd`, `tests/run/test_run_results.gd`, `tests/run/test_run_targets.gd`, `tests/targets/test_dummy.gd`, `tests/targets/test_run_dummy.gd`, `tests/ui/test_run_kills_label.gd`, `tests/ui/test_run_results_panel.gd`, `tests/ui/test_run_timer_label_penalty.gd`.
- Kind 2, enum name and return → write-back: `tests/unit/test_target_health.gd` (`TargetHealth.Result` → `Hit.Result` only), `tests/targets/test_dummy_hit_result.gd` (as above), `tests/debug/test_debug_health_label.gd:84` (`var hit := Hit.new(100.0)`, call, `assert_eq(hit.result, Hit.Result.KILLED)`).
- Kind 3, behaviour replaced: `tests/weapons/test_rifle_target_hit.gd` (as above), `tests/debug/test_node_refs.gd:19` (`assert_same(feedback.player, player, "HitFeedback.player")`), `tests/helpers/hit_target.gd` (`take_hit(hit: Hit) -> void`; `hits` stays `Array[float]` and records `hit.damage`, so `tests/weapons/test_rifle.gd:141` and `tests/targets/test_dummy.gd:204`, `:221` keep working unchanged; sets `hit.result = result` and `hit.dealt = hit.damage` unless IGNORED; keeps no reference to the `Hit`).

Screenshot: `workflow/tools/screenshot.ps1` on the movement course with the F3 overlay, after shooting a dummy, to show hit markers and debug health labels still work (nothing visual changes).

## Out of scope
- Detachable rifle (the gun throw's first step, phase 3).
- Shields, armour, grenades, drowning, hazards, headshots, life steal, player health: only the room for them.
- A layer system behind the receiver (the shield feature's first step).
- A damage-type enum, `BLOCKED` result, knockback force field: added when a feature reads them.
- Changes to `shot_fired`, HitMarkers, RunTargets or DebugHealthLabel (they keep listening to the dummy's own signals).
- Damage modifiers in `HitEvents.send` (the damage-item feature adds them there).
- Area-based hurtboxes: the rifle ray still hits bodies only.

Notes for later features (from the Codex review, not built here):
- Grenade: guard against recursive detonation before sending blast hits; decide shooter vs thrower kill credit, and whether destroying a grenade gives kill feedback; shape queries return 32 results by default, so a crowded blast must raise `max_results`.
- Life steal and self-damage: decide whether hitting yourself heals or gives outgoing-hit feedback (today feedback would show for `instigator == player` on the player).
