# Roadmap

The order we build things in and how much effort each part gets. Each phase has a **goal**, a **pool** of example directions, and a **gate** that must pass before the next phase starts. What the game is lives in `workflow/docs/design.md`; this file only orders it. Sizes are rough guesses.

## Principles

1. **Movement first, and most effort on it.** Everything sits on top of it (see design.md "Quality bar").
2. **Grey boxes until late.** No art, sound or menu polish until the game is fun with plain boxes.
3. **One thing at a time.** Feature → plan → build → review → you understand it (Teach chat) → next.
4. **Playable at the end of every phase.**
5. **Build on a base that feels right.** Don't add to movement or aim that feels wrong. Fix it first.

## Phases

| # | Phase | Goal | Pool (examples) | Size | Gate |
|---|-------|------|-----------------|------|------|
| 1 | **Movement base** | A player you can control, and simple momentum-keeping movement that feels good. | Player on SUCC, mouse look, debug overlay, ground movement and friction, jumping, bhop, air strafing, a settings resource, a first test course. | ~8–12 features | You play the course and the base movement feels right. Key numbers are covered by tests. |
| 2 | **Course base** | Run a timed course from start to finish, shooting targets on the way. | See "Phase 2 order" below. | ~8–10 features | First playable: you play one timed course, restart instantly, and want to play it again. |
| 3 | **Movement depth** | Add complex movement techs that give the movement a skill ceiling, **one at a time**. | The techs in design.md "Core: movement", bhop balance, or a new tech. | ~2–5 features per tech | Each tech feels right and passes its tests, alone and with the earlier ones, before the next one starts. |
| 4 | **Game shell** | Someone else can start, tune and play the game without help. | Main menu, settings menu with sliders, save/load (incl. best times), presets, course select, pause, onboarding, the customisation in design.md. | ~4–6 features | A friend plays it without you explaining anything. |
| 5 | **Content and modes** | Add **1–2 things to do** beyond single courses. | More courses, design.md "Under consideration" and arcade modes, leaderboards. | ~5–10 features per mode | Each one is fun for 5 minutes on its own. |
| 6 | **Second pass** | Go back and deepen whatever playtests say is weakest. | Items, more weapons (laser, Rifle2), more modes, user maps/models, a visual style. | Plan each one when we get there | — |
| 7 | **Release** | Ship it on Steam. | Polish (art, sound, UI), every shipped asset CC0 or properly licensed, export builds, Steam page, playtests, performance. Remove the `_mcp_game_helper` autoload. | ~6+ features | Release. |

Phases 3–6 can repeat in loops (depth → content → depth) for as long as the game gets better from it.

The quality audit in `workflow/docs/quality-log.md` runs every 10 merges (report-only; it blocks nothing).

## Keeping room to change

Every plan follows "Room to change" in design.md.

- **Phase 2:** targets, weapons, gates and the run follow rules 8–12. Nothing item-specific or stage-chain-specific gets built. The first course uses current movement only; expect to rebuild it as phase 3 techs arrive.
- **Start of phase 3:** the first tech brings `player.gd` and only the shared parts it needs. Suggested first tech: the down dash, because it is the least proven and tests contact handling (rule 4) against surfing. Try it rough in a grey box first.
- **Surface kinds** (hard and surfable) come with the first tech that needs them, probably the down dash. Wall run and surfing both depend on it. This likely means copying SUCC into `src/`, because SUCC decides what is surfable by angle alone.
- **Grapple:** the gun throw's first step makes the rifle detachable (rule 10). It was taken out of the phase 2 hit contract on purpose: the gun throw's open questions decide its shape.
- **Down dash and grapple** need the exact collision normal: use `move_and_collide`, not only `move_and_slide`.
- **Second tech:** pick one that stresses the shared parts differently (sliding or wall run), and fix the structure then, while only two techs depend on it.

## Choosing within a phase

Pick a phase's contents when it starts, in the Ideas chat, using what earlier phases taught us. Read the owner's vault note (`C:/Users/maxay/Documents/obsidian stuff/Leo-main-2026/Movement aim trainer.md`) for new ideas, and file GitHub issues only for the phase that is starting. Use these questions:
- **Does it fit the goal?** If not, put it in the backlog.
- **What does the gate need?** Pick the smallest set of features that passes it.
- **What's cheapest given what we have?** Prefer options that reuse what's built (e.g. surfing reuses air strafing).
- **What does playtesting say?** Fix the weakest part before adding a new one.

## How much effort per feature

- A feature is half a day of work with one plan file in `workflow/plans/`. If it runs over, stop and split it.
- Feel work (phases 1 and 3) gets playtest time on top: play, tune the sliders, write down what feels off, then plan a fix.
- Everything else gets "good enough". Make it work and test it, then move on.

## Next step

- **Now:** phase 2, started before the phase 1 gate. Done: #16 rifle, #17 static dummy, #18 hit feedback, #42 gates, run timer and restart, #43 targets in a run, #21 first timed course with results, #22 raw input, sensitivity and FOV, #24 PNG crosshair, #44 audit cleanup.
- **Phase 2 order:**
  1. #45 hit contract: what a shot passes to a shootable and gets back, ready for shields and grenades (plan approved: `workflow/plans/045-hit-contract.md`)
  2. #15 tuning panel, then the phase 1 gate playtest
- **Set aside (phase 2, order not decided):** #19 moving target. The first course uses static targets.
- **Deferred to phase 6:** #23 laser, #26 Rifle2 and weapon switching, #27 headshots, #25 shot sound and view model.
