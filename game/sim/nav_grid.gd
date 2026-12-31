class_name NavGrid
extends RefCounted
## A height map of the walkable world with precomputed movement costs between cells.
## One height per cell, so stacked floors (bridges, building interiors with roofs) are not supported.

const NO_GROUND := -1000.0
## Opposite directions are paired, so the reverse of d is d ^ 1.
const DX: PackedInt32Array = [1, -1, 0, 0, 1, -1, 1, -1]
const DZ: PackedInt32Array = [0, 0, 1, -1, 1, -1, -1, 1]
## Every link cost stays below this; FlowField relies on it.
const MAX_LINK_COST := 32

var width: int
var depth: int
var cell_size: float
var origin: Vector2
var heights: PackedFloat32Array
## Cost of moving from cell c in direction d is links[c * 8 + d]. 0 means not possible.
var links: PackedByteArray
var neighbor_offsets: PackedInt32Array

var max_step: float = 0.65
var max_climb: float = 2.5
var max_drop: float = 3.4


static func from_heights(map: PackedFloat32Array, cells_wide: int, cell: float, corner: Vector2) -> NavGrid:
	var grid := NavGrid.new()
	grid.width = cells_wide
	@warning_ignore("integer_division")
	grid.depth = map.size() / cells_wide
	grid.cell_size = cell
	grid.origin = corner
	grid.heights = map
	grid._build_links()
	return grid


## Samples the physics world with downward rays. Call after the static bodies are in the space.
static func from_world(space: PhysicsDirectSpaceState3D, area: Rect2, cell: float, mask: int) -> NavGrid:
	var wide := int(area.size.x / cell)
	var deep := int(area.size.y / cell)
	var map := PackedFloat32Array()
	map.resize(wide * deep)
	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = mask
	for z in deep:
		for x in wide:
			var at := area.position + Vector2(x + 0.5, z + 0.5) * cell
			query.from = Vector3(at.x, 100.0, at.y)
			query.to = Vector3(at.x, -100.0, at.y)
			var hit := space.intersect_ray(query)
			map[z * wide + x] = NO_GROUND if hit.is_empty() else (hit["position"] as Vector3).y
	return from_heights(map, wide, cell, area.position)


func cell_at(x: float, z: float) -> int:
	var cx := clampi(int((x - origin.x) / cell_size), 0, width - 1)
	var cz := clampi(int((z - origin.y) / cell_size), 0, depth - 1)
	return cz * width + cx


func center(cell: int) -> Vector3:
	@warning_ignore("integer_division")
	var cz := cell / width
	var cx := cell - cz * width
	return Vector3(origin.x + (cx + 0.5) * cell_size, heights[cell], origin.y + (cz + 0.5) * cell_size)


## True if a straight walk between two points meets no wall, climb or ledge.
func line_walkable(from: Vector3, to: Vector3) -> bool:
	var dx := to.x - from.x
	var dz := to.z - from.z
	var steps := int(sqrt(dx * dx + dz * dz) / (cell_size * 0.5)) + 1
	var last := heights[cell_at(from.x, from.z)]
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var h := heights[cell_at(from.x + dx * t, from.z + dz * t)]
		if absf(h - last) > max_step:
			return false
		last = h
	return true


func _build_links() -> void:
	neighbor_offsets = PackedInt32Array()
	for d in 8:
		neighbor_offsets.append(DZ[d] * width + DX[d])
	links = PackedByteArray()
	links.resize(width * depth * 8)
	for z in depth:
		for x in width:
			var c := z * width + x
			if heights[c] == NO_GROUND:
				continue
			for d in 8:
				links[c * 8 + d] = _link_cost(x, z, d)


func _link_cost(x: int, z: int, d: int) -> int:
	var nx := x + DX[d]
	var nz := z + DZ[d]
	if nx < 0 or nz < 0 or nx >= width or nz >= depth:
		return 0
	var here := heights[z * width + x]
	var there := heights[nz * width + nx]
	if there == NO_GROUND:
		return 0
	var rise := there - here
	if d >= 4:
		# Diagonals need level ground on both sides, so nothing cuts a corner.
		var side_a := heights[z * width + nx]
		var side_b := heights[nz * width + x]
		if absf(rise) > max_step or absf(side_a - here) > max_step or absf(side_b - here) > max_step:
			return 0
		return 7 + _wall_penalty(nx, nz)
	if rise > max_climb or -rise > max_drop:
		return 0
	if rise > max_step:
		return mini(12 + int(rise * 6.0), MAX_LINK_COST - 1)
	return 5 + _wall_penalty(nx, nz)


## Makes cells beside tall obstacles slightly worse, so paths leave room at corners.
func _wall_penalty(x: int, z: int) -> int:
	var here := heights[z * width + x]
	for d in 4:
		var nx := x + DX[d]
		var nz := z + DZ[d]
		if nx < 0 or nz < 0 or nx >= width or nz >= depth or heights[nz * width + nx] - here > max_climb:
			return 3
	return 0
