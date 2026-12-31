class_name Swarm
extends RefCounted
## Every enemy, stored as parallel arrays instead of nodes. This is the hot loop of the game:
## callers use only the public functions, so it can be replaced by native code if profiling demands it.

enum State { CHASE, WINDUP }

const NEIGHBOR_LIMIT := 10
const GRAVITY := 22.0
const DIRECT_CHASE_RANGE := 10.0

var defs: Array[EnemyDef]
var grid: NavGrid
var field: FlowField
var near: SpatialHash
## When false every enemy re-plans every tick. Used by the benchmark for comparison.
var staggered: bool = true

var count: int = 0
var ids: PackedInt32Array
var types: PackedInt32Array
var pos: PackedVector3Array
var prev_pos: PackedVector3Array
var vel: PackedVector3Array
var yaw: PackedFloat32Array
var health: PackedFloat32Array
var states: PackedByteArray
## Counts down through wind-up, then cooldown.
var attack_timer: PackedFloat32Array
var stagger: PackedFloat32Array

var _desired: PackedVector3Array
var _speed: PackedFloat32Array
var _target: PackedInt32Array
var _next_id: int = 1
var _tick: int = 0
var _rng: RandomNumberGenerator


## One enemy strike that landed.
class Strike:
	var target_id: int
	var enemy_id: int
	var enemy_type: int
	var damage: float
	var position: Vector3


class RayHit:
	var index: int = -1
	var distance: float = INF
	var weak_point: bool = false


func _init(enemy_defs: Array[EnemyDef], nav: NavGrid, rng: RandomNumberGenerator) -> void:
	defs = enemy_defs
	grid = nav
	field = FlowField.new(nav)
	near = SpatialHash.new(Rect2(nav.origin, Vector2(nav.width, nav.depth) * nav.cell_size), 1.5)
	_rng = rng


func spawn(type: int, at: Vector3) -> int:
	var def := defs[type]
	var id := _next_id
	_next_id += 1
	ids.append(id)
	types.append(type)
	pos.append(at)
	prev_pos.append(at)
	vel.append(Vector3.ZERO)
	yaw.append(_rng.randf() * TAU)
	health.append(def.health)
	states.append(State.CHASE)
	attack_timer.append(0.0)
	stagger.append(0.0)
	_desired.append(Vector3.ZERO)
	_speed.append(def.speed * (1.0 + _rng.randf_range(-def.speed_variation, def.speed_variation)))
	_target.append(-1)
	count += 1
	return id


func clear() -> void:
	while count > 0:
		_remove(count - 1)


func index_of(id: int) -> int:
	return ids.find(id)


## Moves every enemy one tick. Targets are given as parallel arrays of ids and feet positions.
func step(dt: float, target_ids: PackedInt32Array, target_pos: PackedVector3Array) -> Array[Strike]:
	var strikes: Array[Strike] = []
	_tick += 1
	prev_pos = pos.duplicate()
	var target_cells := PackedInt32Array()
	for p in target_pos:
		target_cells.append(grid.cell_at(p.x, p.z))
	field.update(target_cells)
	if count == 0:
		return strikes
	near.rebuild(pos)
	for i in count:
		if not staggered or (_tick + ids[i]) % _think_interval(i, target_pos) == 0:
			_think(i, target_pos)
		_attack(i, dt, target_ids, target_pos, strikes)
		_move(i, dt, target_pos)
	return strikes


## Applies damage. Returns true if the enemy died; it is then gone and indices have changed.
func damage(index: int, amount: float, push: Vector3 = Vector3.ZERO) -> bool:
	var def := defs[types[index]]
	health[index] -= amount
	if health[index] <= 0.0:
		_remove(index)
		return true
	stagger[index] = def.stagger_time
	vel[index] += push * def.knockback_factor
	return false


## Nearest enemy hit by a ray. Direction must be normalized.
func raycast(from: Vector3, dir: Vector3, max_distance: float) -> RayHit:
	var hit := RayHit.new()
	hit.distance = max_distance
	for i in count:
		var p := pos[i]
		var along := dir.dot(p - from)
		var def := defs[types[i]]
		if along < -3.0 or along - 3.0 > hit.distance:
			continue
		var forward := Vector3(-sin(yaw[i]), 0.0, -cos(yaw[i]))
		var weak := p + forward * def.weak_point_forward + Vector3(0.0, def.weak_point_height, 0.0)
		var d := _ray_sphere(from, dir, weak, def.weak_point_radius)
		if d < hit.distance:
			hit.index = i
			hit.distance = d
			hit.weak_point = true
		d = _ray_capsule(from, dir, p, def.radius, def.height)
		if d < hit.distance:
			hit.index = i
			hit.distance = d
			hit.weak_point = false
	return hit


