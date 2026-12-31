class_name LocalInput
extends Node
## Turns keyboard and mouse into commands for one local player.

const ACTIONS := {
	"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A, "move_right": KEY_D,
	"jump": KEY_SPACE, "sprint": KEY_SHIFT, "crouch": KEY_CTRL, "reload": KEY_R,
}
const MOUSE_ACTIONS := {"fire": MOUSE_BUTTON_LEFT, "aim": MOUSE_BUTTON_RIGHT}

var player_id: int = 0
## Radians per pixel of mouse travel.
var sensitivity: float = 0.0022
## Scales turning while aiming, set by the view to match its zoom.
var zoom_factor: float = 1.0
## Mouse movement not yet sent. The camera adds this so looking never waits for a tick.
var pending_look: Vector2 = Vector2.ZERO


func _ready() -> void:
	for action: String in ACTIONS:
		var key := InputEventKey.new()
		key.physical_keycode = ACTIONS[action]
		_bind(action, key)
	for action: String in MOUSE_ACTIONS:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_ACTIONS[action]
		_bind(action, button)
	capture_mouse(true)


func capture_mouse(on: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func has_mouse() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func make_command(tick: int) -> PlayerCommand:
	var command := PlayerCommand.new()
	command.player_id = player_id
	command.tick = tick
	command.look_delta = pending_look
	pending_look = Vector2.ZERO
	if not has_mouse():
		return command
	command.move = Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	command.set_button(PlayerCommand.Action.JUMP, Input.is_action_pressed("jump"))
	command.set_button(PlayerCommand.Action.SPRINT, Input.is_action_pressed("sprint"))
	command.set_button(PlayerCommand.Action.CROUCH, Input.is_action_pressed("crouch"))
	command.set_button(PlayerCommand.Action.FIRE, Input.is_action_pressed("fire"))
	command.set_button(PlayerCommand.Action.AIM, Input.is_action_pressed("aim"))
	command.set_button(PlayerCommand.Action.RELOAD, Input.is_action_pressed("reload"))
	return command


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and has_mouse():
		var travel := (event as InputEventMouseMotion).screen_relative
		pending_look -= travel * sensitivity * zoom_factor
	elif event is InputEventMouseButton and event.is_pressed() and not has_mouse():
		capture_mouse(true)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		capture_mouse(false)


func _bind(action: String, event: InputEvent) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
		InputMap.action_add_event(action, event)
