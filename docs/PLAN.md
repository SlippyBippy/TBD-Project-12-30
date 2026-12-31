# Plan

Requirements are in [BRIEF.md](BRIEF.md). Choices and their reasons are in [DECISIONS.md](DECISIONS.md).

## Architecture
Dependencies point downward only: view and input know about the simulation, never the reverse.

| Layer | Folder | Job |
|---|---|---|
| Input | `game/input/` | Turns devices (or bots) into `PlayerCommand` objects |
| Simulation | `game/sim/` | Fixed 60 Hz tick. Consumes commands, owns all state, emits events. Seeded RNG. No cameras, UI or audio |
| Presentation | `game/view/` | Reads state and events, draws, plays effects. Never changes state |
| Data | `game/data/` classes, `data/` files | Typed resources for weapons, enemies, factions |

- Players live in a collection keyed by id. Nothing assumes there is only one.
- The simulation never names a specific enemy, weapon or faction. A new faction is new data.
- The swarm is packed arrays, a flow field and a spatial hash behind one class, so its hot loop can be replaced without touching callers.

## Main risks
| Risk | Response |
|---|---|
| GDScript too slow for 300 enemies | Benchmark first; hot loop behind one interface |
| GPU cost unknown until the PC | Rendered benchmark ready for the first PC session |
| Flow-field enemies clip walls or bunch up | Separation, wall push-out, stuck-enemy test |
| Shooting feel cannot be judged in the cloud | All tuning in resource files; no claims before a playtest |
| Physics movement is not deterministic across machines | Accepted. Future networking should be host-authoritative, not lockstep |
| Scope: 6 missions, 7 enemies, 8 weapons | Vertical slice sets the bar; cut content before quality |

## Tasks
### 1. Swarm proof
- [x] Documents, project setup, test runner
- [x] Simulation core: commands, tick, events, damage
- [x] Grey-box arena and walkability grid
- [x] Player: walk, sprint, crouch, jump, look
- [x] Assault rifle with recoil, reload, placeholder effects
- [x] Runners and a simple fair spawner
- [x] Debug overlay and commands
- [x] Swarm benchmark and decision

### 2. Core fun (PC)
- [ ] Measure FPS on real hardware at 200 and 300 enemies
- [ ] Slide, mantle, melee, grenade, injectors
- [ ] Rifle feel: recoil, sound layers, impacts, hit reactions
- [ ] Runner, spitter, charger with distinct silhouettes and sounds
- [ ] Swarm director with tests

### 3. The ship
- [ ] Orbit clock, wrist display, visible ship
- [ ] Drop hold and weight limit
- [ ] Designator, radial menu, lane preview
- [ ] Bombardment, physical drops, noise, recovery, spore cannons

### 4. Vertical slice: Hold the Line
- [ ] Real art, sound, lighting and one finished environment
- [ ] Menus, settings, economy, upgrades
- [ ] Saving with crash recovery

### 5. Full content
- [ ] Remaining weapons, enemies, equipment, missions, upgrades; three environments

### 6. Boss and balance
- [ ] Hive Queen, difficulty levels, economy tuning

### 7. Release
- [ ] Polish, fixes, performance pass, graphics presets, Windows export
