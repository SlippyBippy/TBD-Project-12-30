class_name Spawner
extends RefCounted
## Keeps the swarm at a target size. Milestone 2 replaces the constant target with the director;
## the fairness rules below stay.

const MIN_DISTANCE := 25.0
const MAX_DISTANCE := 60.0
## Half-angle treated as visible. Wider than any allowed field of view at 16:9.
const VIEW_HALF_ANGLE := deg_to_rad(68.0)
const TRIES := 6

var target_count: int = 0
var per_second: float = 25.0

var _credit: float = 0.0


func step(dt: float, sim: Simulation) -> void:
	var missing := target_count - sim.swarm.count
	if missing <= 0:
		_credit = 0.0
		return
	_credit = minf(_credit + per_second * dt, 5.0)
	while _credit >= 1.0 and missing > 0:
		_credit -= 1.0
		missing -= 1
		spawn_one(sim)


## Tries a few random places. Returns the new enemy id, or -1 if none was fair.
func spawn_one(sim: Simulation) -> int:
	for i in TRIES:
		var cell := sim.rng.randi_range(0, sim.grid.heights.size() - 1)
		if not sim.swarm.field.is_reachable(cell):
			continue
		var at := sim.grid.center(cell)
		if is_fair(sim, at):
			return sim.swarm.spawn(sim.faction.pick_enemy(sim.rng), at)
	return -1


func is_fair(sim: Simulation, at: Vector3) -> bool:
	var closest := INF
	for player: PlayerSim in sim.players.values():
		if not player.is_alive():
			continue
		var distance := player.position.distance_to(at)
		closest = minf(closest, distance)
		if distance < MIN_DISTANCE or _can_see(sim, player, at):
			return false
	return closest <= MAX_DISTANCE


func _can_see(sim: Simulation, player: PlayerSim, at: Vector3) -> bool:
	var eye := player.eye_position()
	var top := at + Vector3(0.0, 1.4, 0.0)
	if player.look_direction().angle_to(top - eye) > VIEW_HALF_ANGLE:
		return false
	return sim.has_line_of_sight(eye, top)
