class_name SimEvent
extends RefCounted
## Something that happened in a tick. The view turns these into effects and sound.

enum Kind {
	SHOT, DRY_FIRE, RELOAD_START, RELOAD_DONE, WORLD_HIT, ENEMY_HIT, ENEMY_KILLED,
	ENEMY_ATTACK, PLAYER_HIT, PLAYER_DIED, PLAYER_RESPAWNED, PLAYER_JUMPED, PLAYER_LANDED,
}

var kind: Kind
var player_id: int = -1
var enemy_id: int = -1
var enemy_type: int = -1
var position: Vector3
var direction: Vector3
var amount: float = 0.0
var weak_point: bool = false


static func create(event_kind: Kind, player: int = -1, at: Vector3 = Vector3.ZERO) -> SimEvent:
	var event := SimEvent.new()
	event.kind = event_kind
	event.player_id = player
	event.position = at
	return event
