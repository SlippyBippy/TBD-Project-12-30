# OVERHEAD (working title)

First-person sci-fi horde shooter for Windows. Currently a **grey-box prototype** (Milestone 1): placeholder shapes and sounds, one arena, one rifle, one enemy.

**Engine: Godot 4.8-stable** (standard build, not .NET). Use exactly this version.

## Run it on Windows
1. Download [Godot 4.8-stable for Windows](https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_win64.exe.zip) and unzip it.
2. Get this repository: `git clone https://github.com/SlippyBippy/TBD-Project-12-30.git`, or Code > Download ZIP on GitHub.
3. Start Godot, choose **Import**, and select `project.godot` in the repository folder.
4. Press **F5** to play.

## Controls
| Key | Action | Key | Action |
|---|---|---|---|
| WASD, mouse | Move, look | F1 | Debug overlay |
| Left / right mouse | Fire / aim | F2 / F3 | Spawn 50 / clear enemies |
| Shift, Ctrl, Space | Sprint, crouch, jump | F4 | Swarm size: 0, 40, 100, 200, 300 |
| R | Reload | F5 | God mode |
| Esc | Free the mouse (click to return) | F9 | Benchmark, about 50 seconds |

F9 plays by itself at 200 and then 300 enemies and shows the frame rates when done.

## Develop on Linux
```
tools/setup_godot.sh   # downloads the pinned engine
tools/test.sh          # all automated tests
tools/bench.sh         # headless CPU benchmark of the swarm
```

See `docs/` for the brief, plan, decisions, credits and open work.
