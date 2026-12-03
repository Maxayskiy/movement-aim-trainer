# Roadmap
Status: approved

The order we build things in and how much effort each part gets. Each phase has a **goal**, a **pool** of example directions to pick from, and a **gate** that must pass before the next phase starts. The pools are examples, not commitments: when a phase starts, we choose its contents in the Ideas chat, and anything that fits the goal is allowed. A "feature" is half a day of work with one plan file in `workflow/plans/`. Sizes are rough guesses.

## Principles

1. **Movement first, and most effort on it.** Everything sits on top of it, and the design doc's quality bar is "a movement test course that feels right".
2. **Grey boxes until late.** No art, sound or menu polish until the game is fun with plain boxes.
3. **One thing at a time.** Feature → plan → build → review → you understand it (Teach chat) → next.
4. **Playable at the end of every phase.**
5. **Build on a base that feels right.** Don't add to movement or aim that feels wrong. Fix it first.
6. **Decide late.** Pick a phase's contents when it starts, using what we learned in the phases before.

## Phases

| # | Phase | Goal | Pool (examples) | Size | Gate |
|---|-------|------|-----------------|------|------|
| 1 | **Movement base** | A player you can control, and simple momentum-keeping movement that feels good. | Player on SUCC, mouse look, debug overlay, ground movement and friction, jumping, bhop, air strafing, a settings resource, a first test course. | ~8–12 features | You play the course and the base movement feels right. Key numbers are covered by tests. |
| 2 | **Aim base** | You can shoot while you move, and see how well you did. | Hitscan rifle and laser, target dummies (static, moving), hitsounds, basic crosshair settings, 1–2 drills, stats, raw input, sensitivity and FOV matching. | ~5–8 features | First playable: move, shoot, see your score. |
| 3 | **Movement depth** | Add complex movement techs that give the movement a skill ceiling, **one at a time**. | Down dash, sliding and slide hop, wall run, double jump, grenade jump, grapple, bhop balance, or something new. | ~2–5 features per tech | Each tech feels right and passes its tests, alone and with the earlier ones, before the next one starts. |
| 4 | **Game shell** | Someone else can start, tune and play the game without help. | Main menu, settings menu with sliders, save/load, presets, course/drill select, pause, onboarding, crosshair builder and import, hitsound import, hit marker customisation. | ~4–6 features | A friend plays it without you explaining anything. |
| 5 | **Content and modes** | Add **1–2 things to do** beyond the base drills. | An arcade mode (e.g. Exhaust), new drills, new courses, time trials, a score/leaderboard loop. | ~5–10 features per mode | Each one is fun for 5 minutes on its own. |
| 6 | **Second pass** | Go back and deepen whatever playtests say is weakest. | More movement techs, more aim drills, more modes, movement items, user maps/models, wall/floor/ceiling looks and skybox, a visual style (e.g. pixelated low-res). | Plan each one when we get there | — |
| 7 | **Release** | Ship it on Steam. | Polish (art, sound, UI), every shipped asset CC0 or properly licensed, export builds, Steam page, playtests, performance. Remove the `_mcp_game_helper` autoload. | ~6+ features | Release. |

Phases 3–6 can repeat in loops (depth → content → depth) for as long as the game gets better from it.

The quality audit in `workflow/docs/quality-log.md` runs every 10 merges (report-only; it blocks nothing).

## Keeping room to change

Every plan follows "Room to change" in `workflow/docs/design.md`.

- **Phase 2:** targets and weapons follow rules 8–12. Nothing course-specific or item-specific gets built.
- **Start of phase 3:** the first tech brings `player.gd` and only the shared parts it needs. Suggested first tech: the down dash, because it is the least proven and tests contact handling (rule 4) against surfing. Try it rough in a grey box first; if it fights SUCC, decide then whether to copy SUCC into `src/`.
- **Surface kinds** (hard and surfable, see design.md) come with the first tech that needs them, probably the down dash. Wall run and surfing both depend on it. This likely means copying SUCC into `src/`, because SUCC decides what is surfable by angle alone.
- **Grapple** is built in four playable steps (one arm, tension limit and line-of-sight break, second arm, gun throw). The gun throw needs the rifle to be detachable first (rule 10).
- **Down dash and grapple** need the exact collision normal: use `move_and_collide`, not only `move_and_slide`.
- **Second tech:** pick one that stresses the shared parts differently (sliding or wall run), and fix the structure then, while only two techs depend on it.
- **Before planning phases 4 and 5:** decide the direction (courses or aim trainer), because it changes the menus, the stats and the modes. Items wait until the basic game is fun without them.

## Choosing within a phase

When a phase starts, pick its contents in the Ideas chat. Read the owner's vault note (`C:/Users/maxay/Documents/obsidian stuff/Leo-main-2026/Movement aim trainer.md`) for new ideas, and file GitHub issues only for the phase that is starting. Use these questions:
- **Does it fit the goal?** If not, put it in the backlog.
- **What does the gate need?** Pick the smallest set of features that passes it.
- **What's cheapest given what we have?** Prefer options that reuse what's built (e.g. surfing reuses air strafing).
- **What does playtesting say?** Fix the weakest part before adding a new one.

## How much effort per feature

- Each feature gets half a day. If it runs over, stop and split it.
- Feel work (phases 1 and 3) gets playtest time on top: play, tune the sliders, write down what feels off, then plan a fix.
- Everything else gets "good enough". Make it work and test it, then move on.

## Next step

- **Now:** phase 2 (aim base), started 2026-11-26 before the phase 1 gate (owner's call). Done: #16 rifle, #17 static dummy, #18 hit feedback.
- **Proposed phase 2 order** (not confirmed): #20 aim stats and score, #19 moving dummy, #21 first aim drill (gate), #22 raw input, sensitivity and FOV, #23 laser, #24 crosshair settings.
- **Owed:** #15 tuning panel, then the phase 1 gate playtest.
