extends PlayerState
## Idle: decelerate to a stop; leave as soon as movement input appears.

func physics_update(delta: float) -> void:
	player.decelerate(delta)
	player.rotate_toward_focus(delta)
	if player.get_move_input() != Vector2.ZERO:
		state_machine.transition_to(&"Move")

func handle_input(event: InputEvent) -> void:
	if try_start_attack_from_input(event):
		return
	if try_start_block_from_input(event):
		return
	if try_start_dodge_from_input(event):
		return
	if try_start_heal_from_input(event):
		return
