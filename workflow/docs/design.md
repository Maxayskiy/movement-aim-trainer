# Movement Aim Trainer — design

Nothing about movement is final until it has been played. **Under consideration** is not decided and not built. **Room to change** is what the code must keep possible either way.

## Pitch
A first-person **movement course game**, like Titanfall 2's Gauntlet: run short timed courses as fast as you can while shooting targets on the way. Fast Source-style movement.

## Engine
Godot 4.7.2+, typed GDScript. Offline single-player, no networking. Movement is built on the SUCC addon (github.com/bearlikelion/SUCC, MIT): extend it from `src/`. If extending gets awkward, copy its script into `src/` (keep the MIT notice). No rewrite.

## Core: movement
Source-style movement that keeps momentum. Get techs working first; balance, cooldowns and charges come later. Few techs, each polished and working with the others, beats many.
- Run and jump
- Source-style air strafing and bunny hopping (bhop balance is open)
- Timed hops, not frame perfect: bhop, slide hop (like Deadlock) and a hop off a wall run that gives extra speed
- Sliding
- Wall running
- Double jump
- Surfing (SUCC surf, switched on), on surfable surfaces only (see Surfaces)
- Down dash: keeps all forward momentum while dashing down. Hitting a hard surface inside the window bounces by surface angle: flat floor fully inelastic, a ramp of about 45–75° fully elastic, a spectrum between (numbers to be tuned). Surfable surfaces don't bounce: you surf on them as usual.
- Grenade jumps: pull the pin, it explodes after 3 s, can be cooked, can explode in your hand. **Shooting a grenade detonates it at once**
- Two-arm grapple (see Grapple)

Every value that affects feel is a named tuning value, not hard-coded: gravity, movement speed, slide friction, grenade blast radius and strength, and so on. Devs change these live in a dev-only tuning panel (debug builds only), and upgrades may change them (see Items). Players get no sliders for them, so run times compare.

### Surfaces
Every surface is one of two kinds, set on the level piece and shown by its look:
- **Hard:** you can stand, walk, bhop, slide, wall run and wall jump on it. You never slide off it by surfing.
- **Surfable:** you can only slide along it (surf). You can't stand on it, wall run on it or wall jump from it, at any angle.

This replaces SUCC's rule that the angle alone decides what is surfable. Open: can the grapple attach to a surfable surface?

### Grapple
- Both arms have one, with limited range. The gun is in the right hand, so the left arm is the usual one.
- **Pull:** retracting pulls you towards the anchor, then the grapple lets go. The result is a boost of speed.
- **Turning:** you can hold on to turn around a pole. The cable is rigid. Tension grows with speed squared ÷ turn radius, and above a limit the grapple detaches, so fast tight turns pull free (limit and a maximum hold time are sliders). No other speed loss is planned.
- **Cable and walls:** the cable doesn't collide with geometry. If something blocks the line to the anchor, the grapple detaches. Wrapping around corners is not planned.
- **Gun throw:** throw the gun forward (strength set by holding), use both arms for a stronger pull, then catch the gun in the air. If you miss it, it returns after a few seconds (tunable) and you can't shoot meanwhile. Open: what counts as a catch, and whether the thrown gun can be an anchor.
- Build order: one arm, then the tension limit and line-of-sight break, then the second arm, then the gun throw. Each step must be playable on its own.

## Core: courses
- **Start gate:** an invisible gate (shown with the F3 debug overlay). Crossing it starts a run: the timer starts and the course's targets spawn. Crossing it again restarts the run.
- **Finish line:** crossing it ends the run, stops the timer and despawns the targets. You may finish with targets left.
- **Penalty:** each target not killed adds time, 2 s by default (a slider). A target hit but not killed counts as not killed.
- **During a run** a killed target stays dead. Restarting (R) or falling off resets the run and its targets.
- **Targets:** stationary or moving.
- **Results:** raw time + penalty = final time, plus the best time this session. Saving best times to disk comes with save/load.
- **HUD:** running timer and targets left. The penalty is added at the finish.
- **Precision:** the timer counts physics ticks, so runs compare exactly. A gate checks whether the player's path between two ticks crosses it, so high speed can't skip it.

