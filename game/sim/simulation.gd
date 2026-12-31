class_name Simulation
extends Node3D
## The whole game state. step() must be called inside a physics frame.
## Same build, seed and commands give the same result.

var tick: int = 0
var rng := RandomNumberGenerator.new()
var faction: FactionDef
var grid: NavGrid
var swarm: Swarm
var spawner := Spawner.new()
## Player id -> PlayerSim.
var players: Dictionary[int, PlayerSim] = {}
## What happened in the last step. Replaced every step.
var events: Array[SimEvent] = []
var kills: int = 0
## Time the last swarm update took, for the debug overlay.
var swarm_usec: int = 0

var _spawn_points: PackedVector3Array


## The arena must already be in the tree for at least one physics frame.
func setup(seed_value: int, enemy_faction: FactionDef, area: Rect2, player_spawns: PackedVector3Array) -> void:
	rng.seed = seed_value
	faction = enemy_faction
	_spawn_points = player_spawns
	grid = NavGrid.from_world(get_world_3d().direct_space_state, area, 1.0, 1)
	swarm = Swarm.new(faction.enemies, grid, rng)


func add_player(id: int, weapon: WeaponDef) -> PlayerSim:
	var player := PlayerSim.new()
	player.setup(id, weapon, _spawn_point(id))
	add_child(player)
	players[id] = player
	return player


func step(commands: Array[PlayerCommand], dt: float) -> void:
	tick += 1
	events = []
	for command in commands:
		var player: PlayerSim = players.get(command.player_id)
		if player != null and player.is_alive():
			player.step(command, dt, self)
	_respawn_players(dt)
	_step_swarm(dt)
	spawner.step(dt, self)


func emit(event: SimEvent) -> void:
	events.append(event)


func has_line_of_sight(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func fire_hitscan(player: PlayerSim, spread_degrees: float) -> void:
	var def := player.weapon.def
	var from := player.eye_position()
	var basis_look := Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0))
	# Square root spreads shots evenly over the disc instead of clumping in the middle.
	var off := tan(deg_to_rad(spread_degrees)) * sqrt(rng.randf())
	var around := rng.randf() * TAU
	var dir := (basis_look * Vector3(cos(around) * off, sin(around) * off, -1.0)).normalized()

	var query := PhysicsRayQueryParameters3D.create(from, from + dir * def.max_range, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	var reach := def.max_range
	if not wall.is_empty():
		reach = from.distance_to(wall["position"])
	var hit := swarm.raycast(from, dir, reach)

	var shot := SimEvent.create(SimEvent.Kind.SHOT, player.id, from)
	shot.direction = dir
	shot.amount = hit.distance
	emit(shot)
	if hit.index < 0:
		if not wall.is_empty():
			var impact := SimEvent.create(SimEvent.Kind.WORLD_HIT, player.id, wall["position"])
			impact.direction = wall["normal"]
			emit(impact)
		return
	var amount := def.damage_at(hit.distance) * (def.weak_point_multiplier if hit.weak_point else 1.0)
	var enemy := SimEvent.create(SimEvent.Kind.ENEMY_HIT, player.id, from + dir * hit.distance)
	enemy.enemy_id = swarm.ids[hit.index]
	enemy.enemy_type = swarm.types[hit.index]
	enemy.direction = dir
	enemy.amount = amount
	enemy.weak_point = hit.weak_point
	emit(enemy)
	var feet := swarm.pos[hit.index]
	var facing := swarm.yaw[hit.index]
	if swarm.damage(hit.index, amount, Vector3(dir.x, 0.0, dir.z) * def.knockback):
		kills += 1
		var killed := SimEvent.create(SimEvent.Kind.ENEMY_KILLED, player.id, feet)
		killed.enemy_id = enemy.enemy_id
		killed.enemy_type = enemy.enemy_type
		killed.direction = dir
		killed.amount = facing
		killed.weak_point = hit.weak_point
		emit(killed)


func damage_player(player: PlayerSim, amount: float, from: Vector3) -> void:
	if player.invulnerable or not player.is_alive():
		return
	var hit := SimEvent.create(SimEvent.Kind.PLAYER_HIT, player.id, player.position)
	hit.direction = (from - player.position).normalized()
	hit.amount = player.vitals.take_damage(amount)
	emit(hit)
	if not player.is_alive():
		player.respawn_left = PlayerSim.RESPAWN_TIME
		emit(SimEvent.create(SimEvent.Kind.PLAYER_DIED, player.id, player.position))


func _step_swarm(dt: float) -> void:
	var target_ids := PackedInt32Array()
	var target_pos := PackedVector3Array()
	for player: PlayerSim in players.values():
		if player.is_alive():
			target_ids.append(player.id)
			target_pos.append(player.position)
	var start := Time.get_ticks_usec()
	var strikes := swarm.step(dt, target_ids, target_pos)
	swarm_usec = Time.get_ticks_usec() - start
	for strike in strikes:
		var attack := SimEvent.create(SimEvent.Kind.ENEMY_ATTACK, strike.target_id, strike.position)
		attack.enemy_id = strike.enemy_id
		attack.enemy_type = strike.enemy_type
		emit(attack)
		damage_player(players[strike.target_id], strike.damage, strike.position)


## Grey-box behavior only. Death ends the run once missions exist.
func _respawn_players(dt: float) -> void:
	for player: PlayerSim in players.values():
		if player.is_alive():
			continue
		player.respawn_left -= dt
		if player.respawn_left <= 0.0:
			player.respawn(_spawn_point(player.id))
			emit(SimEvent.create(SimEvent.Kind.PLAYER_RESPAWNED, player.id, player.position))


func _spawn_point(id: int) -> Vector3:
	return _spawn_points[id % _spawn_points.size()]
