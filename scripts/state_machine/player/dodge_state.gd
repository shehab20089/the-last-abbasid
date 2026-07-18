extends PlayerState
## Directional dodge (GDD §10.2): stamina cost, i-frame window from stats,
## committed motion with a short recovery tail. Collision stays enabled —
## dodging never passes through bodies.

var _direction: Vector3 = Vector3.ZERO
var _time: float = 0.0

func enter(message: Dictionary = {}) -> void:
	var requested: Vector3 = message.get("direction", Vector3.ZERO)
	_time = 0.0
	var is_backstep: bool = requested == Vector3.ZERO
	_direction = player.global_transform.basis.z if is_backstep else requested
	if not player.stamina.try_spend(player.stats.dodge_stamina_cost):
		state_machine.transition_to(&"Idle")
		return
	# Directional dodges turn the body into the dodge; backsteps keep facing.
	if not is_backstep and not player.targeting.is_locked():
		player.face_direction(_direction)
	player.rig.play_action(_pick_clip(is_backstep), player.stats.dodge_duration)

## Unlocked directional dodges rotate the body into the dodge, so the
## forward roll reads right. Locked dodges and backsteps keep facing the
## threat — pick a directional clip (falling back to the roll until the
## visual ships dodge_back/left/right, see RigAnimations.OPTIONAL_CLIPS).
func _pick_clip(is_backstep: bool) -> StringName:
	if not is_backstep and not player.targeting.is_locked():
		return &"dodge_roll"
	var local: Vector3 = player.global_transform.basis.inverse() * _direction
	if local.z > 0.4:  # rig forward is -Z, so +Z is away from facing
		return player.rig.best_clip(&"dodge_back", &"dodge_roll")
	if local.x < -0.4:
		return player.rig.best_clip(&"dodge_left", &"dodge_roll")
	if local.x > 0.4:
		return player.rig.best_clip(&"dodge_right", &"dodge_roll")
	return &"dodge_roll"

func exit() -> void:
	player.defense.invulnerable = false
	player.rig.clear_action()

func physics_update(delta: float) -> void:
	_time += delta
	player.defense.invulnerable = (
		_time >= player.stats.dodge_iframes_start and _time <= player.stats.dodge_iframes_end
	)
	if _time < player.stats.dodge_duration * 0.75:
		player.velocity.x = _direction.x * player.stats.dodge_speed
		player.velocity.z = _direction.z * player.stats.dodge_speed
	else:
		player.decelerate(delta)
	player.rotate_toward_focus(delta)
	if _time >= player.stats.dodge_duration:
		state_machine.transition_to(&"Idle")
