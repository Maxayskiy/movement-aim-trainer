# Proof screenshots, notifications and a faster review filter
Issue: #37
Status: merged (a8ac587, 2026-12-01); review r1 2 findings, both rated minor by the filter, no round 2

Plan 028 changes 3, 5 and 9 (`workflow/plans/028-agent-efficiency.md`), plus automatic worktree removal after a merge (added 2026-12-01, follow-up to #35 and #36). Tooling only, about half a day. The Implement chat runs in a worktree session, so its own proof run is the worktree test.

## Behaviour

### Change 3: `workflow/tools/screenshot.ps1`
Today proof screenshots go through godot-ai `editor_screenshot`, which needs the open editor; in a worktree, CLAUDE.md says to ask the owner to open the worktree in the editor and wait (#35, W8). The script replaces that.

1. `powershell -NoProfile -ExecutionPolicy Bypass -File workflow/tools/screenshot.ps1` starts a windowed Godot (not headless: headless renders nothing) on the project's main scene, with the window at 1920×1080 and audio off (`--audio-driver Dummy`). It waits 128 physics frames (1 s at 128 Hz: the player has landed, and the overlay's 0.25 s perf numbers have refreshed), saves the root viewport to a PNG, and quits. It prints `SCREENSHOT SAVED <absolute path>` and exits 0.
2. Parameters, each with a default: `-Scene` (res:// path; default = `run/main_scene` from project.godot), `-Frames` (physics frames to wait; default 128), `-Out` (PNG path; default `.godot/proof/<scene file name>.png`, which `.gitignore` already covers), `-TimeoutSec` (default 60).
3. The debug overlay is on in the PNG: before the scene enters the tree, the helper sets `start_visible = true` on every `DebugOverlay` in it, and prints how many it found. A scene with none (0 found) is still captured.
4. It runs the checkout the script lives in: `--path` is the repo root above `$PSScriptRoot`, never a fixed folder. The helper prints `SCREENSHOT PROJECT <globalized res:// path>`, so the log shows which checkout ran. If that checkout has no `.godot/imported/`, the script first runs `--headless --import` (as check.ps1 does).
5. Hang guard: Godot gets `--quit-after <n>` as a backstop, with `n` well above the wait (one named variable with a comment). The script also kills Godot if it is still running after `-TimeoutSec` seconds, prints `SCREENSHOT FAILED: Godot still running after <s> s, killed`, and exits 1.
6. Any other failure exits 1 with `SCREENSHOT FAILED: <reason>` and the last 20 lines of Godot's output: the scene doesn't load, Godot exits without the `SCREENSHOT SAVED` line, or the PNG is missing or empty. The script deletes an old PNG at `-Out` before it starts Godot, so a stale file never passes.
7. Helper location (028 open question 2): `workflow/tools/screenshot.gd`, a `SceneTree` script run with `-s <absolute path>`. Reason: `workflow/tools/typecheck_all.gd` already works this way (check.ps1:132-134); the helper needs no `class_name`, and putting it in `tests/helpers/` would mix a tool into the test tree that check.ps1 globs.
8. CLAUDE.md "Claude Code only": proof screenshots use screenshot.ps1 (command shown there); godot-ai stays for interactive editor work. The W8 line (ask the owner to open the worktree in the editor, and wait) is removed. `/implement` step 4 says the same: screenshot.ps1 with the debug overlay on, then show the PNG.

### Change 5: notifications (owner step, no repo change)
9. The owner turns on the app setting "Draw attention on notifications" (taskbar flash). The Implement chat only reminds the owner in its hand-back; it changes no setting.

### Change 9: review-filter on a faster model
10. `.claude/agents/review-filter.md` gets `model: sonnet` in its front matter, kept only if the comparison under "How to test" passes. Otherwise the line is not committed, and the hand-back says why.

### Worktree removal after merge (no owner OK)
Today /implement Merge step 7 tells the owner to archive the session so the app removes the worktree. Archiving doesn't remove it: `.claude/worktrees/worktree-fixes-e5f744` from #36 is still there.

11. /implement Merge, after the branch deletes (steps 5 and 6): the chat removes its own worktree without asking, only if both hold:
    - it is clean: `git -C <worktree> status --porcelain` is empty (ignored files such as `.godot/` don't count);
    - its HEAD is merged into main: `git -C <main> merge-base --is-ancestor <worktree HEAD> main` exits 0.
    Then `git -C <main> worktree remove <worktree path>`, then `git -C <main> worktree prune`. If either check fails, stop and tell the owner what is dirty or unmerged. Never `--force`.
12. If Windows refuses the removal because a process still has the folder open (the session's own shell, or a Godot editor on the worktree), the chat reports the error and goes on to the next step. It doesn't retry with `--force`. The /ideas fallback (13) removes it later.
13. /ideas start-up: for each worktree under `.claude/worktrees/`, it removes the clean ones whose HEAD is merged into main (same two checks and commands as 11) without asking, and reports each one removed in one line. It asks only about worktrees that are dirty or unmerged, as today. A refusal from Windows is reported, not retried. The `claude/*` branch part of start-up stays as it is.
14. Merge step 7 text is corrected: archiving the session doesn't remove the worktree; step 11 does. The chat still tells the owner to archive the session (it closes the chat in the app), and says whether the worktree was removed.

## Files to touch
- New `workflow/tools/screenshot.ps1`.
- New `workflow/tools/screenshot.gd` (SceneTree helper: load, force overlay on, wait, save, quit).
- `CLAUDE.md`: the two "Claude Code only" lines (behaviour 8).
- `.claude/skills/implement/SKILL.md`: step 4 (behaviour 8).
- `.claude/agents/review-filter.md`: `model:` line (behaviour 10).
- `.claude/skills/implement/SKILL.md`: Merge, new removal step after step 6 and corrected step 7 (behaviours 11, 12, 14).
- `.claude/skills/ideas/SKILL.md`: "Start of every session" (behaviour 13).

No changes to AGENTS.md (028 decision 7), check.ps1, addons/ or game code.

## Sliders
None: no gameplay feel values. The script's defaults (`-Frames` 128, `-TimeoutSec` 60, 1920×1080, the `--quit-after` margin) are named parameters or variables, not inline numbers.

## How to test
check.ps1 passes after every step (no game code changes, so it should stay green). Run gdformat and gdlint on `screenshot.gd` by hand once and show the output (check.ps1 doesn't cover `workflow/tools/`).

screenshot.ps1, all from the Implement worktree:
- **Capture (1, 3, 4):** run with no arguments. Expect exit 0, `SCREENSHOT PROJECT` showing the worktree path (not the main folder), overlay count 1, and a 1920×1080 PNG. Open the PNG: the course, the speedometer and the F3 panel are visible. This PNG is the plan's proof.
- **Parameters (2):** `-Scene res://levels/movement_course/movement_course.tscn -Frames 256 -Out <scratchpad>\course.png`. Expect the PNG at that path.
- **Fresh import (4):** rename the worktree's `.godot/` to `.godot.bak`, run, expect the import step in the log and a PNG; then delete the new `.godot/` and rename `.godot.bak` back.
- **Timeout (5):** `-Frames 1000000 -TimeoutSec 10`. Expect `SCREENSHOT FAILED: ... killed` after about 10 s, exit 1, no Godot process left (`Get-Process Godot*`), no PNG.
- **Backstop (5):** run Godot by hand on the main scene with `--quit-after 300` and no helper. Expect it to exit on its own within 10 s (shows the flag works in 4.7.2).
- **Bad scene and stale PNG (6):** after a good capture, run `-Scene res://nope.tscn` with the same `-Out`. Expect exit 1, the reason and Godot's last lines, and the old PNG gone.

review-filter (10), before editing the file:
- Make a temporary detached worktree at `2573839` (the #16 build commit that review r1 read): `git worktree add --detach <scratchpad>\filter-016 2573839`. Copy `workflow/reviews/016-hitscan-rifle-r1.md` there without its "Filter result" section (6 findings; the recorded result keeps 3 and 4).
- Run the review-filter subagent on that copy twice, with the Agent tool's model set to `opus` (baseline) and then `sonnet`. Show both tables next to the recorded one, plus each run's time.
- **Keep** `model: sonnet` if its verdicts match the baseline on all 6 findings and each reason cites the right code. Any keep that becomes drop or minor, or a wrong citation, means **undo**: don't add the line. Report the times either way.
- Remove the temporary worktree (`git worktree remove`).

Worktree removal (11–14):
- **Checks, before merge:** in a scratch repo (`git init` in the scratchpad, one commit, a worktree), show the two checks from 11 refuse a worktree with an untracked file and one with an unmerged commit, and accept a clean merged one, which `worktree remove` then removes. Show the output.
- **Real run:** this plan's own merge. Expect the removal step to run, or Windows' refusal to be reported and the merge steps to go on.
- **Result:** after this plan's merge, `git worktree list` shows only the main folder. If Windows refused in the step before, the next /ideas start-up removes it, and the list is checked again then. The #36 leftover `worktree-fixes-e5f744` (clean, at `5db67b3`, which is in main) must be gone by then too: the owner's OK before, or the new /ideas start-up.

Owner steps (not Implement):
- Turn on "Draw attention on notifications" (change 5). Test: the next stop flashes the taskbar.
- After merge, Ideas updates plan 028's status line and closes its open question 2.

## Out of scope
- Camera position, yaw or scripted input for screenshots; videos or several frames per run. File as a follow-up if a proof needs them.
- Linting or typechecking `workflow/tools/*.gd` in check.ps1.
- Removing godot-ai, or changing AGENTS.md (028 decision 7).
- Trying Haiku, or moving any other agent or skill to another model.
- A notification hook (028 change 5: the app setting is enough).
- 028 change 7 (parallel sections) and open question 1.
- Removing worktrees outside `.claude/worktrees/`, `--force` removal of any kind, and changes to how `claude/*` branches are deleted.
