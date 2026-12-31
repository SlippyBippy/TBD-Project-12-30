# OVERHEAD: the brief

The owner's requirements, lightly reformatted. This is the source of truth for scope. Changes to it come from the owner only.

**Roles.** The developer (Claude) writes all code, builds all scenes, sources all assets and tests the work. The owner handles logins, playtests at milestones and gives feedback. The developer makes every other decision and records important ones in `DECISIONS.md`.

## 1. The game
First-person sci-fi horde shooter for Windows. A lone soldier drops onto hostile planets to fight massive alien swarms, supported by a worn-out warship in low orbit. Gritty, dark, grounded. No jokes, no satire.

Loop: choose a mission > pack the drop hold > fight > extract > spend earnings > take on something harder.

Pillars, higher wins in a conflict:
1. Shooting feels heavy and satisfying.
2. The swarm feels overwhelming but readable.
3. The ship is a real thing with limits, not a menu of cooldowns.
4. Every run carries real risk.

Originality: inspired by co-op horde shooters in general. Do not copy names, factions, designs, interface, music or mechanics from Helldivers or any other game. No button-sequence codes, no thrown call-in beacons, no satirical propaganda tone.

## 2. The ship (signature system)
- **Orbital passes.** The ship can only help while overhead. Starting values: about 75 s overhead, 120 s away. Visible crossing the sky. A wrist display shows time to the next pass and direction of travel.
- **Drop hold.** Packed before a mission, with a weight limit. Everything called in comes from that stock. When it is gone, it is gone.
- **Laser designator.** Hold a laser on a target until lock (about 2.5 s). Breaking line of sight or being knocked down cancels. Requests use a simple radial menu.
- **Fire along the path.** Barrages land in a line following the ship's direction of travel. Preview the lane on the ground while designating.
- **Physical drops.** Crates fall from the sky, crush what they hit, and make noise that attracts aliens.
- **Recovery.** Weapons and equipment stay on the field. Gear brought to extraction is kept.
- **Spore cannons.** On some maps these block ship support until destroyed.

| Type | Items |
|---|---|
| Bombardment | Walking barrage, bunker-buster, airburst (anti-flyer) |
| Weapons | Autocannon, flamethrower, railgun |
| Equipment | Carried turret, barricade, floodlight, ammo crate, powered exosuit |

## 3. Combat
Player: walk, sprint, crouch, slide, mantle, melee, grenade. Armor absorbs damage before health. Healing uses limited injectors.

Standard weapons (5): assault rifle, shotgun, marksman rifle, light machine gun, sidearm. With the three drop weapons, eight. Each needs its own recoil pattern, reload, sound and hit reaction.

| Enemy | Role | Counter |
|---|---|---|
| Runner | Fast, weak, large numbers | Area damage |
| Spitter | Ranged acid, denies cover | Marksman rifle |
| Charger | Armored front, weak rear | Dodge, railgun |
| Flyer | Attacks from above | Airburst, machine gun |
| Burrower | Emerges behind the player | Ground tremor warning |
| Brute | Heavy, smashes barricades | Focus fire, bunker-buster |
| Hive Queen | Boss, three phases | Uses every ship system |

Every enemy must be recognizable by silhouette and by sound.

**Swarm director:** cycles build-up, peak and short breather; reacts to player health, ammo, noise and mission progress. Never spawns enemies in view or within a fair minimum distance. **Swarm size:** 150 to 300 active enemies on screen.

## 4. Missions
| Mission | Objective | Length |
|---|---|---|
| Hold the Line | Defend a base through escalating waves | 10 min |
| Activate and Extract | Objectives across an open map, then survive until pickup | 20 min |
| Nest Purge | Destroy hives that keep spawning enemies | 15 min |
| Convoy | Protect moving vehicles along a route | 15 min |
| Blackout | Survive at night with limited light and power | 10 min |
| Hive Queen | Assault the central hive and kill the queen | 25-30 min |

At least three distinct environments. Three difficulty levels per mission, with some randomized objective and spawn placement.

## 5. Progression
- Money from objectives, kills and recovered gear.
- Dying loses everything earned or carried on that run, including gear brought in. Purchased permanent upgrades are always kept.
- A basic loadout is always free, so the player can never get stuck.
- Soldier upgrades: armor, injectors, stamina, weapon mods.
- Ship upgrades: longer passes, bigger hold, faster lock-on, new munitions and equipment.
- Upgrades should change how the player plays, not only raise numbers.
- Autosave between missions. Quitting mid-mission is a loss; a crash is not: restore the pre-mission state.

## 6. Technical requirements
- Latest stable Godot 4, Forward+, exact version pinned in the README. Typed GDScript by default; move swarm code to something faster only if profiling shows the need.
- 60 FPS at 1080p on an RTX 3060 with 200 active enemies, never below 45 FPS at 300. Graphics presets.
- Do not give every enemy a full physics body, navigation agent and skeleton. Benchmark before committing to an approach.
- Data-driven: enemies, factions, weapons, drops, missions and upgrades live in resource files. A second faction, rogue machines, comes later and must not need core code changes. Do not build it now.
- Multiplayer-ready, not multiplayer: keep input, simulation and presentation separate, route actions through commands, never assume one player. No networking code now.
- Settings: key rebinding, mouse sensitivity, field of view, volume, screen shake, colorblind-safe markers, subtitles.
- Debug: overlay for frame time, enemy count and director state; commands to spawn enemies, force a ship pass and skip objectives.

## 7. Art and sound
- Free assets allowed. Prefer CC0; CC-BY with credit. Never unclear, non-commercial or ripped assets. Record each in `CREDITS.md` with source, author, license and link.
- Unify mismatched assets with shared materials, palette, lighting, fog and post-processing.
- Most effort goes to weapon feel, lighting, particles, impacts and layered sound.
- Large files in Git LFS.

## 8. Where the work happens
Starts in a cloud session, moves to the owner's Windows PC (RTX 3060 class or better).
- **Cloud:** systems, data, tests, scenes. Godot headless. If a site is blocked, do not work around it: use a named placeholder, list it in `PC_TODO.md`, carry on. Never claim visuals, feel or graphics performance are verified from a headless run.
- **PC:** replace placeholders, run the real game, screenshots, frame rate, polish.

## 9. Milestones
Stop after each, commit, and report: what works, what does not, how to run it, three to five things to test. Wait for feedback.
1. **Swarm proof (cloud).** Setup, tests, grey-box arena, basic movement, one gun, runners, swarm benchmark; choose the approach from results.
2. **Core fun (move to PC).** Confirm frame rate on hardware. One gun, three enemy types and the director feel great. Do not continue until the owner says the shooting is fun.
3. **The ship.** Passes, drop hold, designator, bombardment, drops, recovery.
4. **Vertical slice.** Hold the Line at final quality with real art, sound, menus, earnings and upgrades.
5. **Full content.** All weapons, enemies, missions, upgrades.
6. **Boss and balance.** Hive Queen, difficulty levels, economy.
7. **Release.** Polish, fixes, performance, exported Windows build that runs without Godot.

## 10. How to work
- Small commits; `main` always runs. Automated tests for damage, economy, saving, orbital timing, hold weight and director logic.
- After each feature, run the game or tests and fix errors before moving on.
- Be honest: say what is untested, faked or weak.
- Cut content before quality, and say what was cut.
