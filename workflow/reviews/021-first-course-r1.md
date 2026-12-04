# Review: 021-first-course (#21), round 1

- Plan: workflow/plans/021-first-course.md
- Reviewed commit: 882be43f63aa0a70c22e61388b3f5b71c29668ec
- Diff reviewed: main...882be43f63aa0a70c22e61388b3f5b71c29668ec
- Reviewer: Codex (GPT-6)
- check.ps1: passed in Implement at the reviewed commit, as reported by the owner. Review independently ran Godot 4.7.2 import, typecheck and both GUT runs.

## Findings

1. **Bug** — A single jump bypasses the timed loop. `levels/course_01/course_01.tscn:199`
   - Cross the start near its right side, turn back from roughly (3, 0, −3), and jump diagonally toward the landing pad. The hull centre passes outside the start gate's 5 m half-width on the way back, so the run stays active. Land east of the finish and walk west through it.
   - I reproduced this from spawn using only movement and jump inputs. The timer recorded 376 ticks (2.93 s). With all ten targets missed, the game awarded a 22.93 s session best. That beats even the plan's 25 s clean-run target without reaching the first hurdle. The opening follows the specified coordinates, so the owner will need to choose the layout or finish-condition change. [Debug screenshot](../../.godot/proof/round1-shortcut.png)

2. **Plan mismatch** — The width slider can request a width the panel never reaches. `src/ui/run_results_panel.gd:94`
   - After finishing with ten misses at the default font size, I set `panel_width` to its supported minimum of 160. The offsets became −80 and +80, but Godot reported an actual panel width of 255 px. The penalty label's minimum width controls the container. The live-layout test checks offsets and misses the rendered size.
   - Players see a wider panel on finishes with misses when a course uses the narrow setting. Check the panel's actual size and keep the full penalty readable at supported widths.

3. **Bug** — A transparent black background configured before startup renders opaque grey. `src/ui/run_results_panel.gd:28`
   - I set `background_color` to (0, 0, 0, 0) before the panel entered the tree, then finished a run. The initial cache matched the configured colour, so the first update skipped the style assignment. The live style reported (0.6, 0.6, 0.6, 1).
   - Players see an opaque rectangle on every finish in a course saved with this setting. Apply the initial colour unconditionally before using the cache for later changes.

4. **Plan mismatch** — The clear-path test uses hypothetical target bounds. `tests/movement/test_course_01.gd:193`
   - The required overlap check reconstructs each target from expected foot positions and fixed dimensions. For example, displacing a dummy's collision shape into a lane while keeping its root at the planned feet position leaves both the target-position and clear-path assertions green. Read the instantiated collision bounds for this assertion, as the test already does for pillar positions and sizes.

## Minor, not fixing

- `src/run/session_best.gd:7` exposes a writable `best_ticks` although the plan specifies read-only access. All current gameplay callers update it through `record()`.

## Verification

- The tracked tree was clean before testing. The approved plan was committed at HEAD. I compared all four branch commits with main, including the two approved existing-test edits and the unchanged real-time test list.
- Godot import succeeded. Typecheck printed `TYPECHECK DONE checked=105 bad=0`. Fixed-FPS GUT passed 336/336 tests across 65 scripts (5,822 assertions). Real-time GUT passed 34/34 across three scripts (168 assertions). Godot also logged a Windows root certificate store error at startup. Both runs exited successfully.
- Reviewed course geometry, materials, targets, gate directions and wiring in both scenes. All three surf tests passed. Traced finish, restart, backwards crossing and respawn through the run signals, best-time calculation, timer, kills label and results panel.
- Inspected the spawn and movement-course captures. Captured the shortcut finish with player inputs. The surf view and slower finish used scripted player positioning for visual verification. The planned full-loop pace and feel playtest remains with the owner after merge. [Spawn](../../.godot/proof/course01.png) · [Surf](../../.godot/proof/round1-surf.png) · [Slower finish](../../.godot/proof/round1-second.png) · [Movement course](../../.godot/proof/movement.png)

## Verdict

fix and run round 2

## Filter result

| # | Verdict | Reason (one line) |
|---|---|---|
| 1 | keep | The gate geometry matches the plan. The start gate is 10 m wide, and the east side is open at z 0 to −4. A diagonal jump from inside the hall can therefore go back around the gate and still finish, so a player can cut the loop to a few seconds. |
| 2 | minor | The code is as described: the label minimum width overrides the offsets. It only shows below roughly 255 px, and the default of 320 px is fine. A player would only see it if the owner sets a narrow `panel_width`. |
| 3 | minor | Real: `_last_background` starts at (0,0,0,0), so that exact colour skips the first style assignment and the panel stays default grey. It needs an exactly transparent black set in the scene, so a player is unlikely to hit it. |
| 4 | drop | The plan asks only for the overlap check. The targets' positions are already asserted from the instantiated scene in `test_targets`. Displacing a collision shape inside a dummy is contrived. |

Kept: 1 of 4.
