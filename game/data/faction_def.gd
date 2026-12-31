class_name FactionDef
extends Resource
## A group of enemies that can be fielded together, with relative spawn weights.

@export var id: StringName
@export var display_name: String
@export var enemies: Array[EnemyDef]
@export var spawn_weights: PackedFloat32Array


func pick_enemy(rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for weight in spawn_weights:
		total += weight
	var roll := rng.randf() * total
	for i in spawn_weights.size():
		roll -= spawn_weights[i]
		if roll < 0.0:
			return i
	return enemies.size() - 1
