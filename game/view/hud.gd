class_name Hud
extends CanvasLayer
## Minimal grey-box HUD: crosshair, hit marker, vitals, ammo, damage direction.

var _canvas := Control.new()
var _vitals := Label.new()
var _ammo := Label.new()
var _center := Label.new()
var _player: PlayerSim
var _marker: float = 0.0
var _marker_color := Color.WHITE
var _hurt: float = 0.0
var _hurt_from: Vector3
var _spread: float = 1.0


func _ready() -> void:
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	add_child(_canvas)
	_label(_vitals, Control.PRESET_BOTTOM_LEFT, Vector2(40, -110), 30, HORIZONTAL_ALIGNMENT_LEFT)
	_label(_ammo, Control.PRESET_BOTTOM_RIGHT, Vector2(-440, -110), 38, HORIZONTAL_ALIGNMENT_RIGHT)
	_label(_center, Control.PRESET_CENTER, Vector2(-200, 90), 28, HORIZONTAL_ALIGNMENT_CENTER)


func setup(player: PlayerSim) -> void:
	_player = player


func on_event(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.ENEMY_HIT:
			_marker = 0.12
			_marker_color = Color(1.0, 0.6, 0.2) if event.weak_point else Color.WHITE
		SimEvent.Kind.ENEMY_KILLED:
			_marker = 0.25
			_marker_color = Color(1.0, 0.25, 0.15)
		SimEvent.Kind.PLAYER_HIT:
			_hurt = 0.6
			_hurt_from = event.direction


func _process(delta: float) -> void:
	if _player == null:
		return
	_marker = maxf(_marker - delta, 0.0)
	_hurt = maxf(_hurt - delta, 0.0)
	var w := _player.weapon
	_vitals.text = "ARMOR  %d\nHEALTH %d" % [ceili(_player.vitals.armor), ceili(_player.vitals.health)]
	_ammo.text = "%d / %d" % [w.magazine, w.reserve]
	_center.text = ""
	if not _player.is_alive():
		_center.text = "DOWN - back in %d" % ceili(_player.respawn_left)
	elif w.is_reloading():
		_center.text = "RELOADING"
	var moving := clampf(Vector2(_player.velocity.x, _player.velocity.z).length() / PlayerSim.WALK_SPEED, 0.0, 1.0)
	_spread = w.spread(_player.aim, moving)
	_canvas.queue_redraw()


func _paint() -> void:
	var size := _canvas.size
	var mid := size * 0.5
	if _hurt > 0.0:
		_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.5, 0.03, 0.02, _hurt * 0.35))
		var local := Basis(Vector3.UP, _player.yaw).inverse() * _hurt_from
		var toward := Vector2(local.x, local.z).normalized()
		_canvas.draw_arc(mid, 150.0, toward.angle() - 0.3, toward.angle() + 0.3, 12, Color(1.0, 0.2, 0.1, _hurt * 1.6), 7.0)
	if not _player.is_alive():
		return
	# The gap shows the real spread cone at the current field of view.
	var fov := get_viewport().get_camera_3d().fov if get_viewport().get_camera_3d() else 80.0
	var gap := maxf(tan(deg_to_rad(_spread)) / tan(deg_to_rad(fov * 0.5)) * mid.y, 3.0)
	var tint := Color(0.9, 0.95, 0.9, 0.85 * (1.0 - _player.aim))
	for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		_canvas.draw_line(mid + way * gap, mid + way * (gap + 10.0), tint, 2.0)
	if _marker > 0.0:
		for way: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_canvas.draw_line(mid + way * 9.0, mid + way * 19.0, _marker_color, 3.0)


func _label(label: Label, preset: Control.LayoutPreset, offset: Vector2, font_size: int, align: HorizontalAlignment) -> void:
	label.set_anchors_and_offsets_preset(preset)
	label.position += offset
	label.custom_minimum_size = Vector2(400, 0)
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	_canvas.add_child(label)
