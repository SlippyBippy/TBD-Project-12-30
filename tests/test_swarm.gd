extends GutTest

const DT := 1.0 / 60.0
const SIZE := 30


## Flat 30 x 30 m ground; walls is a list of cell rectangles with the given height.
func make_grid(walls: Array[Rect2i] = [], wall_height: float = 5.0) -> NavGrid:
	var map := PackedFloat32Array()
	map.resize(SIZE * SIZE)
	for wall in walls:
		for z in range(wall.position.y, wall.end.y):
			for x in range(wall.position.x, wall.end.x):
				map[z * SIZE + x] = wall_height
	return NavGrid.from_heights(map, SIZE, 1.0, Vector2.ZERO)


func make_swarm(grid: NavGrid, seed_value: int = 1) -> Swarm:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var faction: FactionDef = load("res://data/factions/aliens.tres")
	return Swarm.new(faction.enemies, grid, rng)


func test_flow_field_is_zero_at_target_and_reaches_everywhere() -> void:
	var grid := make_grid()
	var field := FlowField.new(grid)
	field.build_now([grid.cell_at(15.5, 15.5)])
	assert_eq(field.cost[grid.cell_at(15.5, 15.5)], 0)
	assert_false(field.cost.has(FlowField.UNREACHED))


func test_following_the_field_goes_around_a_wall() -> void:
	var grid := make_grid([Rect2i(10, 5, 1, 25)])
	var field := FlowField.new(grid)
	var goal := grid.cell_at(20.5, 25.5)
	field.build_now([goal])
	var cell := grid.cell_at(3.5, 25.5)
	for i in 200:
		if cell == goal:
			break
		cell = field.next_cell(cell)
		assert_eq(grid.heights[cell], 0.0, "path must not enter the wall")
	assert_eq(cell, goal)


func test_sealed_room_is_unreachable() -> void:
	var walls: Array[Rect2i] = [Rect2i(2, 2, 6, 1), Rect2i(2, 7, 6, 1), Rect2i(2, 3, 1, 4), Rect2i(7, 3, 1, 4)]
	var grid := make_grid(walls)
	var field := FlowField.new(grid)
	field.build_now([grid.cell_at(20.5, 20.5)])
	assert_false(field.is_reachable(grid.cell_at(5.5, 5.5)))


func test_rows_do_not_wrap_around_the_map_edge() -> void:
	var grid := make_grid([Rect2i(15, 0, 1, 30)])
	var field := FlowField.new(grid)
	field.build_now([grid.cell_at(0.5, 10.5)])
	assert_false(field.is_reachable(grid.cell_at(29.5, 9.5)))


func test_split_rebuild_matches_full_rebuild() -> void:
	var grid := make_grid([Rect2i(10, 5, 1, 20)])
	var split := FlowField.new(grid)
	split.build_now([0])
	split.cells_per_tick = 37
	var target: PackedInt32Array = [grid.cell_at(25.5, 14.5)]
	while split.rebuilds < 2:
		split.update(target)
	var full := FlowField.new(grid)
	full.build_now(target)
	assert_eq(split.cost, full.cost)


func test_spatial_hash_matches_brute_force() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var points := PackedVector3Array()
	for i in 200:
		points.append(Vector3(rng.randf() * 30.0, 0.0, rng.randf() * 30.0))
	var hash_grid := SpatialHash.new(Rect2(0, 0, 30, 30), 1.5)
	hash_grid.rebuild(points)
	var at := Vector3(12.0, 0.0, 17.0)
	var found := hash_grid.query(points, at, 4.0)
	found.sort()
	var expected := PackedInt32Array()
	for i in points.size():
		if points[i].distance_to(at) <= 4.0:
			expected.append(i)
	assert_eq(found, expected)


func test_enemies_reach_target_around_wall_without_getting_stuck() -> void:
	var grid := make_grid([Rect2i(12, 4, 2, 26)])
	var swarm := make_swarm(grid)
	for i in 40:
		swarm.spawn(0, Vector3(2.5 + i % 6, 0.0, 12.5 + i / 6))
	var target := Vector3(24.5, 0.0, 24.5)
	for i in 900:
		swarm.step(DT, [0], [target])
	for i in swarm.count:
		assert_lt(swarm.pos[i].distance_to(target), 7.0)


