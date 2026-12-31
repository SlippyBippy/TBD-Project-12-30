class_name FlowField
extends RefCounted
## Travel cost from every cell to the nearest target. One field serves the whole swarm.
## Rebuilds are spread over several ticks; readers keep the previous result until the new one is complete.

const UNREACHED := 1 << 29

var grid: NavGrid
var cost: PackedInt32Array
## Cells expanded per advance(). Lower is cheaper per tick but reacts later to moving targets.
var cells_per_tick: int = 700
var rebuilds: int = 0

var _back: PackedInt32Array
var _buckets: Array[PackedInt32Array] = []
var _level: int = 0
var _pending: int = 0
var _running: bool = false
var _built_for: PackedInt32Array


func _init(nav: NavGrid) -> void:
	grid = nav
	cost.resize(nav.heights.size())
	cost.fill(UNREACHED)
	for i in NavGrid.MAX_LINK_COST:
		_buckets.append(PackedInt32Array())


## Keeps the field current for these target cells, doing a limited amount of work.
func update(target_cells: PackedInt32Array) -> void:
	if not _running:
		if target_cells.is_empty() or target_cells == _built_for:
			return
		_begin(target_cells)
		if rebuilds == 0:
			_advance(UNREACHED)
			return
	_advance(cells_per_tick)


func build_now(target_cells: PackedInt32Array) -> void:
	_begin(target_cells)
	_advance(UNREACHED)


func is_reachable(cell: int) -> bool:
	return cost[cell] < UNREACHED


## The neighboring cell to step to, or the same cell when there is nowhere better.
func next_cell(cell: int) -> int:
	var best := cell
	var best_cost := cost[cell]
	var links := grid.links
	var offsets := grid.neighbor_offsets
	var base := cell * 8
	for d in 8:
		var step_cost := links[base + d]
		if step_cost == 0:
			continue
		var n := cell + offsets[d]
		var total := cost[n] + step_cost
		if total <= best_cost and cost[n] < cost[cell]:
			best_cost = total
			best = n
	return best


func _begin(target_cells: PackedInt32Array) -> void:
	_built_for = target_cells.duplicate()
	_back = PackedInt32Array()
	_back.resize(cost.size())
	_back.fill(UNREACHED)
	for bucket in _buckets:
		bucket.clear()
	_level = 0
	_pending = 0
	for cell in target_cells:
		if _back[cell] != 0:
			_back[cell] = 0
			_buckets[0].append(cell)
			_pending += 1
	_running = true


## Dijkstra with a ring of buckets: link costs are small integers, so no heap is needed.
func _advance(budget: int) -> void:
	var links := grid.links
	var offsets := grid.neighbor_offsets
	var back := _back
	var ring := NavGrid.MAX_LINK_COST
	while _pending > 0 and budget > 0:
		var slot := _level % ring
		var bucket := _buckets[slot]
		if bucket.is_empty():
			_level += 1
			continue
		_buckets[slot] = PackedInt32Array()
		_pending -= bucket.size()
		for c in bucket:
			if back[c] != _level:
				continue
			budget -= 1
			for d in 8:
				# Enemies travel n -> c, so read the link in that direction.
				var n := c + offsets[d]
				if n < 0 or n >= back.size():
					continue
				var step_cost := links[n * 8 + (d ^ 1)]
				if step_cost == 0:
					continue
				var total := _level + step_cost
				if total < back[n]:
					back[n] = total
					_buckets[total % ring].append(n)
					_pending += 1
	if _pending == 0:
		cost = _back
		_running = false
		rebuilds += 1
