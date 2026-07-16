extends EnemyState
## Enemy attack timeline: telegraph (tint) through startup, hitbox during
## active frames, committed recovery. Tracking stops after the first part of
## the windup so committed attacks stay honest (GDD §13.5: no unfair
## tracking after commitment).

const PHASE_STARTUP: int = 0
const PHASE_ACTIVE: int = 1
const PHASE_RECOVERY: int = 2

var _attack: AttackData = null
var _phase: int = PHASE_STARTUP
var _phase_time_left: float = 0.0
var _startup_total: float = 0.0

func enter(message: Dictionary = {}) -> void:
	_attack = message.get("attack") as AttackData
	if _attack == null:
		push_error("EnemyAttackState: entered without attack data.")
		state_machine.transition_to(&"CombatPosition")
		return
	_phase = PHASE_STARTUP
	_phase_time_left = _attack.startup_time
	_startup_total = _attack.startup_time
	enemy.set_telegraph(true)
	enemy.set_blade_visible(true)
	var clip: StringName = &"heavy_swing" if _attack.causes_heavy_hit_reaction else &"swing"
	var total: float = _attack.startup_time + _attack.active_time + _attack.recovery_time
	enemy.rig.play_action(clip, total)

func exit() -> void:
	enemy.weapon_hitbox.end_attack()
	enemy.set_telegraph(false)
	enemy.set_blade_visible(false)
	enemy.reset_attack_cooldown()
	enemy.rig.clear_action()
	_attack = null

func physics_update(delta: float) -> void:
	if _attack == null:
		return
	match _phase:
		PHASE_STARTUP:
			# Track only through the first 60% of the windup, then commit.
			if _phase_time_left > _startup_total * 0.4:
				var player: PlayerController = enemy.get_player()
				if player != null:
					enemy.face_point(player.global_position, delta)
			enemy.apply_attack_motion(_attack)
		PHASE_ACTIVE:
			enemy.apply_attack_motion(_attack)
		PHASE_RECOVERY:
			enemy.decelerate(delta)
	_phase_time_left -= delta
	if _phase_time_left <= 0.0:
		_advance_phase()

func _advance_phase() -> void:
	match _phase:
		PHASE_STARTUP:
			_phase = PHASE_ACTIVE
			_phase_time_left = _attack.active_time
			enemy.weapon_hitbox.begin_attack(_attack, enemy)
		PHASE_ACTIVE:
			_phase = PHASE_RECOVERY
			_phase_time_left = _attack.recovery_time
			enemy.weapon_hitbox.end_attack()
			enemy.set_telegraph(false)
		PHASE_RECOVERY:
			state_machine.transition_to(&"CombatPosition")
