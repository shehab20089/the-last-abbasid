extends EnemyState
## Guard: hold the post (GDD §12.1). Aggro when the player is seen or when
## damaged (perception.alert() is called by the controller's hit routing).

func physics_update(delta: float) -> void:
	enemy.decelerate(delta)
	if enemy.is_player_gone():
		return
	if enemy.perception.is_target_visible or enemy.perception.has_contact():
		state_machine.transition_to(&"Chase")