func _think_interval(i: int, target_pos: PackedVector3Array) -> int:
	var t := _target[i]
	if t < 0 or t >= target_pos.size():
		return 1
	var d := pos[i].distance_squared_to(target_pos[t])
	if d < 225.0:
		return 3
	return 6 if d < 1225.0 else 12


## Chooses a target and a desired velocity: follow the field, or run straight in when close.
func _think(i: int, target_pos: PackedVector3Array) -> void:
	var p := pos[i]
	var best := -1
	var best_d := INF
	for t in target_pos.size():
		var d := p.distance_squared_to(target_pos[t])
		if d < best_d:
			best_d = d
			best = t
	_target[i] = best
	if best < 0:
		_desired[i] = Vector3.ZERO
		return
	var def := defs[types[i]]
	var goal := target_pos[best]
	var chase := Vector3(goal.x - p.x, 0.0, goal.z - p.z)
	var arrived := best_d < pow(def.standoff + 0.1, 2.0)
	if best_d > DIRECT_CHASE_RANGE * DIRECT_CHASE_RANGE or not grid.line_walkable(p, goal):
		var cell := grid.cell_at(p.x, p.z)
		var ahead := field.next_cell(cell)
		# Look one cell further on level ground for smoother turns.
		if absf(grid.heights[ahead] - grid.heights[cell]) < 0.1:
			var further := field.next_cell(ahead)
			if grid.line_walkable(p, grid.center(further)):
				ahead = further
		if ahead != cell:
			var c := grid.center(ahead)
			chase = Vector3(c.x - p.x, 0.0, c.z - p.z)
	var push := _separation(i, p, def.separation)
	var want := Vector3.ZERO if arrived else chase.normalized()
	want += push * 1.4
	_desired[i] = want.limit_length(1.0) * _speed[i]


func _separation(i: int, p: Vector3, distance: float) -> Vector3:
	var push := Vector3.ZERO
	var checked := 0
	var heads := near.heads
	var nexts := near.nexts
	var w := near.width
	var inv := 1.0 / near.cell_size
	var cx := clampi(int((p.x - near.origin.x) * inv), 0, w - 1)
	var cz := clampi(int((p.z - near.origin.y) * inv), 0, near.depth - 1)
	for z in range(maxi(cz - 1, 0), mini(cz + 2, near.depth)):
		for x in range(maxi(cx - 1, 0), mini(cx + 2, w)):
			var j := heads[z * w + x]
			while j != -1:
				if j != i and j < count:
					var dx := p.x - pos[j].x
					var dz := p.z - pos[j].z
					var d2 := dx * dx + dz * dz
					if d2 < distance * distance:
						if d2 < 0.0001:
							# Exactly stacked: split them apart by index.
							dx = 0.1 if i > j else -0.1
							d2 = 0.01
						var d := sqrt(d2)
						var strength := (1.0 - d / distance) / d
						push.x += dx * strength
						push.z += dz * strength
						checked += 1
						if checked >= NEIGHBOR_LIMIT:
							return push
				j = nexts[j]
	return push


func _attack(i: int, dt: float, target_ids: PackedInt32Array, target_pos: PackedVector3Array, strikes: Array[Strike]) -> void:
	if attack_timer[i] > 0.0:
		attack_timer[i] -= dt
		if attack_timer[i] > 0.0:
			return
	var t := _target[i]
	if t < 0 or t >= target_pos.size():
		states[i] = State.CHASE
		return
	var def := defs[types[i]]
	var offset := target_pos[t] - pos[i]
	var reach := def.attack_range * (1.25 if states[i] == State.WINDUP else 1.0)
	var in_reach := absf(offset.y) < def.height + 0.9 and offset.x * offset.x + offset.z * offset.z < reach * reach
	if states[i] == State.WINDUP:
		states[i] = State.CHASE
		attack_timer[i] = def.attack_cooldown
		if in_reach:
			var strike := Strike.new()
			strike.target_id = target_ids[t]
			strike.enemy_id = ids[i]
			strike.enemy_type = types[i]
			strike.damage = def.attack_damage
			strike.position = pos[i]
			strikes.append(strike)
	elif in_reach and stagger[i] <= 0.0:
		states[i] = State.WINDUP
		attack_timer[i] = def.attack_windup


