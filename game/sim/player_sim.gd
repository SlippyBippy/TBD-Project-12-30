class_name PlayerSim
extends CharacterBody3D
## One player's simulated body. Moves only in response to commands.

const WALK_SPEED := 5.0
const SPRINT_SPEED := 7.6
const CROUCH_SPEED := 2.6
const AIM_SPEED := 3.4
const GROUND_ACCEL := 55.0
const AIR_ACCEL := 12.0
const GRAVITY := 18.0
const JUMP_SPEED := 6.2
const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.15
const RADIUS := 0.38
const EYE_BELOW_TOP := 0.14
const MAX_PITCH := deg_to_rad(88.0)
const STAMINA_DRAIN := 0.16
const STAMINA_REGEN := 0.24
const RESPAWN_TIME := 3.0

var id: int
var vitals := Vitals.new()
var weapon: WeaponState
var yaw: float = 0.0
var pitch: float = 0.0
var aim: float = 0.0
var stamina: float = 1.0
var body_height: float = STAND_HEIGHT
var sprinting: bool = false
var invulnerable: bool = false
var respawn_left: float = 0.0
var last_command_tick: int = -1

var _shape: CollisionShape3D
var _capsule: CapsuleShape3D
var _jump_was_down: bool = false
var _exhausted: bool = false


func setup(player_id: int, weapon_def: WeaponDef, at: Vector3) -> void:
	id = player_id
	name = "Player%d" % player_id
	weapon = WeaponState.new(weapon_def)
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.35
	_capsule = CapsuleShape3D.new()
	_capsule.radius = RADIUS
	_shape = CollisionShape3D.new()
	_shape.shape = _capsule
	add_child(_shape)
	_set_height(STAND_HEIGHT)
	position = at


func is_alive() -> bool:
	return vitals.is_alive()


func eye_position() -> Vector3:
	return position + Vector3(0.0, body_height - EYE_BELOW_TOP, 0.0)


func look_direction() -> Vector3:
	return Basis.from_euler(Vector3(pitch, yaw, 0.0)) * Vector3.FORWARD


func respawn(at: Vector3) -> void:
	position = at
	velocity = Vector3.ZERO
	vitals.reset()
	weapon.refill()
	stamina = 1.0
	pitch = 0.0


func step(command: PlayerCommand, dt: float, sim: Simulation) -> void:
	last_command_tick = command.tick
	_look(command, dt)
	_move(command, dt, sim)
	_use_weapon(command, dt, sim)


func _look(command: PlayerCommand, dt: float) -> void:
	var look := command.look_delta
	# Yaw is positive to the left, recoil is positive to the right.
	weapon.absorb_look(Vector2(-rad_to_deg(look.x), rad_to_deg(look.y)))
	_turn(look.x, look.y)
	var settle := weapon.recover(dt)
	_turn(deg_to_rad(settle.x), -deg_to_rad(settle.y))


func _turn(left: float, up: float) -> void:
	yaw = wrapf(yaw + left, -PI, PI)
	pitch = clampf(pitch + up, -MAX_PITCH, MAX_PITCH)


func _move(command: PlayerCommand, dt: float, sim: Simulation) -> void:
	var move := command.move.limit_length(1.0)
	var aiming := command.pressed(PlayerCommand.Action.AIM) and not weapon.is_reloading()
	var crouch := command.pressed(PlayerCommand.Action.CROUCH)
	var height := CROUCH_HEIGHT if crouch or not _can_stand() else STAND_HEIGHT
	_set_height(move_toward(body_height, height, 5.0 * dt))
	var crouched := body_height < STAND_HEIGHT - 0.2

	if stamina <= 0.0:
		_exhausted = true
	elif stamina > 0.3:
		_exhausted = false
	var firing := command.pressed(PlayerCommand.Action.FIRE)
	sprinting = (command.pressed(PlayerCommand.Action.SPRINT) and move.y > 0.3 and not crouched
			and not aiming and not firing and not _exhausted)
	stamina = clampf(stamina + (-STAMINA_DRAIN if sprinting else STAMINA_REGEN) * dt, 0.0, 1.0)
	aim = move_toward(aim, 1.0 if aiming and not sprinting else 0.0, dt / weapon.def.aim_time)

	var speed := WALK_SPEED
	if sprinting:
		speed = SPRINT_SPEED
	elif crouched:
		speed = CROUCH_SPEED
	speed = lerpf(speed, minf(speed, AIM_SPEED), aim)
	var wish := Basis(Vector3.UP, yaw) * Vector3(move.x, 0.0, -move.y) * speed
	var on_floor := is_on_floor()
	var planar := Vector3(velocity.x, 0.0, velocity.z)
	planar = planar.move_toward(wish, (GROUND_ACCEL if on_floor else AIR_ACCEL) * dt)
	velocity.x = planar.x
	velocity.z = planar.z

	var jump := command.pressed(PlayerCommand.Action.JUMP)
	if on_floor and jump and not _jump_was_down:
		velocity.y = JUMP_SPEED
		sim.emit(SimEvent.create(SimEvent.Kind.PLAYER_JUMPED, id, position))
	elif not on_floor:
		velocity.y -= GRAVITY * dt
	_jump_was_down = jump
	var fall_speed := -velocity.y
	move_and_slide()
	if is_on_floor() and not on_floor and fall_speed > 2.0:
		var landed := SimEvent.create(SimEvent.Kind.PLAYER_LANDED, id, position)
		landed.amount = fall_speed
		sim.emit(landed)


func _use_weapon(command: PlayerCommand, dt: float, sim: Simulation) -> void:
	if weapon.advance(dt):
		sim.emit(SimEvent.create(SimEvent.Kind.RELOAD_DONE, id, position))
	var trigger := command.pressed(PlayerCommand.Action.FIRE) and not sprinting
	var result := weapon.pull_trigger(trigger)
	if result == WeaponState.Trigger.FIRED:
		var planar := Vector2(velocity.x, velocity.z).length() / WALK_SPEED
		var spread := weapon.spread(aim, clampf(planar, 0.0, 1.0))
		sim.fire_hitscan(self, spread)
		var kick := weapon.kick(aim)
		_turn(-deg_to_rad(kick.x), deg_to_rad(kick.y))
	elif result == WeaponState.Trigger.DRY:
		sim.emit(SimEvent.create(SimEvent.Kind.DRY_FIRE, id, position))
	var wants_reload := command.pressed(PlayerCommand.Action.RELOAD) or (weapon.magazine == 0 and trigger)
	if wants_reload and weapon.start_reload():
		sim.emit(SimEvent.create(SimEvent.Kind.RELOAD_START, id, position))


func _can_stand() -> bool:
	if body_height >= STAND_HEIGHT:
		return true
	return not test_move(global_transform, Vector3(0.0, STAND_HEIGHT - body_height, 0.0))


func _set_height(value: float) -> void:
	body_height = value
	_capsule.height = value
	_shape.position.y = value * 0.5
