extends PlayerState
## Interruptible heal (GDD §9.4). The charge is consumed on START — an
## interrupted drink wastes it, which is what makes careless healing
## punishable (§11.3 enemies punish healing). The heal itself lands at the
## apply point (future animation event, §20.4); any hit reaction or death
## transition interrupts this state before that moment and the heal is lost.

var _time: float = 0.0
var _applied: bool = false

func enter(_message: Dictionary = {}) -> void:
	_time = 0.0
	_applied = false
	if not player.healing.consume_charge():
		state_machine.transition_to(&"Idle")
		return
	player.rig.play_action(&"heal_drink", player.healing.use_duration)

func exit() -> void:
	player.rig.clear_action()

func physics_update(delta: float) -> void:
	_time += delta
	var move_input: Vector2 = player.get_move_input()
	if move_input == Vector2.ZERO:
		player.decelerate(delta)
	else:
		var heal_walk_speed: float = player.stats.move_speed * player.healing.move_speed_multiplier
		player.move_with_input(move_input, heal_walk_speed, delta)
	player.rotate_toward_focus(delta)
	if not _applied and _time >= player.healing.apply_time():
		_applied = true
		player.health.heal(player.healing.heal_amount)
		player.flash_heal()
	if _time >= player.healing.use_duration:
		state_machine.transition_to(&"Idle")
