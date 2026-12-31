class_name SwarmView
extends Node3D
## Draws the whole swarm with one instanced draw per enemy type, plus a ring buffer of corpses.

const CAPACITY := 1024
const CORPSES := 160
const CORPSE_SECONDS := 14.0
const FLASH_SECONDS := 0.09
const STRIDE_METERS := 1.9

var _live: Array[MultiMesh] = []
var _dead: Array[MultiMesh] = []
var _dead_next: PackedInt32Array
var _corpses: Array[Dictionary] = []
## Enemy id -> time left. Only recently hit enemies are listed.
var _flashes: Dictionary[int, float] = {}
var _stride: Dictionary[int, float] = {}


func setup(defs: Array[EnemyDef]) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/view/swarm_enemy.gdshader")
	for def in defs:
		# PLACEHOLDER: every type uses the runner mesh until it has its own model.
		var mesh := PlaceholderMeshes.runner()
		mesh.surface_set_material(0, material)
		_live.append(_make(mesh, CAPACITY))
		_dead.append(_make(mesh, CORPSES))
		_dead_next.append(0)


func on_event(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.ENEMY_HIT:
		_flashes[event.enemy_id] = FLASH_SECONDS
	elif event.kind == SimEvent.Kind.ENEMY_KILLED:
		_flashes.erase(event.enemy_id)
		_add_corpse(event)


func draw(swarm: Swarm, fraction: float, delta: float) -> void:
	for id: int in _flashes.keys():
		_flashes[id] -= delta
		if _flashes[id] <= 0.0:
			_flashes.erase(id)
	var used := PackedInt32Array()
	used.resize(_live.size())
	var strides: Dictionary[int, float] = {}
	for i in mini(swarm.count, CAPACITY):
		var type := swarm.types[i]
		var id := swarm.ids[i]
		var at := swarm.prev_pos[i].lerp(swarm.pos[i], fraction)
		var mesh := _live[type]
		var slot := used[type]
		used[type] += 1
		mesh.set_instance_transform(slot, Transform3D(Basis(Vector3.UP, swarm.yaw[i]), at))
		var v := swarm.vel[i]
		var stride := fposmod(_stride.get(id, id * 0.37) + Vector2(v.x, v.z).length() * delta / STRIDE_METERS, 1.0)
		strides[id] = stride
		var windup := 0.0
		if swarm.states[i] == Swarm.State.WINDUP:
			windup = 1.0 - clampf(swarm.attack_timer[i] / swarm.defs[type].attack_windup, 0.0, 1.0)
		mesh.set_instance_custom_data(slot, Color(stride, 1.0 if _flashes.has(id) else 0.0, windup, 0.0))
	_stride = strides
	for type in _live.size():
		_live[type].visible_instance_count = used[type]
	_animate_corpses(delta)


func _make(mesh: Mesh, capacity: int) -> MultiMesh:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = mesh
	multi.instance_count = capacity
	multi.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	# Instances cover the whole arena, so skip per-frame bounds work.
	node.custom_aabb = AABB(Vector3(-100, -10, -100), Vector3(200, 60, 200))
	add_child(node)
	return multi


func _add_corpse(event: SimEvent) -> void:
	var type := event.enemy_type
	var slot := _dead_next[type]
	_dead_next[type] = (slot + 1) % CORPSES
	for corpse in _corpses:
		if corpse["type"] == type and corpse["slot"] == slot:
			_corpses.erase(corpse)
			break
	_corpses.append({"type": type, "slot": slot, "age": 0.0, "at": event.position, "yaw": event.amount, "push": event.direction})
	_dead[type].visible_instance_count = maxi(_dead[type].visible_instance_count, slot + 1)


func _animate_corpses(delta: float) -> void:
	for i in range(_corpses.size() - 1, -1, -1):
		var corpse := _corpses[i]
		var before: float = corpse["age"]
		var age := before + delta
		corpse["age"] = age
		# Settled corpses need no updates until they sink away.
		if before > 0.5 and age < CORPSE_SECONDS - 1.5:
			continue
		var fall := ease(clampf(age / 0.35, 0.0, 1.0), 0.4)
		var sink := clampf((age - CORPSE_SECONDS + 1.5) / 1.5, 0.0, 1.0)
		var push: Vector3 = corpse["push"]
		var at: Vector3 = corpse["at"] + Vector3(push.x, 0, push.z) * fall * 0.8
		at.y += sin(fall * PI) * 0.35 + fall * 0.88 - sink * 1.2
		var turn := Basis(Vector3.UP, corpse["yaw"]) * Basis(Vector3.BACK, fall * PI * 0.92)
		_dead[corpse["type"]].set_instance_transform(corpse["slot"], Transform3D(turn, at))
		_dead[corpse["type"]].set_instance_custom_data(corpse["slot"], Color(0, 0, 0, 0))
		if age >= CORPSE_SECONDS:
			_corpses.remove_at(i)
