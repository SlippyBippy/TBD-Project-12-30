class_name PlayerCommand
extends RefCounted
## Everything one player asks for in one tick. The only way to control a player.

enum Action { JUMP = 1, SPRINT = 2, CROUCH = 4, FIRE = 8, AIM = 16, RELOAD = 32 }

var player_id: int = 0
var tick: int = 0
## x is right, y is forward. Length is clamped to 1 by the simulation.
var move: Vector2 = Vector2.ZERO
## Radians turned since the last command: x is yaw (left positive), y is pitch (up positive).
var look_delta: Vector2 = Vector2.ZERO
var buttons: int = 0


func pressed(button: Action) -> bool:
	return (buttons & button) != 0


func set_button(button: Action, down: bool) -> void:
	buttons = (buttons | button) if down else (buttons & ~button)
