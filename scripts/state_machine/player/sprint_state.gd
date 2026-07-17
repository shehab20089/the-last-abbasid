extends PlayerState
## Sprint while movement input and sprint intent are both active (§18:
## intent is the held action, or the armed toggle in toggle mode).
## Sprinting drains stamina (GDD §9.3) and ends at depletion.
## Combat recovery restrictions on sprinting arrive later (GDD §8.2).

func physics_update(delta: float) -> void:
	var move_input: Vector2 = player.get_move_input()
	if move_input == Vector2.ZERO or not player.wants_sprint() or player.stamina.is_depleted:
		state_machine.transition_to(&"Move")
		return
	player.stamina.drain(player.stats.sprint_stamina_cost_per_second * delta)
	player.move_with_input(move_input, player.stats.sprint_speed, delta)
	player.rotate_toward_focus(delta)

## Any exit — stopping, attacking, staggering — disarms a §18 sprint
## toggle, so sprinting again is always an explicit re-tap.
func exit() -> void:
	player.clear_sprint_toggle()

func handle_input(event: InputEvent) -> void:
	if try_start_attack_from_input(event):
		return
	if try_start_block_from_input(event):
		return
	if try_start_dodge_from_input(event):
		return
