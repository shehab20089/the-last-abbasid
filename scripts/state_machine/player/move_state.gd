extends PlayerState
## Ground movement at move_speed, camera-relative.
## Analog stick magnitude scales speed naturally via Input.get_vector.

func physics_update(delta: float) -> void:
	var move_input: Vector2 = player.get_move_input()
	if move_input == Vector2.ZERO:
		player.decelerate(delta)
		player.rotate_toward_focus(delta)
		if player.get_horizontal_speed() < 0.1:
			state_machine.transition_to(&"Idle")
		return
	if Input.is_action_pressed(&"sprint") and not player.stamina.is_depleted:
		state_machine.transition_to(&"Sprint")
		return
	player.move_with_input(move_input, player.stats.move_speed, delta)
	player.rotate_toward_focus(delta)

func handle_input(event: InputEvent) -> void:
	if try_start_attack_from_input(event):
		return
	if try_start_block_from_input(event):
		return
	if try_start_dodge_from_input(event):
		return
	if try_start_heal_from_input(event):
		return
