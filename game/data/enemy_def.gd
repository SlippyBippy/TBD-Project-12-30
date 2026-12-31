class_name EnemyDef
extends Resource
## All tuning for one enemy type.

@export var id: StringName
@export var display_name: String

@export_group("Body")
@export var health: float = 60.0
@export var radius: float = 0.5
@export var height: float = 1.1
## Weak point: a sphere at this height and distance in front of the enemy's center.
@export var weak_point_height: float = 0.8
@export var weak_point_forward: float = 0.6
@export var weak_point_radius: float = 0.25

@export_group("Movement")
@export var speed: float = 7.0
@export_range(0.0, 0.5) var speed_variation: float = 0.15
@export var acceleration: float = 28.0
@export var climb_speed: float = 4.0
@export var separation: float = 1.15
## Closest an enemy's center may get to its target. Keep below attack_range.
@export var standoff: float = 1.4

@export_group("Attack")
@export var attack_damage: float = 9.0
@export var attack_range: float = 1.9
@export var attack_windup: float = 0.28
@export var attack_cooldown: float = 0.9

@export_group("Reaction")
@export var stagger_time: float = 0.12
## 1 takes full knockback, 0 takes none.
@export_range(0.0, 1.0) var knockback_factor: float = 1.0

@export_group("Look")
@export var color: Color = Color(0.35, 0.3, 0.27)