func _move(i: int, dt: float, target_pos: PackedVector3Array) -> void:
	var def := defs[types[i]]
	var p := pos[i]
	var v := vel[i]
	var want := _desired[i]
	if stagger[i] > 0.0:
		stagger[i] -= dt
		want = Vector3.ZERO
	elif states[i] == State.WINDUP:
		want *= 0.3
	var planar := Vector3(v.x, 0.0, v.z).move_toward(want, def.acceleration * dt)
	# Back out of the target's space, even against the crowd, so enemies never fill the camera.
	# This shifts position only; feeding it into velocity would fling them out of reach.
	var shift_x := 0.0
	var shift_z := 0.0
	var t := _target[i]
	if t >= 0 and t < target_pos.size():
		var goal := target_pos[t]
		var ax := p.x - goal.x
		var az := p.z - goal.z
		var d2 := ax * ax + az * az
		if d2 < def.standoff * def.standoff and absf(p.y - goal.y) < def.height + 0.9:
			var d := sqrt(d2)
			if d < 0.01:
				ax = 0.01
				d = 0.01
			var inward := minf((planar.x * ax + planar.z * az) / d, 0.0)
			planar.x -= inward * ax / d
			planar.z -= inward * az / d
			var out := minf((def.standoff - d) / dt, 9.0) / d
			shift_x = ax * out
			shift_z = az * out
	var heights := grid.heights
	var climbing := false
	# Each axis is tested on its own, so enemies slide along walls.
	var go_x := planar.x + shift_x
	if go_x != 0.0:
		var nx := p.x + go_x * dt
		var rise := heights[grid.cell_at(nx + signf(go_x) * def.radius * 0.8, p.z)] - p.y
		if rise > grid.max_step:
			climbing = rise <= grid.max_climb
			planar.x = 0.0
		else:
			p.x = nx
	var go_z := planar.z + shift_z
	if go_z != 0.0:
		var nz := p.z + go_z * dt
		var rise := heights[grid.cell_at(p.x, nz + signf(go_z) * def.radius * 0.8)] - p.y
		if rise > grid.max_step:
			climbing = climbing or rise <= grid.max_climb
			planar.z = 0.0
		else:
			p.z = nz
	var ground := heights[grid.cell_at(p.x, p.z)]
	var vy := 0.0
	if climbing:
		p.y += def.climb_speed * dt
	elif p.y > ground + grid.max_step:
		vy = v.y - GRAVITY * dt
		p.y = maxf(p.y + vy * dt, ground)
	else:
		# One height per cell makes slopes look like stairs; ease between them.
		p.y = move_toward(p.y, ground, def.speed * 0.9 * dt)
	pos[i] = p
	vel[i] = Vector3(planar.x, vy, planar.z)
	if want.length_squared() > 0.5:
		yaw[i] = rotate_toward(yaw[i], atan2(-want.x, -want.z), 9.0 * dt)


## Fills the gap with the last enemy, so arrays stay packed.
func _remove(index: int) -> void:
	var last := count - 1
	if index != last:
		ids[index] = ids[last]
		types[index] = types[last]
		pos[index] = pos[last]
		prev_pos[index] = prev_pos[last]
		vel[index] = vel[last]
		yaw[index] = yaw[last]
		health[index] = health[last]
		states[index] = states[last]
		attack_timer[index] = attack_timer[last]
		stagger[index] = stagger[last]
		_desired[index] = _desired[last]
		_speed[index] = _speed[last]
		_target[index] = _target[last]
	ids.resize(last)
	types.resize(last)
	pos.resize(last)
	prev_pos.resize(last)
	vel.resize(last)
	yaw.resize(last)
	health.resize(last)
	states.resize(last)
	attack_timer.resize(last)
	stagger.resize(last)
	_desired.resize(last)
	_speed.resize(last)
	_target.resize(last)
	count = last


static func _ray_sphere(from: Vector3, dir: Vector3, at: Vector3, radius: float) -> float:
	var to := at - from
	var along := to.dot(dir)
	var miss2 := to.length_squared() - along * along
	if along < 0.0 or miss2 > radius * radius:
		return INF
	return maxf(along - sqrt(radius * radius - miss2), 0.0)


## Upright capsule standing on base. Finds the closest approach, then backs off by the radius.
static func _ray_capsule(from: Vector3, dir: Vector3, base: Vector3, radius: float, height: float) -> float:
	var low := base.y + radius
	var high := maxf(base.y + height - radius, low)
	var flat2 := dir.x * dir.x + dir.z * dir.z
	var along := 0.0
	if flat2 > 0.000001:
		along = ((base.x - from.x) * dir.x + (base.z - from.z) * dir.z) / flat2
	var y := clampf(from.y + dir.y * maxf(along, 0.0), low, high)
	return _ray_sphere(from, dir, Vector3(base.x, y, base.z), radius)
