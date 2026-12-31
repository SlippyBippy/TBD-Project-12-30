class_name WeaponDef
extends Resource
## All tuning for one hitscan weapon. Angles are in degrees.

@export var id: StringName
@export var display_name: String

@export_group("Damage")
@export var damage: float = 30.0
@export var weak_point_multiplier: float = 2.0
@export var max_range: float = 200.0
@export var falloff_start: float = 40.0
@export var falloff_end: float = 90.0
@export_range(0.0, 1.0) var falloff_min_factor: float = 0.5
## Speed (m/s) added to a hit enemy, before the enemy's own resistance.
@export var knockback: float = 3.0

@export_group("Firing")
@export var rounds_per_minute: float = 600.0
@export var automatic: bool = true
@export var magazine_size: int = 30
@export var starting_reserve: int = 240
@export var reload_time: float = 2.0
@export var empty_reload_time: float = 2.6

@export_group("Spread")
@export var hip_spread: float = 1.6
@export var aim_spread: float = 0.15
@export var move_spread: float = 1.2
@export var spread_per_shot: float = 0.12
@export var max_bloom: float = 1.2
@export var bloom_recovery: float = 6.0

@export_group("Recoil")
## Kick per shot as (right, up). Shots past the end repeat from recoil_loop_start.
@export var recoil_pattern: PackedVector2Array
@export var recoil_loop_start: int = 0
@export var aim_recoil_factor: float = 0.75
## Degrees per second returned to the player after firing stops.
@export var recoil_recovery: float = 14.0
@export var recoil_recovery_delay: float = 0.12

@export_group("Aim")
@export var aim_fov_factor: float = 0.72
@export var aim_time: float = 0.18


func recoil_for_shot(shot_index: int) -> Vector2:
	var count := recoil_pattern.size()
	if count == 0:
		return Vector2.ZERO
	if shot_index < count:
		return recoil_pattern[shot_index]
	var loop_start := clampi(recoil_loop_start, 0, count - 1)
	return recoil_pattern[loop_start + (shot_index - loop_start) % (count - loop_start)]


func damage_at(distance: float) -> float:
	if falloff_end <= falloff_start:
		return damage
	var t := clampf((distance - falloff_start) / (falloff_end - falloff_start), 0.0, 1.0)
	return damage * lerpf(1.0, falloff_min_factor, t)
