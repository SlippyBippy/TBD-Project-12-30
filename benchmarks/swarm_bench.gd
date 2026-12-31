extends Node3D
## Headless CPU benchmark for one approach and count. Prints a CSV row.
## Usage: godot --headless --fixed-fps 60 res://benchmarks/swarm_bench.tscn -- <approach> <count>
##   approach: none (empty baseline), nodes (A), packed (B), staggered (C)

const DT := 1.0 / 60.0
const WARMUP := 240
const TICKS := 900

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var approach := args[0]
	var amount := int(args[1])
	var arena := Arena.new()
	add_child(arena)
	for i in 3:
		await get_tree().physics_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var grid := NavGrid.from_world(get_world_3d().direct_space_state, Arena.AREA, 1.0, 1)
	var faction: FactionDef = load("res://data/factions/aliens.tres")
	var swarm := Swarm.new(faction.enemies, grid, rng)
	swarm.staggered = approach == "staggered"
	swarm.field.build_now([grid.cell_at(0.5, 2.5)])
	var nodes := NodeSwarm.new()
	add_child(nodes)
	if approach == "nodes":
		nodes.setup(arena)
	var made := 0
	while made < amount and approach != "none":
		var cell := rng.randi_range(0, grid.heights.size() - 1)
		if grid.heights[cell] > 0.1 or not swarm.field.is_reachable(cell):
			continue
		made += 1
		if approach == "nodes":
			nodes.spawn(grid.center(cell))
		else:
			swarm.spawn(0, grid.center(cell))

	var frames := PackedFloat64Array()
	var steps := PackedFloat64Array()
	var last := 0
	var target := Vector3.ZERO
	for t in WARMUP + TICKS:
		await get_tree().physics_frame
		var now := Time.get_ticks_usec()
		if t > WARMUP:
			frames.append((now - last) / 1000.0)
		last = now
		# The target runs around the arena, so the crowd never settles and paths keep changing.
		var angle := t * DT * 0.35
		target = Vector3(cos(angle) * 17.0, 0.0, sin(angle) * 17.0)
		if approach == "nodes":
			nodes.step(DT, target)
		elif approach != "none":
			swarm.step(DT, [0], [target])
		if t > WARMUP:
			steps.append((Time.get_ticks_usec() - now) / 1000.0)
	# Shows that the crowd really chased the target, so the approaches did comparable work.
	var distance := 0.0
	for i in amount:
		distance += (nodes.bodies[i].position if approach == "nodes" else swarm.pos[i]).distance_to(target) / amount
	print("ROW,%s,%d,%s,%s,%.1f" % [approach, amount, _stats(frames), _stats(steps), distance])
	get_tree().quit()


func _stats(values: PackedFloat64Array) -> String:
	values.sort()
	var total := 0.0
	for v in values:
		total += v
	return "%.2f,%.2f,%.2f" % [total / values.size(), values[int(values.size() * 0.95)], values[int(values.size() * 0.99)]]
