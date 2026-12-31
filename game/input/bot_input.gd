class_name BotInput
extends RefCounted
## Plays through commands like a person would. Used by tests and benchmarks.

var player_id: int
var shoots: bool = true


func _init(id: int) -> void:
	player_id = id


func make_command(sim: Simulation) -> PlayerCommand:
	var command := PlayerCommand.new()
	command.player_id = player_id
	command.tick = sim.tick
	var player := sim.players[player_id]
	command.move = Vector2(0.6, 0.0) if (sim.tick / 120) % 2 == 0 else Vector2(-0.6, 0.0)
	var target := _pick_target(sim, player)
	if target < 0:
		command.look_delta.x = 0.02
		return command
	var def := sim.swarm.defs[sim.swarm.types[target]]
	var to := sim.swarm.pos[target] + Vector3(0.0, def.height * 0.5, 0.0) - player.eye_position()
	var want_yaw := atan2(-to.x, -to.z)
	var want_pitch := atan2(to.y, Vector2(to.x, to.z).length())
	var turn := Vector2(angle_difference(player.yaw, want_yaw), want_pitch - player.pitch)
	command.look_delta = turn.limit_length(0.2)
	command.set_button(PlayerCommand.Action.AIM, true)
	command.set_button(PlayerCommand.Action.FIRE, shoots and turn.length() < 0.04)
	return command


func _pick_target(sim: Simulation, player: PlayerSim) -> int:
	var best := -1
	var best_distance := 45.0
	for i in sim.swarm.count:
		var distance := sim.swarm.pos[i].distance_to(player.position)
		if distance < best_distance and sim.has_line_of_sight(player.eye_position(), sim.swarm.pos[i] + Vector3(0.0, 0.6, 0.0)):
			best = i
			best_distance = distance
	return best
