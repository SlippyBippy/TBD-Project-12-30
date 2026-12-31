class_name NodeSwarm
extends Node3D
## Benchmark only. Approach A: one CharacterBody3D and NavigationAgent3D per enemy.

const REPATH_TICKS := 30

var bodies: Array[CharacterBody3D] = []
var agents: Array[NavigationAgent3D] = []
var _tick: int = 0


func setup(arena: Node3D) -> void:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.agent_radius = 0.5
	mesh.agent_height = 1.25
	mesh.agent_max_climb = 0.5
	mesh.cell_size = 0.25
	mesh.cell_height = 0.25
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, arena)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	var region := NavigationRegion3D.new()
	region.navigation_mesh = mesh
	add_child(region)


func spawn(at: Vector3) -> void:
	var body := CharacterBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 5
	var shape := CapsuleShape3D.new()
	shape.radius = 0.5
	shape.height = 1.1
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.55
	body.add_child(collider)
	var agent := NavigationAgent3D.new()
	body.add_child(agent)
	add_child(body)
	body.position = at + Vector3(0, 0.05, 0)
	bodies.append(body)
	agents.append(agent)


func step(dt: float, target: Vector3) -> void:
	_tick += 1
	for i in bodies.size():
		var body := bodies[i]
		if (_tick + i) % REPATH_TICKS == 0:
			agents[i].target_position = target
		var to := agents[i].get_next_path_position() - body.position
		var want := Vector3(to.x, 0.0, to.z).normalized() * 7.0
		if body.position.distance_to(target) < 1.4:
			want = Vector3.ZERO
		var planar := Vector3(body.velocity.x, 0, body.velocity.z).move_toward(want, 28.0 * dt)
		body.velocity = Vector3(planar.x, body.velocity.y - 20.0 * dt, planar.z)
		body.move_and_slide()
