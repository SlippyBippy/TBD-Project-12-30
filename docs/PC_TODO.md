# To do on the PC

## Measure first
- [ ] Run F9 on the target card at 1080p. Goal: 60 FPS at 200 enemies, never below 45 at 300. Nothing here has ever run on a real GPU.
- [ ] Look at the game in Forward+. Only a software OpenGL capture has been seen, which shows no SSAO and different lighting.
- [ ] Listen to the sounds. They were generated in code and nobody has heard them.

## Placeholders to replace
| Placeholder | Where |
|---|---|
| Runner model made of boxes, animated in a shader | `game/view/placeholder_meshes.gd`, `swarm_enemy.gdshader` |
| Rifle made of boxes, no hands, no reload animation | `game/view/placeholder_meshes.gd` |
| All sounds | `game/view/placeholder_sounds.gd` |
| Arena | `game/arena.gd` |
| Box particles, tracers, muzzle flash | `game/view/effects.gd`, `player_view.gd` |
| HUD with default font | `game/view/hud.gd` |

## Asset sites blocked in the cloud session
Kenney, Poly Haven, ambientCG, Quaternius, Freesound, OpenGameArt.

## Known minor issues
- Godot reports leaked objects when the game is closed. Harmless so far; not investigated.
- Enemies on slopes follow one height per meter, so they may bob slightly.