## Core: aim
Raw mouse input, hitscan weapons with infinite range and no damage falloff: Rifle1 (4 shots per second default, slider, hold to fire), Rifle2 (10 shots per second default, tap only) and a laser. Rifle damage per shot = DPS ÷ fire rate, so DPS stays the same when the fire rate changes. Sensitivity works like TF2: one sensitivity value × 0.022° per mouse count, so a TF2 or CS sensitivity carries over unchanged. FOV is one value plus its type (horizontal at 4:3 like TF2 and Apex, horizontal at 16:9, or vertical), default 110 horizontal at 4:3.

## Core: customisation
Players can change aim settings (see Core: aim) and looks, never gameplay or feel values. Target size, speed and gravity are set per level or by devs, not by players. Players can change:
- Crosshair: a builder, or import your own
- Hitsounds and killsounds
- Wall, floor and ceiling looks: texture, colour, roughness, transparency, emission
- Skybox

## Under consideration (not decided)
- **More target types:** shielded, shooting back (you dodge).
- **Targets that change the course:** killing one opens a door or breaks a wall.
- **Stage chains:** several courses in a row (like VHOLUME), with items between stages. Likely shows each stage's time and a running total (10 s + 5 s + 5 s = 20 s).
- **Items,** like Deadlock Street Brawl: pick from a choice after a stage, better choices for a better clear. An item can add something new (an extra forward dash) or change a number (+1 m/s max speed, gravity +20% or −20%), applied on top of the base values (rule 7).
- **Procedural courses,** after the basic game works.

## Room to change (code requirements)
Build only what the current feature needs; these say what it must not rule out.

**Player and techs**
1. SUCC stays the base. One player script (`player.gd`, extends SUCC) will own the order things happen in each tick. Each tech is its own file in `src/player/techs/`.
2. Any tech can be added, removed or switched off, also during play (items may grant them, even a second kind of dash). The rest keeps working.
3. Techs don't reach into each other. Which tech controls movement, and which can run alongside it (grapple while surfing), is decided in one place.
4. Contacts are handled in one place. Every tech can get the velocity from before the impact and the surface normal. Surface kind (hard or surfable), floor, surf ramp, wall and bounce are decided there, and a tech can change the answer for a while (the down dash window).
5. Timed hops share one timing helper, counted in ticks. Each tech sets its own window and bonus.
6. No tech assumes unlimited or single use. "Can I use this?", spending and refilling are separate steps, so charges and cooldowns can be added later.

**Values and events**

7. Read tuning values when they are used; don't keep copies. Never write a temporary change (item, surface, effect) into the saved base value, so changes can stack and be undone.
8. Announce what happens with signals (landed, hopped, tech used, target hit or killed) with enough detail to ask things like "was the player airborne?". HUD, sound, stats and any future items listen; techs don't know who does.
9. A restart puts everything back: velocity, tech states, timers, charges, grenades, targets.

**Weapons, targets and levels**

10. A weapon can be swapped, added, or missing for a while (the thrown gun). Anything that can be damaged takes hits through one contract (`take_hit` with a `Hit`), from any cause, not only shots, so shields can refuse or change a hit, and grenades can be detonated by a shot. Nothing blocks the player taking damage later.
11. A level is geometry, targets and gates. The run (timer, penalty, results, restart) lives outside it, so courses, stage chains and modes reuse levels. A run result is plain data, so a stage chain can add results up.
12. Level pieces work wherever they are placed (no fixed world positions), so they could be stitched together later. Any randomness takes a seed.

**Proof**

13. Each tech has number tests, including its meetings with other techs. Collisions are tested at high speed (seams, corners, thin walls).

If an idea can't fit these rules, say so and change this list on purpose; don't work around it.

## Planned extras
- **Arcade modes**, for example **Exhaust**: dodge bullets, hit enemies, life steal, endless chasing enemies.
- Players load **their own models and maps**.
- Maybe: a pixelated low-res look.
- Eventually: a **Steam release**.

## Quality bar
A movement test course that feels right is the first finished piece. The roadmap's phase 1 gate checks it.
