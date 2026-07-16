extends EnemyState
## Control-loss for enemies: hit reactions and the post-parry punish window.
## Duration arrives in the transition message.

var _time_left: float = 0.0

func enter(message: Dictionary = {}) -> void:
	_time_left = float(message.get("duration", 0.35))
	enemy.rig.play_action(&"flinch", _time_left)

func exit() -> void:
	enemy.rig.clear_action()

func physics_update(delta: float) -> void:
	enemy.decelerate(delta)
	_time_left -= delta
	if _time_left <= 0.0:
		if enemy.perception.has_contact() and not enemy.is_player_gone():
			state_machine.transition_to(&"CombatPosition")
		else:
			state_machine.transition_to(&"ReturnToPost")
