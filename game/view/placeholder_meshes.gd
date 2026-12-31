class_name PlaceholderMeshes
extends RefCounted
## PLACEHOLDER models built from boxes. Forward is -Z, feet at y = 0.


## Low, long, six-legged silhouette. Vertex colors are read by swarm_enemy.gdshader.
static func runner() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hide := Color(0, 0, 1.0)
	var dark := Color(0, 0, 0.6)
	_box(tool, Vector3(0, 0.62, 0.1), Vector3(0.5, 0.36, 0.85), hide)
	_box(tool, Vector3(0, 0.8, 0.25), Vector3(0.3, 0.18, 0.6), dark)
	_box(tool, Vector3(0, 0.6, 0.7), Vector3(0.28, 0.24, 0.45), dark)
	_box(tool, Vector3(0, 0.72, -0.5), Vector3(0.32, 0.28, 0.4), hide)
	_box(tool, Vector3(0, 0.82, -0.66), Vector3(0.22, 0.16, 0.18), Color(0, 1, 1))
	_box(tool, Vector3(0.12, 0.56, -0.8), Vector3(0.07, 0.09, 0.32), dark)
	_box(tool, Vector3(-0.12, 0.56, -0.8), Vector3(0.07, 0.09, 0.32), dark)
	var leg := Color(1, 0, 0.75)
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.35, 0.12, 0.55]:
			_box(tool, Vector3(side * 0.42, 0.55, z), Vector3(0.36, 0.09, 0.1), leg)
			_box(tool, Vector3(side * 0.58, 0.28, z), Vector3(0.08, 0.56, 0.08), leg)
	return tool.commit()


## Rifle seen from the player's eye. Muzzle sits at MUZZLE.
const MUZZLE := Vector3(0, 0.035, -0.62)

static func rifle() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var metal := Color(0.1, 0.105, 0.11)
	var frame := Color(0.2, 0.2, 0.17)
	_box(tool, Vector3(0, 0, -0.05), Vector3(0.06, 0.1, 0.42), frame)
	_box(tool, Vector3(0, 0.02, -0.32), Vector3(0.05, 0.065, 0.24), metal)
	_box(tool, Vector3(0, 0.035, -0.5), Vector3(0.026, 0.026, 0.24), metal)
	_box(tool, Vector3(0, -0.12, -0.1), Vector3(0.04, 0.17, 0.075), metal)
	_box(tool, Vector3(0, -0.1, 0.1), Vector3(0.04, 0.13, 0.05), frame)
	_box(tool, Vector3(0, -0.015, 0.24), Vector3(0.045, 0.1, 0.2), frame)
	_box(tool, Vector3(0.017, 0.078, 0.0), Vector3(0.008, 0.045, 0.05), metal)
	_box(tool, Vector3(-0.017, 0.078, 0.0), Vector3(0.008, 0.045, 0.05), metal)
	_box(tool, Vector3(0, 0.07, -0.42), Vector3(0.006, 0.05, 0.012), Color(0.9, 0.4, 0.1))
	return tool.commit()


static func _box(tool: SurfaceTool, at: Vector3, size: Vector3, color: Color) -> void:
	tool.set_color(color)
	for axis in 3:
		for direction: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = direction
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := normal.cross(u)
			tool.set_normal(normal)
			# Godot treats clockwise triangles as front faces.
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				tool.add_vertex(at + (normal + u * corner.x + v * corner.y) * size * 0.5)
