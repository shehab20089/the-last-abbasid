extends EnemyState
## Enemy death: the controller has already removed groups, released the
## engagement token, and disabled hit/hurt areas. The corpse slides to a stop
## and is freed after a short delay.

var _time_left: float = 0.0

func enter(_message: Dictionary = {}) -> void:
	_time_left = EnemyController.CORPSE_SECONDS
	enemy.rig.play_action(&"death_fall", 0.9, true)

func physics_update(delta: float) -> void:
	enemy.decelerate(delta)
	_time_left -= delta
	if _time_left <= 0.0:
		enemy.queue_free()
