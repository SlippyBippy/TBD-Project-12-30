class_name Vitals
extends RefCounted
## Health and armor. Armor absorbs damage before health.

var max_health: float
var max_armor: float
var health: float
var armor: float


func _init(health_cap: float = 100.0, armor_cap: float = 50.0) -> void:
	max_health = health_cap
	max_armor = armor_cap
	reset()


func reset() -> void:
	health = max_health
	armor = max_armor


func is_alive() -> bool:
	return health > 0.0


## Applies damage and returns how much was actually taken.
func take_damage(amount: float) -> float:
	if amount <= 0.0 or not is_alive():
		return 0.0
	var absorbed := minf(armor, amount)
	armor -= absorbed
	var lost := minf(health, amount - absorbed)
	health -= lost
	return absorbed + lost
