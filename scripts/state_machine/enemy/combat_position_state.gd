extends EnemyState
## CombatPosition (GDD §12.3): hold the preferred ring around the player
## instead of blindly chasing the exact position, face the target, and commit
## to an attack only with the engagement token (GDD §11.4), in range, off
## cooldown, and with line of sight (no attacking through obstacles).

var _decision_timer: float = 0.0

func enter(_message: Dictionary = {}) -> void:
	_decision_timer = 0.0
	enemy.engagement.request()

func physics_update(delta: float) -> void:
	if enemy.is_player_gone() or not enemy.perception.has_contact():
		state_machine.transition_to(&"ReturnToPost")
		return
	var distance: float = enemy.distance_to_player()
	if distance > enemy.profile.preferred_distance * 2.5:
		state_machine.transition_to(&"Chase")
		return
	_hold_ring(distance, delta)
	var player: PlayerController = enemy.get_player()
	if player != null:
		enemy.face_point(player.global_position, delta)
	_decision_timer -= delta
	if _decision_timer <= 0.0:
		_decision_timer = enemy.profile.decision_cooldown
		_consider_attack(distance)

func _hold_ring(distance: float, delta: float) -> void:
	var player: PlayerController = enemy.get_player()
	if player == null:
		enemy.decelerate(delta)
		return
	var preferred: float = enemy.profile.preferred_distance
	if absf(distance - preferred) <= 0.5:
		enemy.decelerate(delta)
		return
	var away: Vector3 = enemy.global_position - player.global_position
	away.y = 0.0
	if away.length_squared() < 0.001:
		away = Vector3.BACK
	var ring_point: Vector3 = player.global_position + away.normalized() * preferred
	enemy.navigate_toward(ring_point, enemy.profile.move_speed, delta)

func _consider_attack(distance: float) -> void:
	# §11.3: elites punish careless healing — the drink overrides the attack
	# cooldown and extends commit range (the lunge covers the distance).
	var player: PlayerController = enemy.get_player()
	var punishing_heal: bool = enemy.profile.punishes_healing and player != null \
			and player.state_machine.get_current_state_name() == &"Heal"
	if not enemy.attack_ready() and not punishing_heal:
		return
	var reach: float = enemy.profile.attack_range * (1.75 if punishing_heal else 1.0)
	if distance > reach:
		return
	if not enemy.perception.is_target_visible:
		return
	if not enemy.engagement.request():
		return
	var attack: AttackData = enemy.profile.attack_set.get_primary() if enemy.profile.attack_set != null else null
	if attack == null:
		return
	state_machine.transition_to(&"Attack", {"attack": attack})
