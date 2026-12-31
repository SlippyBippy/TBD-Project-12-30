class_name PlayerView
extends Node3D
## First-person camera and weapon for one local player. Reads the simulation, never writes it.

const HIP := Vector3(0.17, -0.19, -0.36)
const AIMED := Vector3(0.0, -0.1, -0.46)

var base_fov: float = 80.0
var shake_scale: float = 1.0
var camera := Camera3D.new()

var _input: LocalInput
var _weapon := MeshInstance3D.new()
var _flash := OmniLight3D.new()
var _flash_mesh := MeshInstance3D.new()
var _prev_eye: Vector3
var _eye: Vector3
var _shake: float = 0.0
var _kick: float = 0.0
var _kick_speed: float = 0.0
var _bob: float = 0.0
var _dip: float = 0.0
var _sway: Vector2


func setup(player: PlayerSim, input: LocalInput) -> void:
	_input = input
	_eye = player.eye_position()
	_prev_eye = _eye


func _ready() -> void:
	camera.near = 0.03
	camera.far = 400.0
	camera.current = true
	add_child(camera)
	_weapon.mesh = PlaceholderMeshes.rifle()
	var metal := StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.metallic = 0.4
	metal.roughness = 0.5
	_weapon.material_override = metal
	_weapon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(_weapon)
	_flash.position = PlaceholderMeshes.MUZZLE
	_flash.light_color = Color(1.0, 0.72, 0.4)
	_flash.omni_range = 14.0
	_flash.light_energy = 0.0
	_weapon.add_child(_flash)
	var star := SphereMesh.new()
	star.radius = 0.045
	star.height = 0.16
	star.radial_segments = 6
	star.rings = 3
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.85, 0.55)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.7, 0.35)
	glow.emission_energy_multiplier = 6.0
	star.material = glow
	_flash_mesh.mesh = star
	_flash_mesh.position = PlaceholderMeshes.MUZZLE
	_flash_mesh.rotation.x = PI / 2.0
	_flash_mesh.visible = false
	_weapon.add_child(_flash_mesh)


func muzzle_position() -> Vector3:
	return _weapon.global_transform * PlaceholderMeshes.MUZZLE


## Call after every simulation step.
func on_step(player: PlayerSim) -> void:
	_prev_eye = _eye
	_eye = player.eye_position()


func on_event(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.SHOT:
			_kick_speed += 1.9
			_shake = minf(_shake + 0.22, 1.0)
			_flash.light_energy = 5.0
			_flash_mesh.visible = true
			_flash_mesh.rotation.z = randf() * TAU
		SimEvent.Kind.PLAYER_HIT:
			_shake = minf(_shake + 0.6, 1.0)
		SimEvent.Kind.PLAYER_LANDED:
			_dip = minf(event.amount * 0.012, 0.14)
		SimEvent.Kind.PLAYER_RESPAWNED:
			_eye = event.position + Vector3(0, 1.6, 0)
			_prev_eye = _eye


func draw(player: PlayerSim, fraction: float, delta: float) -> void:
	var look := _input.pending_look
	var pitch := clampf(player.pitch + look.y, -PlayerSim.MAX_PITCH, PlayerSim.MAX_PITCH)
	_shake = move_toward(_shake, 0.0, delta * 5.0)
	_dip = move_toward(_dip, 0.0, delta * 0.6)
	var jolt := _shake * _shake * shake_scale * 0.011
	camera.position = _prev_eye.lerp(_eye, fraction) - Vector3(0, _dip, 0)
	camera.rotation = Vector3(pitch + randf_range(-jolt, jolt), player.yaw + look.x + randf_range(-jolt, jolt), randf_range(-jolt, jolt))
	var zoom := lerpf(1.0, player.weapon.def.aim_fov_factor, player.aim)
	camera.fov = base_fov * zoom
	_input.zoom_factor = zoom
	_draw_weapon(player, delta)


func _draw_weapon(player: PlayerSim, delta: float) -> void:
	# Damped spring: kicks back hard, settles fast. Clamped so a slow frame cannot make it explode.
	var dt := minf(delta, 1.0 / 30.0)
	_kick_speed += (-_kick * 520.0 - _kick_speed * 34.0) * dt
	_kick = clampf(_kick + _kick_speed * dt, -0.05, 0.14)
	_flash.light_energy = move_toward(_flash.light_energy, 0.0, delta * 110.0)
	_flash_mesh.visible = _flash.light_energy > 1.5
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	if player.is_on_floor():
		_bob += speed * delta * 1.5
	var steady := 1.0 - player.aim * 0.9
	var bob := Vector3(cos(_bob) * 0.008, -absf(sin(_bob)) * 0.01, 0.0) * (speed / 5.0) * steady
	_sway = _sway.lerp(_input.pending_look * 2.0, 1.0 - exp(-12.0 * delta)).limit_length(0.05)
	var at := HIP.lerp(AIMED, player.aim) + bob + Vector3(_sway.x, -_sway.y, 0.0) * steady
	var tilt := Vector3(_kick * lerpf(1.1, 0.5, player.aim), 0.0, 0.0)
	at.z += _kick * lerpf(1.0, 0.7, player.aim)
	if player.sprinting:
		tilt += Vector3(-0.25, 0.5, 0.0)
		at += Vector3(-0.03, -0.03, 0.0)
	if player.weapon.is_reloading():
		tilt += Vector3(-0.55, 0.15, 0.4)
		at.y -= 0.07
	_weapon.position = _weapon.position.lerp(at, 1.0 - exp(-28.0 * delta))
	_weapon.rotation = _weapon.rotation.lerp(tilt, 1.0 - exp(-22.0 * delta))
	camera.visible = true
	_weapon.visible = player.is_alive()
