extends EnemyState
## CombatPosition (GDD §12.3, §11.4): commit as PRIMARY when the token,
## range, cooldown, and line of sight allow; press in close as SECONDARY
## while someone else commits; otherwise circle the ring so nobody stands
## frozen waiting. The primary token is requested only at the moment of
## commitment, so it rotates naturally between fighters.

const SECONDARY_GAP: float = 0.5
const ORBIT_ANGLE: float = 0.5
const ORBIT_SPEED_SCALE: float = 0.55
const RING_TOLERANCE: float = 0.5

var _decision_timer: float = 0.0
var _is_secondary: bool = false

func enter(_message: Dictionary = {}) -> void:
	_decision_timer = 0.0
	_is_secondary = false

func exit() -> void:
	if _is_secondary:
		enemy.engagement.release_secondary()
		_is_secondary = false

func physics_update(delta: float) -> void:
	if enemy.is_player_gone() or not enemy.perception.has_contact():
		state_machine.transition_to(&"ReturnToPost")
		return
	var distance: float = enemy.distance_to_player()
	if distance > enemy.profile.preferred_distance * 2.5:
		state_machine.transition_to(&"Chase")
		return
	var player: PlayerController = enemy.get_player()
	if _is_secondary:
		# Pressure: press in just outside strike reach, circling slowly —
		# never frozen (§11.4). The commit reach below covers the step-in.
		_hold_ring(enemy.profile.attack_range + SECONDARY_GAP, distance, delta, true)
	else:
		# Everyone else circles at the preferred ring (§11.4: no freezing).
		_hold_ring(enemy.profile.preferred_distance, distance, delta, true)
	if player != null:
		enemy.face_point(player.global_position, delta)
	_decision_timer -= delta
	if _decision_timer <= 0.0:
		_decision_timer = enemy.profile.decision_cooldown
		_consider_attack(distance)
		_consider_secondary(distance)

## Ring movement strafes: facing stays on the player (the state re-aims each
## frame below), so telegraphs — and a guarding boss's frontal arc (§13.2) —
## keep pointing at the fight while the body repositions.
func _hold_ring(radius: float, distance: float, delta: float, orbit: bool) -> void:
	var player: PlayerController = enemy.get_player()
	if player == null:
		enemy.decelerate(delta)
		return
	var to_enemy: Vector3 = enemy.global_position - player.global_position
	to_enemy.y = 0.0
	if to_enemy.length_squared() < 0.001:
		to_enemy = Vector3.BACK
	to_enemy = to_enemy.normalized()
	if absf(distance - radius) > RING_TOLERANCE:
		enemy.navigate_toward(player.global_position + to_enemy * radius,
				enemy.profile.move_speed, delta, false)
	elif orbit:
		var orbited: Vector3 = to_enemy.rotated(Vector3.UP, ORBIT_ANGLE * enemy.orbit_direction)
		var orbit_point: Vector3 = player.global_position + orbited * radius
		enemy.navigate_toward(orbit_point, enemy.profile.move_speed * ORBIT_SPEED_SCALE, delta, false)
	else:
		enemy.decelerate(delta)

func _consider_attack(distance: float) -> void:
	# §11.3: elites punish careless healing — the drink overrides the attack
	# cooldown and extends commit range (the lunge covers the distance).
	var player: PlayerController = enemy.get_player()
	var punishing_heal: bool = enemy.profile.punishes_healing and player != null \
			and player.state_machine.get_current_state_name() == &"Heal"
	if not enemy.attack_ready() and not punishing_heal:
		return
	var reach: float = enemy.profile.attack_range
	if punishing_heal:
		reach = enemy.profile.attack_range * 1.75
	elif _is_secondary:
		# The pressure ring sits just outside strike range; the attack's
		# forward lunge covers the step-in when the token rotates here.
		reach = enemy.profile.attack_range + SECONDARY_GAP + RING_TOLERANCE
	if distance > reach:
		return
	if not enemy.perception.is_target_visible:
		return
	if not enemy.engagement.request_primary():
		return
	var attack: AttackData = enemy.choose_attack(distance)
	if attack == null:
		enemy.engagement.release_primary()
		return
	state_machine.transition_to(&"Attack", {"attack": attack})

func _consider_secondary(distance: float) -> void:
	if _is_secondary:
		return
	if not enemy.attack_ready():
		return
	if distance > enemy.profile.preferred_distance * 1.8:
		return
	_is_secondary = enemy.engagement.request_secondary()