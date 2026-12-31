class_name Arena
extends Node3D
## Grey-box test ground, 120 x 120 m. PLACEHOLDER geometry.
## Edges sit on whole meters so they line up with the navigation grid.

const AREA := Rect2(-60.0, -60.0, 120.0, 120.0)
const PLAYER_SPAWNS: PackedVector3Array = [Vector3(0.5, 0.1, 2.5), Vector3(3.5, 0.1, 2.5), Vector3(-2.5, 0.1, 2.5), Vector3(0.5, 0.1, 5.5)]

enum Look { GROUND, WALL, COVER, PLATFORM }

var _materials: Array[StandardMaterial3D] = []


func _init() -> void:
	name = "Arena"
	for color: Color in [Color(0.2, 0.19, 0.18), Color(0.3, 0.3, 0.31), Color(0.38, 0.33, 0.27), Color(0.27, 0.29, 0.31)]:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.92
		_materials.append(material)
	_box(Vector3(-60, -1, -60), Vector3(120, 1, 120), Look.GROUND)
	# Outer wall.
	_box(Vector3(-60, 0, -60), Vector3(120, 6, 2), Look.WALL)
	_box(Vector3(-60, 0, 58), Vector3(120, 6, 2), Look.WALL)
	_box(Vector3(-60, 0, -58), Vector3(2, 6, 116), Look.WALL)
	_box(Vector3(58, 0, -58), Vector3(2, 6, 116), Look.WALL)
	# Two roofless ruins with doorways on opposite sides.
	_ruin(-40, -38)
	_ruin(22, 20)
	# Canyon: long walls making a choke point.
	_box(Vector3(18, 0, -44), Vector3(2, 5, 26), Look.WALL)
	_box(Vector3(26, 0, -44), Vector3(2, 5, 26), Look.WALL)
	# Raised platform, 3 m high, with ramps on two sides.
	_box(Vector3(-40, 0, 20), Vector3(14, 3, 14), Look.PLATFORM)
	_ramp(Vector3(-26, 0, 25), 7.0, 3.0, 4.0, false)
	_ramp(Vector3(-35, 0, 20), 7.0, 3.0, 4.0, true)
	# Low cover around the center and scattered crates.
	for at: Vector2 in [Vector2(-9, -7), Vector2(7, -9), Vector2(-10, 9), Vector2(9, 8), Vector2(-1, -14), Vector2(0, 16)]:
		_box(Vector3(at.x, 0, at.y), Vector3(3, 1, 1), Look.COVER)
	for at: Vector2 in [Vector2(-22, -6), Vector2(40, -8), Vector2(-48, 4), Vector2(12, 40), Vector2(-14, 44), Vector2(42, 8), Vector2(-8, -36), Vector2(4, -48)]:
		_box(Vector3(at.x, 0, at.y), Vector3(4, 2, 3), Look.COVER)
	# Tall pillars that break up sight lines.
	for at: Vector2 in [Vector2(-18, 10), Vector2(16, 6), Vector2(-14, -20), Vector2(8, -24), Vector2(34, -20), Vector2(-50, -14), Vector2(48, 44)]:
		_box(Vector3(at.x, 0, at.y), Vector3(2, 5, 2), Look.WALL)


func _ruin(x: int, z: int) -> void:
	_box(Vector3(x, 0, z), Vector3(18, 4, 1), Look.WALL)
	_box(Vector3(x, 0, z + 15), Vector3(18, 4, 1), Look.WALL)
	_box(Vector3(x, 0, z + 1), Vector3(1, 4, 5), Look.WALL)
	_box(Vector3(x, 0, z + 9), Vector3(1, 4, 6), Look.WALL)
	_box(Vector3(x + 17, 0, z + 1), Vector3(1, 4, 8), Look.WALL)
	_box(Vector3(x + 17, 0, z + 12), Vector3(1, 4, 3), Look.WALL)
	_box(Vector3(x + 7, 0, z + 6), Vector3(3, 1, 3), Look.COVER)


## corner is the lowest x, y, z of the box.
func _box(corner: Vector3, size: Vector3, look: Look) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var mesh := BoxMesh.new()
	mesh.size = size
	_solid(shape, mesh, corner + size * 0.5, look)


## Ramp whose tall end meets a platform edge at foot. Runs toward +x, or toward -z when along_z.
func _ramp(edge: Vector3, length: float, height: float, wide: float, along_z: bool) -> void:
	var a := Vector3(0, 0, 0)
	var b := Vector3(length, 0, 0)
	var c := Vector3(0, height, 0)
	var side := Vector3(0, 0, wide)
	if along_z:
		b = Vector3(0, 0, -length)
		side = Vector3(wide, 0, 0)
	var shape := ConvexPolygonShape3D.new()
	shape.points = PackedVector3Array([a, b, c, a + side, b + side, c + side])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for v: Vector3 in [c, b, b + side, c, b + side, c + side, a, c, b, a + side, b + side, c + side]:
		tool.add_vertex(v)
	tool.generate_normals()
	_solid(shape, tool.commit(), edge, Look.PLATFORM, true)


func _solid(shape: Shape3D, mesh: Mesh, at: Vector3, look: Look, two_sided: bool = false) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = at
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	var material := _materials[look]
	if two_sided:
		material = material.duplicate()
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	visual.material_override = material
	body.add_child(visual)
	add_child(body)
