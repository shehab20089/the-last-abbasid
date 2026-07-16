extends PlayerState
## Control-loss reaction shared by the Hit (flinch) and Stagger (guard break)
## state nodes. Duration arrives in the transition message. No inputs are
## processed here — the player cannot act while reacting or hard-staggered
## (GDD M2 exit criterion).

var _time_left: float = 0.0

func enter(message: Dictionary = {}) -> void:
	_time_left = float(message.get("duration", 0.35))
	player.defense.reset_flags()
	player.set_shield_visible(false)
	player.rig.play_action(&"flinch", _time_left)

func exit() -> void:
	player.rig.clear_action()

func physics_update(delta: float) -> void:
	player.decelerate(delta)
	_time_left -= delta
	if _time_left <= 0.0:
		state_machine.transition_to(&"Idle")
