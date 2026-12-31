# OVERHEAD

First-person horde shooter, Godot 4.8-stable, typed GDScript. Read `docs/BRIEF.md` (requirements) and `docs/PLAN.md` (architecture, tasks) before larger work.

## Status
Milestone 1 (swarm proof) built. **Waiting for the owner's feedback before Milestone 2.** Frame rate, feel, look and sound have not been checked on real hardware.

## Commands
- `tools/setup_godot.sh`: install the pinned engine into `.godot-bin/`
- `tools/test.sh`: import and run all tests in parallel. Must pass before every commit
- `tools/bench.sh "staggered" "200 300"`: headless swarm benchmark. Run nothing else at the same time
- `.godot-bin/godot --headless --fixed-fps 60 --path . --quit-after 1200 -- bot`: bot plays 20 s; look for script errors
- Rough visual check without a GPU: `xvfb-run -a .godot-bin/godot --path . --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 10 --write-movie /some/dir/f.png --quit-after 60 -- bot`. This is not the real renderer: it catches broken meshes, never proves looks or speed

## Rules
- Layers: `game/input` -> `game/sim` -> `game/view`. The simulation never touches cameras, UI, audio or `Input`. The view never changes simulation state.
- Players act only through `PlayerCommand`. Never assume one player.
- All randomness in the simulation uses `Simulation.rng`.
- Tuning belongs in `data/*.tres`. Core code never names a specific enemy, weapon or faction.
- Only `Swarm`'s public functions are used from outside. After `damage()` returns true, indices have changed.
- Navigation has one height per cell: no bridges or roofed interiors yet.
- Record decisions in `docs/DECISIONS.md`, third-party assets in `docs/CREDITS.md`, placeholders and PC-only work in `docs/PC_TODO.md`.
- The repository is public. Commit no secrets or assets that cannot be redistributed.
- With `--fixed-fps`, any FPS the game prints is meaningless.
- `main` must always run. Stop after each milestone and report honestly.
