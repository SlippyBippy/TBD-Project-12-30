class_name SpatialHash
extends RefCounted
## Uniform grid of linked lists for finding nearby enemies. Rebuilt from scratch every tick.

var cell_size: float
var origin: Vector2
var width: int
var depth: int
## First entry in each cell, then the next entry after each index. -1 ends a list.
var heads: PackedInt32Array
var nexts: PackedInt32Array


func _init(area: Rect2, cell: float) -> void:
	cell_size = cell
	origin = area.position
	width = ceili(area.size.x / cell)
	depth = ceili(area.size.y / cell)
	heads.resize(width * depth)
	heads.fill(-1)


func rebuild(positions: PackedVector3Array) -> void:
	heads.fill(-1)
	nexts.resize(positions.size())
	var inv := 1.0 / cell_size
	for i in positions.size():
		var p := positions[i]
		var c := clampi(int((p.z - origin.y) * inv), 0, depth - 1) * width + clampi(int((p.x - origin.x) * inv), 0, width - 1)
		nexts[i] = heads[c]
		heads[c] = i


## Indices of all positions within radius (measured on the ground plane).
func query(positions: PackedVector3Array, at: Vector3, radius: float) -> PackedInt32Array:
	var found := PackedInt32Array()
	var x0 := clampi(int((at.x - radius - origin.x) / cell_size), 0, width - 1)
	var x1 := clampi(int((at.x + radius - origin.x) / cell_size), 0, width - 1)
	var z0 := clampi(int((at.z - radius - origin.y) / cell_size), 0, depth - 1)
	var z1 := clampi(int((at.z + radius - origin.y) / cell_size), 0, depth - 1)
	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			var i := heads[z * width + x]
			while i != -1:
				var p := positions[i]
				if Vector2(p.x - at.x, p.z - at.z).length_squared() <= radius * radius:
					found.append(i)
				i = nexts[i]
	return found
