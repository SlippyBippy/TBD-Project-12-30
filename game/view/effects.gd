class_name Effects
extends Node3D
## Pooled particles, tracers and sounds. All PLACEHOLDER quality.

const POOL := 24

var _bursts: Dictionary[StringName, Array] = {}
var _burst_next: Dictionary[StringName, int] = {}
var _tracers: Array[MeshInstance3D] = []
var _tracer_age: PackedFloat32Array
var _tracer_next: int = 0
var _voices: Array[AudioStreamPlayer3D] = []
var _voice_next: int = 0
var _flat: Array[AudioStreamPlayer] = []
var _flat_next: int = 0
var _sounds: Dictionary[StringName, AudioStream] = {}


func _ready() -> void:
	_sounds = {
		&"shot": PlaceholderSounds.shot(), &"flesh": PlaceholderSounds.flesh_hit(),
		&"weak": PlaceholderSounds.weak_hit(), &"kill": PlaceholderSounds.kill(),
		&"world": PlaceholderSounds.world_hit(), &"click": PlaceholderSounds.click(),
		&"hurt": PlaceholderSounds.hurt(), &"screech": PlaceholderSounds.screech(),
	}
	_make_bursts(&"dust", Color(0.5, 0.46, 0.4), 10, 0.45, 4.0, 0.06, false)
	_make_bursts(&"blood", Color(0.62, 0.3, 0.08), 12, 0.45, 5.0, 0.07, false)
	_make_bursts(&"gore", Color(0.5, 0.2, 0.05), 28, 0.7, 7.0, 0.11, false)
	_make_bursts(&"spark", Color(1.0, 0.7, 0.3), 6, 0.2, 9.0, 0.025, true)
	var tracer := BoxMesh.new()
	tracer.size = Vector3(0.025, 0.025, 1.0)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.75, 0.4)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.65, 0.3)
	glow.emission_energy_multiplier = 4.0
	tracer.material = glow
	for i in POOL:
		var streak := MeshInstance3D.new()
		streak.mesh = tracer
		streak.visible = false
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(streak)
		_tracers.append(streak)
		_tracer_age.append(1.0)
		var voice := AudioStreamPlayer3D.new()
		voice.max_distance = 80.0
		voice.unit_size = 8.0
		add_child(voice)
		_voices.append(voice)
	for i in 10:
		var flat := AudioStreamPlayer.new()
		add_child(flat)
		_flat.append(flat)


func _process(delta: float) -> void:
	for i in _tracers.size():
		if _tracers[i].visible:
			_tracer_age[i] += delta
			_tracers[i].visible = _tracer_age[i] < 0.045


func burst(kind: StringName, at: Vector3, direction: Vector3) -> void:
	var pool := _bursts[kind]
	var node: GPUParticles3D = pool[_burst_next[kind]]
	_burst_next[kind] = (_burst_next[kind] + 1) % pool.size()
	node.position = at
	(node.process_material as ParticleProcessMaterial).direction = direction
	node.restart()


func tracer(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 3.0:
		return
	var streak := _tracers[_tracer_next]
	_tracer_age[_tracer_next] = 0.0
	_tracer_next = (_tracer_next + 1) % _tracers.size()
	var forward := (to - from) / length
	var up := Vector3.RIGHT if absf(forward.y) > 0.99 else Vector3.UP
	streak.transform = Transform3D(Basis.looking_at(forward, up).scaled_local(Vector3(1, 1, length - 1.0)), (from + to) * 0.5 + forward * 0.5)
	streak.visible = true


func play(sound: StringName, volume_db: float = 0.0, pitch_spread: float = 0.05) -> void:
	var voice := _flat[_flat_next]
	_flat_next = (_flat_next + 1) % _flat.size()
	_start(voice, sound, volume_db, pitch_spread)


func play_at(sound: StringName, at: Vector3, volume_db: float = 0.0, pitch_spread: float = 0.12) -> void:
	var voice := _voices[_voice_next]
	_voice_next = (_voice_next + 1) % _voices.size()
	voice.position = at
	_start(voice, sound, volume_db, pitch_spread)


func _start(voice: Node, sound: StringName, volume_db: float, pitch_spread: float) -> void:
	voice.set("stream", _sounds[sound])
	voice.set("volume_db", volume_db)
	voice.set("pitch_scale", randf_range(1.0 - pitch_spread, 1.0 + pitch_spread))
	voice.call("play")


func _make_bursts(kind: StringName, color: Color, amount: int, life: float, speed: float, size: float, bright: bool) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * size
	var look := StandardMaterial3D.new()
	look.albedo_color = color
	if bright:
		look.emission_enabled = true
		look.emission = color
		look.emission_energy_multiplier = 5.0
	mesh.material = look
	var pool := []
	for i in 10:
		var motion := ParticleProcessMaterial.new()
		motion.spread = 38.0
		motion.initial_velocity_min = speed * 0.3
		motion.initial_velocity_max = speed
		motion.gravity = Vector3(0, -14, 0)
		motion.scale_min = 0.4
		var node := GPUParticles3D.new()
		node.process_material = motion
		node.draw_pass_1 = mesh
		node.amount = amount
		node.lifetime = life
		node.one_shot = true
		node.explosiveness = 1.0
		node.emitting = false
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		pool.append(node)
	_bursts[kind] = pool
	_burst_next[kind] = 0