func test_enemies_climb_a_low_block_to_reach_the_target() -> void:
	var grid := make_grid([Rect2i(13, 13, 5, 5)], 2.0)
	var swarm := make_swarm(grid)
	swarm.spawn(0, Vector3(3.5, 0.0, 15.5))
	var hits := 0
	for i in 600:
		hits += swarm.step(DT, [0], [Vector3(15.5, 2.0, 15.5)]).size()
	assert_almost_eq(swarm.pos[0].y, 2.0, 0.1)
	assert_gt(hits, 0)


func test_crowd_spreads_out() -> void:
	var swarm := make_swarm(make_grid())
	for i in 30:
		swarm.spawn(0, Vector3(5.0, 0.0, 5.0))
	for i in 300:
		swarm.step(DT, [0], [Vector3(25.0, 0.0, 25.0)])
	var overlapping := 0
	for i in swarm.count:
		for j in i:
			if swarm.pos[i].distance_to(swarm.pos[j]) < 0.35:
				overlapping += 1
	assert_lt(overlapping, 6)


func test_strike_lands_only_in_reach_and_names_its_target() -> void:
	var swarm := make_swarm(make_grid())
	swarm.spawn(0, Vector3(15.0, 0.0, 15.0))
	var strikes: Array[Swarm.Strike] = []
	for i in 40:
		strikes.append_array(swarm.step(DT, [3, 7], [Vector3(2.0, 0.0, 2.0), Vector3(16.0, 0.0, 15.0)]))
	assert_eq(strikes.size(), 1)
	assert_eq(strikes[0].target_id, 7)


func test_no_targets_is_safe() -> void:
	var swarm := make_swarm(make_grid())
	swarm.spawn(0, Vector3(5.0, 0.0, 5.0))
	for i in 30:
		assert_eq(swarm.step(DT, [], []).size(), 0)


func test_ray_hits_body_weak_point_and_misses() -> void:
	var swarm := make_swarm(make_grid())
	swarm.spawn(0, Vector3(15.0, 0.0, 10.0))
	swarm.yaw[0] = PI  # Facing +z, toward the shooter.
	var body := swarm.raycast(Vector3(15.0, 0.35, 20.0), Vector3.FORWARD, 100.0)
	assert_eq(body.index, 0)
	assert_false(body.weak_point)
	var weak := swarm.raycast(Vector3(15.0, 0.8, 20.0), Vector3.FORWARD, 100.0)
	assert_true(weak.weak_point)
	assert_eq(swarm.raycast(Vector3(15.0, 2.5, 20.0), Vector3.FORWARD, 100.0).index, -1)
	assert_eq(swarm.raycast(Vector3(15.0, 0.8, 20.0), Vector3.BACK, 100.0).index, -1)
	assert_eq(swarm.raycast(Vector3(15.0, 0.8, 20.0), Vector3.FORWARD, 5.0).index, -1)


func test_killing_keeps_arrays_consistent() -> void:
	var swarm := make_swarm(make_grid())
	var first := swarm.spawn(0, Vector3(1.0, 0.0, 1.0))
	swarm.spawn(0, Vector3(2.0, 0.0, 1.0))
	var last := swarm.spawn(0, Vector3(3.0, 0.0, 1.0))
	assert_false(swarm.damage(0, 1.0))
	assert_true(swarm.damage(0, 1000.0))
	assert_eq(swarm.count, 2)
	assert_eq(swarm.index_of(first), -1)
	assert_eq(swarm.pos[swarm.index_of(last)], Vector3(3.0, 0.0, 1.0))
	swarm.clear()
	assert_eq(swarm.pos.size(), 0)


func test_crowd_never_enters_the_targets_space() -> void:
	var swarm := make_swarm(make_grid())
	for i in 60:
		swarm.spawn(0, Vector3(2.0 + i % 10, 0.0, 2.0 + i / 10))
	var target := Vector3(15.0, 0.0, 15.0)
	var closest := INF
	var hits := 0
	for tick in 600:
		hits += swarm.step(DT, [0], [target]).size()
		for i in swarm.count:
			closest = minf(closest, swarm.pos[i].distance_to(target))
	assert_gt(closest, swarm.defs[0].standoff - 0.25)
	assert_gt(hits, 20, "they must still reach far enough to attack")
