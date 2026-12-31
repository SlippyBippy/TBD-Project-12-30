extends Node3D
## Connects input -> simulation -> view for the grey-box arena.
## Optional arguments after "--": bot (plays itself), benchmark (runs the rendered benchmark, then quits).

const LOCAL_PLAYER := 0

var sim := Simulation.new()

var _input := LocalInput.new()
var _bot := BotInput.new(LOCAL_PLAYER)
var _bot_plays: bool = false
var _player: PlayerSim
var _swarm_view := SwarmView.new()
var _player_view := PlayerView.new()
var _effects := Effects.new()
var _hud := Hud.new()
var _debug := DebugTools.new()
var _ready_to_run: bool = false
var _quit_after_benchmark: bool = false


func _ready() -> void:
	_add_environment()
	add_child(Arena.new())
	add_child(sim)
	for i in 2:
		await get_tree().physics_frame
	sim.setup(int(Time.get_unix_time_from_system()), load("res://data/factions/aliens.tres"), Arena.AREA, Arena.PLAYER_SPAWNS)
	_player = sim.add_player(LOCAL_PLAYER, load("res://data/weapons/assault_rifle.tres"))
	for node: Node in [_input, _swarm_view, _player_view, _effects, _hud, _debug]:
		add_child(node)
	_swarm_view.setup(sim.faction.enemies)
	_player_view.setup(_player, _input)
	_hud.setup(_player)
	_debug.setup(sim, _player)
	var args := OS.get_cmdline_user_args()
	_bot_plays = args.has("bot")
	if args.has("benchmark"):
		_quit_after_benchmark = true
		_debug.start_benchmark()
	_ready_to_run = true


func _physics_process(delta: float) -> void:
	if not _ready_to_run:
		return
	var human := _input.make_command(sim.tick)
	var use_bot := _bot_plays or _debug.benchmarking
	var commands: Array[PlayerCommand] = [_bot.make_command(sim) if use_bot else human]
	sim.step(commands, delta)
	_player_view.on_step(_player)
	for event in sim.events:
		_present(event)


func _process(delta: float) -> void:
	if not _ready_to_run:
		return
	var fraction := Engine.get_physics_interpolation_fraction()
	_swarm_view.draw(sim.swarm, fraction, delta)
	_player_view.draw(_player, fraction, delta)
	if _quit_after_benchmark and not _debug.benchmarking:
		get_tree().quit()


func _present(event: SimEvent) -> void:
	_swarm_view.on_event(event)
	if event.player_id == LOCAL_PLAYER:
		_player_view.on_event(event)
		_hud.on_event(event)
	match event.kind:
		SimEvent.Kind.SHOT:
			_effects.play(&"shot", -5.0, 0.04)
			_effects.tracer(_player_view.muzzle_position(), event.position + event.direction * event.amount)
		SimEvent.Kind.WORLD_HIT:
			_effects.burst(&"dust", event.position, event.direction)
			_effects.burst(&"spark", event.position, event.direction)
			_effects.play_at(&"world", event.position, -6.0)
		SimEvent.Kind.ENEMY_HIT:
			_effects.burst(&"blood", event.position, -event.direction)
			_effects.play(&"weak" if event.weak_point else &"flesh", -9.0)
		SimEvent.Kind.ENEMY_KILLED:
			_effects.burst(&"gore", event.position + Vector3(0, 0.6, 0), event.direction)
			_effects.play_at(&"kill", event.position, 0.0)
		SimEvent.Kind.ENEMY_ATTACK:
			_effects.play_at(&"screech", event.position, -4.0)
		SimEvent.Kind.PLAYER_HIT:
			_effects.play(&"hurt", -4.0)
		SimEvent.Kind.DRY_FIRE, SimEvent.Kind.RELOAD_START, SimEvent.Kind.RELOAD_DONE:
			_effects.play(&"click", -8.0)


func _add_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.1, 0.11, 0.14)
	sky_material.sky_horizon_color = Color(0.32, 0.27, 0.23)
	sky_material.ground_horizon_color = Color(0.32, 0.27, 0.23)
	sky_material.ground_bottom_color = Color(0.1, 0.09, 0.08)
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.9
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.3, 0.26, 0.22)
	environment.fog_density = 0.009
	environment.glow_enabled = true
	environment.ssao_enabled = true
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 35, 0)
	sun.light_color = Color(1.0, 0.86, 0.7)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
