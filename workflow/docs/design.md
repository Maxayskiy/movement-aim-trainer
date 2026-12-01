# Movement Aim Trainer — design

How to read this: nothing about movement is final until it has been played. **Wanted** gets built and judged by feel. **Under consideration** is not decided and not built. **Room to change** is what the code must keep possible either way.

## Pitch
A first-person **customizable movement aim trainer**. Fast Source-style movement plus aiming practice, where players tune the movement themselves. A change of direction towards courses is under consideration (below).

## Engine
Godot 4.7.2+, typed GDScript. Movement is built on the SUCC addon (github.com/bearlikelion/SUCC, MIT): extend it from `src/`. If extending gets awkward, copy its script into `src/` (keep the MIT notice). No rewrite.

## Core: movement (wanted)
Source-style movement that keeps momentum, in the spirit of Titanfall 2. Don't overload it. Get techs working first; balance, cooldowns and charges come later.
- Run and jump
- Source-style air strafing and bunny hopping (bhop balance is open)
- Timed hops, not frame perfect: bhop, slide hop (like Deadlock) and a hop off a wall run that gives extra speed
- Sliding
- Wall running
- Double jump
- Surfing (SUCC surf, switched on). During the down dash window, and maybe shortly after, a surf ramp is bounced off like any surface, then surfs again
- Down dash: keeps all forward momentum while dashing down. Hitting a surface inside the window bounces by surface angle: flat floor fully inelastic, a ramp of about 45–75° fully elastic, a spectrum between (numbers to be tuned)
- Grenade jumps: pull the pin, it explodes after 3 s, can be cooked, can explode in your hand
- Grapple that keeps momentum and retracts on a button press (open: rope swing, or stick into a surface and pull; core tech or item)

Rocket jumps are replaced by grenade jumps.

**Players can tune it.** Every value that affects feel is exposed as a setting (sliders), not hard-coded. Examples: gravity, movement speed, slide friction, grenade blast radius and strength.

## Core: aim
Targets and aim drills played while moving. Raw mouse input, hitscan weapons with infinite range and no damage falloff: Rifle1 (4 shots per second default, slider, hold to fire), Rifle2 (10 shots per second default, tap only) and a laser. Rifle damage per shot = DPS ÷ fire rate, so DPS stays the same when the fire rate changes. Stats, sensitivity and FOV matching to other games.

## Core: customisation
Beyond movement sliders, players can change:
- Enemy dummies: size, movement speed, gravity
- Crosshair: a builder, or import your own
- Hitsounds and killsounds
- Wall, floor and ceiling looks: texture, colour, roughness, transparency, emission
- Skybox

## Under consideration (not decided)
- **Courses as the main game** instead of aim drills, like Titanfall 2's Gauntlet or VHOLUME: go as fast as possible while shooting. Open: do targets give points or gate completion? What does a miss cost?
- **Target types:** moving, shielded, shooting back (you dodge).
- **Items,** like Deadlock Street Brawl: pick from a choice after a level, better choices for a better clear. Roguelike-like, but less random somehow. Items should add or build something new, not only change numbers (example: an extra forward dash). They could be anything: guns, movement techs, movement boosts.
- **Stitched or procedural courses,** after the basic game works.
- **Tuning against comparable times:** if courses have records, what may players tune?

## Room to change (code requirements)
So that a later decision doesn't break the base. Build only what the current feature needs; these say what it must not rule out.

**Player and techs**
1. SUCC stays the base. One player script (`player.gd`, extends SUCC) owns the order things happen in each tick. Each tech is its own file in `src/player/techs/`.
2. Any tech can be added, removed or switched off, also during play (items may grant them, even a second kind of dash). The rest keeps working.
3. Techs don't reach into each other. Which tech controls movement, and which can run alongside it (grapple while surfing), is decided in one place.
4. Contacts are handled in one place. Every tech can get the velocity from before the impact and the surface normal. Floor, surf ramp, wall and bounce are decided there, and a tech can change the answer for a while (the down dash window).
5. Timed hops share one timing helper, counted in ticks. Each tech sets its own window and bonus.
6. No tech assumes unlimited or single use. "Can I use this?", spending and refilling are separate steps, so charges and cooldowns can be added later.

**Values and events**

7. Read tuning values when they are used; don't keep copies. Never write a temporary change (item, surface, effect) into the saved base value, so changes can stack and be undone.
8. Announce what happens with signals (landed, hopped, tech used, target hit or killed) with enough detail to ask things like "was the player airborne?". HUD, sound, stats and any future items listen; techs don't know who does.
9. A restart puts everything back: velocity, tech states, timers, charges, grenades, targets.

**Weapons, targets and levels**

10. A weapon can be swapped or added. Anything shootable takes hits through one contract (`take_hit`), so shields can refuse or change a hit. Nothing blocks the player taking damage later.
11. A level is geometry and targets. Timer, score, win rules and restart points live outside it, so drills, courses and modes reuse levels.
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
One finished piece first: a movement test course that feels right before anything else is built.
