extends PlayerState
## Sprint while movement input and the sprint action are both held.
## Combat recovery restrictions on sprinting arrive with M2 (GDD §8.2).

func physics_update(delta: float) -> void:
	var move_input: Vector2 = player.get_move_input()
	if move_input == Vector2.ZERO or not Input.is_action_pressed(&"sprint"):
		state_machine.transition_to(&"Move")
		return
	player.move_with_input(move_input, player.stats.sprint_speed, delta)
	player.rotate_toward_focus(delta)
