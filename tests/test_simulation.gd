extends GutTest
## Full simulation in the real arena, controlled only through commands.

const DT := 1.0 / 60.0

func make_sim(seed_value: int, player_count: int) -> Simulation:
	var root := Node3D.new()
	add_child_autofree(root)
	root.add_child(Arena.new())
	var sim := Simulation.new()
	root.add_child(sim)
	await wait_physics_frames(2)
	sim.setup(seed_value, load("res://data/factions/aliens.tres"), Arena.AREA, Arena.PLAYER_SPAWNS)
	for id in player_count:
		sim.add_player(id, load("res://data/weapons/assault_rifle.tres"))
	await wait_physics_frames(1)
	return sim


func command(id: int, move: Vector2, buttons: int = 0, look: Vector2 = Vector2.ZERO) -> PlayerCommand:
	var c := PlayerCommand.new()
	c.player_id = id
	c.move = move
	c.buttons = buttons
	c.look_delta = look
	return c


func run(sim: Simulation, ticks: int, make: Callable) -> void:
	for i in ticks:
		await get_tree().physics_frame
		var commands: Array[PlayerCommand] = []
		commands.assign(make.call())
		sim.step(commands, DT)


func test_only_the_commanded_player_moves() -> void:
	var sim := await make_sim(1, 2)
	var a := sim.players[0].position
	var b := sim.players[1].position
	await run(sim, 60, func() -> Array: return [command(0, Vector2(0, 1)), command(1, Vector2.ZERO)])
	assert_between(a.z - sim.players[0].position.z, 4.0, 5.3)
	assert_almost_eq(sim.players[1].position.z, b.z, 0.01)


func test_sprint_is_faster_and_uses_stamina() -> void:
	var sim := await make_sim(1, 1)
	await run(sim, 60, func() -> Array: return [command(0, Vector2(0, 1), PlayerCommand.Action.SPRINT)])
	var p := sim.players[0]
	assert_gt(Vector2(p.velocity.x, p.velocity.z).length(), PlayerSim.WALK_SPEED + 1.0)
	assert_lt(p.stamina, 0.95)


func test_oversized_move_input_gives_no_extra_speed() -> void:
	var sim := await make_sim(1, 1)
	await run(sim, 60, func() -> Array: return [command(0, Vector2(9, 9))])
	assert_lt(Vector2(sim.players[0].velocity.x, sim.players[0].velocity.z).length(), PlayerSim.WALK_SPEED + 0.1)


func test_jump_and_land() -> void:
	var sim := await make_sim(1, 1)
	await run(sim, 20, func() -> Array: return [command(0, Vector2.ZERO)])
	var peak := [0.0]
	await run(sim, 60, func() -> Array:
		peak[0] = maxf(peak[0], sim.players[0].position.y)
		return [command(0, Vector2.ZERO, PlayerCommand.Action.JUMP)])
	assert_between(peak[0], 0.9, 1.3)
	assert_true(sim.players[0].is_on_floor(), "holding jump must not bounce")


func test_crouch_lowers_the_eye() -> void:
	var sim := await make_sim(1, 1)
	await run(sim, 30, func() -> Array: return [command(0, Vector2.ZERO, PlayerCommand.Action.CROUCH)])
	assert_almost_eq(sim.players[0].body_height, PlayerSim.CROUCH_HEIGHT, 0.01)
	await run(sim, 30, func() -> Array: return [command(0, Vector2.ZERO)])
	assert_almost_eq(sim.players[0].body_height, PlayerSim.STAND_HEIGHT, 0.01)


func test_walls_stop_bullets() -> void:
	var sim := await make_sim(1, 1)
	var p := sim.players[0]
	# Pillar at x 16..18, z 6..8: player on one side, enemy on the other.
	p.position = Vector3(13.0, 0.0, 7.0)
	p.yaw = -PI / 2.0
	sim.swarm.spawn(0, Vector3(21.0, 0.0, 7.0))
	sim.fire_hitscan(p, 0.0)
	assert_eq(sim.swarm.health[0], sim.swarm.defs[0].health)
	assert_eq(sim.events[-1].kind, SimEvent.Kind.WORLD_HIT)


func test_whole_arena_floor_is_reachable() -> void:
	var sim := await make_sim(1, 1)
	sim.swarm.field.build_now([sim.grid.cell_at(0.5, 2.5)])
	var unreachable := 0
	for c in sim.grid.heights.size():
		if sim.grid.heights[c] < 3.5 and not sim.swarm.field.is_reachable(c):
			unreachable += 1
	assert_eq(unreachable, 0)


func test_spawns_are_fair() -> void:
	var sim := await make_sim(3, 2)
	sim.spawner.target_count = 150
	var seen := {}
	var bad := [0]
	await run(sim, 400, func() -> Array:
		for i in sim.swarm.count:
			if seen.has(sim.swarm.ids[i]):
				continue
			seen[sim.swarm.ids[i]] = true
			var top := sim.swarm.pos[i] + Vector3(0, 1.0, 0)
			for p: PlayerSim in sim.players.values():
				var angle := rad_to_deg(p.look_direction().angle_to(top - p.eye_position()))
				# Players are idle, so positions match those at spawn time.
				if p.position.distance_to(top) < 24.0 or (angle < 60.0 and sim.has_line_of_sight(p.eye_position(), top)):
					bad[0] += 1
		return [])
	assert_gt(seen.size(), 100)
	assert_eq(bad[0], 0)


func test_bots_kill_and_get_hurt_and_respawn() -> void:
	var sim := await make_sim(7, 2)
	sim.spawner.target_count = 80
	var bots := [BotInput.new(0), BotInput.new(1)]
	var kinds := {}
	await run(sim, 1500, func() -> Array:
		for e in sim.events:
			kinds[e.kind] = true
		return bots.map(func(b: BotInput) -> PlayerCommand: return b.make_command(sim)))
	gut.p("kills in 25 s: %d" % sim.kills)
	assert_gt(sim.kills, 10)
	for kind: int in [SimEvent.Kind.SHOT, SimEvent.Kind.ENEMY_KILLED, SimEvent.Kind.PLAYER_HIT, SimEvent.Kind.RELOAD_DONE]:
		assert_true(kinds.has(kind), "expected event %s" % SimEvent.Kind.keys()[kind])


func test_death_and_respawn() -> void:
	var sim := await make_sim(1, 1)
	sim.damage_player(sim.players[0], 999.0, Vector3.ZERO)
	assert_false(sim.players[0].is_alive())
	await run(sim, 200, func() -> Array: return [command(0, Vector2.ZERO)])
	assert_true(sim.players[0].is_alive())
	assert_eq(sim.players[0].vitals.health, 100.0)


func test_same_seed_and_commands_give_same_result() -> void:
	var results := []
	for attempt in 2:
		var sim := await make_sim(42, 2)
		sim.spawner.target_count = 60
		var bots := [BotInput.new(0), BotInput.new(1)]
		await run(sim, 600, func() -> Array:
			return bots.map(func(b: BotInput) -> PlayerCommand: return b.make_command(sim)))
		results.append([sim.kills, sim.swarm.ids.duplicate(), sim.swarm.pos.duplicate(), sim.players[0].position, sim.players[1].vitals.health])
		sim.get_parent().queue_free()
		await wait_physics_frames(2)
	assert_eq(results[0], results[1])
