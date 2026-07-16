extends EnemyState
## Enemy attack timeline: telegraph (tint) through startup, hitbox during
## active frames, committed recovery. Tracking stops after the first part of
## the windup so committed attacks stay honest (GDD §13.5: no unfair
## tracking after commitment). Combos chain through the controller's
## next_combo_attack seam — every link telegraphs through its own startup,
## and non-parryable links warn in the distinct color (§17.4).

const PHASE_STARTUP: int = 0
const PHASE_ACTIVE: int = 1
const PHASE_RECOVERY: int = 2

var _attack: AttackData = null
var _phase: int = PHASE_STARTUP
var _phase_time_left: float = 0.0
var _startup_total: float = 0.0
var _depth: int = 1
var _next_attack: AttackData = null

func enter(message: Dictionary = {}) -> void:
	_attack = message.get("attack") as AttackData
	_depth = int(message.get("depth", 1))
	_next_attack = null
	if _depth > 1:
		# exit() released the token a moment ago (same frame); a combo is
		# one commit, so re-claim it before anyone else can.
		enemy.engagement.request_primary()
	if _attack == null:
		push_error("EnemyAttackState: entered without attack data.")
		state_machine.transition_to(&"CombatPosition")
		return
	_phase = PHASE_STARTUP
	_phase_time_left = _attack.startup_time
	_startup_total = _attack.startup_time
	enemy.set_telegraph(true, _attack.can_be_parried)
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
	# Commit over: free the token so it rotates to the next fighter (§11.4).
	enemy.engagement.release_primary()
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
			enemy.weapon_hitbox.end_attack()
			enemy.set_telegraph(false)
			# Chain decision (§11.3 elites, §13.2 boss families): the
			# controller decides; a chaining link shortens its recovery gap
			# but the follow-up still telegraphs, so it stays readable.
			_next_attack = enemy.next_combo_attack(_attack, _depth)
			_phase_time_left = _attack.recovery_time * (0.35 if _next_attack != null else 1.0)
		PHASE_RECOVERY:
			if _next_attack != null:
				state_machine.transition_to(&"Attack", {
					"attack": _next_attack,
					"depth": _depth + 1,
				})
				return
			state_machine.transition_to(&"CombatPosition")
