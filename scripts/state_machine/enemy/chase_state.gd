extends EnemyState
## Chase: navigate to the last seen player position (GDD §12.3). Enters
## combat positioning near the player; gives up when memory runs out.

func physics_update(delta: float) -> void:
	if enemy.is_player_gone() or not enemy.perception.has_contact():
		state_machine.transition_to(&"ReturnToPost")
		return
	enemy.navigate_toward(enemy.perception.last_seen_position, enemy.profile.move_speed, delta)
	if enemy.perception.is_target_visible \
			and enemy.distance_to_player() <= enemy.profile.preferred_distance + 0.4:
		state_machine.transition_to(&"CombatPosition")
