class_name WeaponState
extends RefCounted
## Ammo, fire timing, reload, spread and recoil for one carried weapon.

var def: WeaponDef
var magazine: int
var reserve: int
var reload_left: float = 0.0
var bloom: float = 0.0
## Recoil (degrees: right, up) the weapon will still give back to the player.
var recoverable: Vector2 = Vector2.ZERO
var shot_index: int = 0

var _cooldown: float = 0.0
var _since_shot: float = 10.0
var _trigger_was_down: bool = false


func _init(weapon: WeaponDef) -> void:
	def = weapon
	refill()


func refill() -> void:
	magazine = def.magazine_size
	reserve = def.starting_reserve
	reload_left = 0.0


func is_reloading() -> bool:
	return reload_left > 0.0


## Returns true if a reload began.
func start_reload() -> bool:
	if is_reloading() or magazine >= def.magazine_size or reserve <= 0:
		return false
	reload_left = def.empty_reload_time if magazine == 0 else def.reload_time
	return true


## Advances timers. Returns true on the tick a reload completes.
func advance(dt: float) -> bool:
	# The remainder below zero carries over, so fire rate is exact at any tick length.
	_cooldown = maxf(_cooldown - dt, -dt)
	_since_shot += dt
	bloom = move_toward(bloom, 0.0, def.bloom_recovery * dt)
	if _since_shot > 0.25:
		shot_index = 0
	if not is_reloading():
		return false
	reload_left -= dt
	if reload_left > 0.0:
		return false
	reload_left = 0.0
	var moved := mini(def.magazine_size - magazine, reserve)
	magazine += moved
	reserve -= moved
	return true


enum Trigger { NOTHING, FIRED, DRY }

func pull_trigger(down: bool) -> Trigger:
	var fresh := down and not _trigger_was_down
	_trigger_was_down = down
	if not down or is_reloading() or _cooldown > 0.0:
		return Trigger.NOTHING
	if not def.automatic and not fresh:
		return Trigger.NOTHING
	if magazine <= 0:
		return Trigger.DRY if fresh else Trigger.NOTHING
	magazine -= 1
	_cooldown += 60.0 / def.rounds_per_minute
	_since_shot = 0.0
	return Trigger.FIRED


## Current cone half-angle in degrees.
func spread(aim: float, move_fraction: float) -> float:
	return lerpf(def.hip_spread + def.move_spread * move_fraction, def.aim_spread, aim) + bloom * lerpf(1.0, 0.35, aim)


## Registers the kick of a shot and returns it in degrees (right, up).
func kick(aim: float) -> Vector2:
	var amount := def.recoil_for_shot(shot_index) * lerpf(1.0, def.aim_recoil_factor, aim)
	shot_index += 1
	bloom = minf(bloom + def.spread_per_shot, def.max_bloom)
	recoverable += amount
	return amount


## Player movement against the kick counts as recovery, so a controlled burst does not sink afterwards.
func absorb_look(look: Vector2) -> void:
	if look.y < 0.0:
		recoverable.y = maxf(recoverable.y + look.y, 0.0)
	if signf(look.x) != signf(recoverable.x):
		recoverable.x = move_toward(recoverable.x, 0.0, absf(look.x))


## Returns how far (degrees) the aim should settle back this tick.
func recover(dt: float) -> Vector2:
	if _since_shot < def.recoil_recovery_delay:
		return Vector2.ZERO
	var after := recoverable.move_toward(Vector2.ZERO, def.recoil_recovery * dt)
	var returned := recoverable - after
	recoverable = after
	return returned
