class_name DebugTools
extends CanvasLayer
## Overlay and test keys. F9 runs the rendered benchmark that decides Milestone 2's frame rate check.

const SWARM_SIZES: PackedInt32Array = [0, 40, 100, 200, 300]
const HELP := "F1 overlay   F2 spawn 50   F3 clear   F4 swarm size   F5 god mode   F9 benchmark   Esc free mouse"
const BENCH_COUNTS: PackedInt32Array = [200, 300]
const BENCH_WARMUP := 5.0
const BENCH_SECONDS := 20.0

var benchmarking: bool = false

var _sim: Simulation
var _player: PlayerSim
var _text := Label.new()
var _size_index: int = 1
var _frames: PackedFloat32Array
var _result: String = ""
var _bench_stage: int = 0
var _bench_time: float = 0.0
var _bench_frames: PackedFloat32Array
var _old_vsync: DisplayServer.VSyncMode


func setup(sim: Simulation, player: PlayerSim) -> void:
	_sim = sim
	_player = player
	_sim.spawner.target_count = SWARM_SIZES[_size_index]


func _ready() -> void:
	_text.position = Vector2(20, 16)
	_text.add_theme_font_size_override("font_size", 20)
	_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_text.add_theme_constant_override("outline_size", 5)
	add_child(_text)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or _sim == null:
		return
	if benchmarking:
		if key.physical_keycode == KEY_F9:
			_finish("Benchmark cancelled")
		return
	match key.physical_keycode:
		KEY_F1:
			_text.visible = not _text.visible
		KEY_F2:
			for i in 50:
				_sim.spawner.spawn_one(_sim)
		KEY_F3:
			_sim.swarm.clear()
		KEY_F4:
			_size_index = (_size_index + 1) % SWARM_SIZES.size()
			_sim.spawner.target_count = SWARM_SIZES[_size_index]
		KEY_F5:
			_player.invulnerable = not _player.invulnerable
		KEY_F9:
			start_benchmark()


func start_benchmark() -> void:
	benchmarking = true
	_text.visible = true
	_result = "\nBENCHMARK RESULT (%s, %s)" % [RenderingServer.get_video_adapter_name(), DisplayServer.window_get_size()]
	_old_vsync = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_player.invulnerable = true
	_bench_stage = 0
	_begin_stage()


func _begin_stage() -> void:
	_bench_time = 0.0
	_bench_frames = PackedFloat32Array()
	_sim.spawner.target_count = BENCH_COUNTS[_bench_stage]
	_sim.spawner.per_second = 200.0


func _process(delta: float) -> void:
	if _sim == null:
		return
	_frames.append(delta * 1000.0)
	if _frames.size() > 120:
		_frames.remove_at(0)
	if benchmarking:
		_bench(delta)
	if not _text.visible:
		return
	var worst := 0.0
	var total := 0.0
	for f in _frames:
		worst = maxf(worst, f)
		total += f
	var mean := total / _frames.size()
	_text.text = "%d FPS   frame %.1f ms   worst %.1f ms\nswarm %.2f ms   enemies %d / %d   kills %d\ndraw calls %d   director: not built yet%s\n%s%s" % [
		roundi(1000.0 / maxf(mean, 0.001)), mean, worst,
		_sim.swarm_usec / 1000.0, _sim.swarm.count, _sim.spawner.target_count, _sim.kills,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"   GOD MODE" if _player.invulnerable else "",
		"BENCHMARK RUNNING, hands off (F9 cancels)" if benchmarking else HELP, "" if benchmarking else _result]


func _bench(delta: float) -> void:
	_bench_time += delta
	if _bench_time > BENCH_WARMUP:
		_bench_frames.append(delta * 1000.0)
	if _bench_time < BENCH_WARMUP + BENCH_SECONDS:
		return
	_bench_frames.sort()
	var total := 0.0
	for f in _bench_frames:
		total += f
	var n := _bench_frames.size()
	_result += "\n%d enemies: average %.0f FPS, slowest 1%% %.0f FPS (alive at end: %d)" % [
		BENCH_COUNTS[_bench_stage], 1000.0 * n / total, 1000.0 / _bench_frames[mini(int(n * 0.99), n - 1)], _sim.swarm.count]
	_bench_stage += 1
	if _bench_stage < BENCH_COUNTS.size():
		_begin_stage()
	else:
		_finish(_result)
		var file := FileAccess.open("user://benchmark.txt", FileAccess.WRITE)
		if file != null:
			file.store_string(_result.strip_edges())
			_result += "\nsaved to " + ProjectSettings.globalize_path("user://benchmark.txt")
		print(_result)


func _finish(message: String) -> void:
	benchmarking = false
	_result = message if message.begins_with("\n") else "\n" + message
	DisplayServer.window_set_vsync_mode(_old_vsync)
	_player.invulnerable = false
	_sim.spawner.per_second = 25.0
	_sim.spawner.target_count = SWARM_SIZES[_size_index]
	_sim.swarm.clear()
