extends EnemyState
## ReturnToPost (GDD §12.1): walk home after losing the player, re-aggro on
## sight, and reset safely at the post (health restored — the classic
## disengage reset, matching the checkpoint enemy-reset philosophy §7.3).

func enter(_message: Dictionary = {}) -> void:
	enemy.engagement.release()

func physics_update(delta: float) -> void:
	if not enemy.is_player_gone() and enemy.perception.is_target_visible:
		state_machine.transition_to(&"Chase")
		return
	var offset: Vector3 = enemy.home_position - enemy.global_position
	offset.y = 0.0
	if offset.length() <= 0.6:
		enemy.decelerate(delta)
		enemy.health.restore_full()
		enemy.reset_poise()
		state_machine.transition_to(&"Guard")
		return
	enemy.navigate_toward(enemy.home_position, enemy.profile.move_speed * 0.8, delta)
