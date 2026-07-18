extends PlayerState
## Attack timeline (GDD §10.2, §10.4): startup -> active -> recovery, all
## timed by AttackData. Stamina is spent on entry (missing/blocked swings
## still cost, §10.2). The follow-up queues only inside this attack's combo
## window (AttackData.chain_queue_recovery_only) and only on its own chain's
## button — mashing during startup is ignored (§10.1).
## Phase changes are the future animation-event hook points (§20.4).

const PHASE_STARTUP: int = 0
const PHASE_ACTIVE: int = 1
const PHASE_RECOVERY: int = 2

var _attack: AttackData = null
var _chain: StringName = PlayerCombat.CHAIN_LIGHT
var _chain_index: int = -1
var _phase: int = PHASE_STARTUP
var _phase_time_left: float = 0.0
## The resolved follow-up, captured at queue time (not re-derived later).
var _queued_next: AttackData = null

func enter(message: Dictionary = {}) -> void:
	_attack = message.get("attack") as AttackData
	_chain = message.get("chain", PlayerCombat.CHAIN_LIGHT)
	_chain_index = int(message.get("chain_index", -1))
	_queued_next = null
	if _attack == null:
		push_error("AttackState: entered without attack data.")
		state_machine.transition_to(&"Idle")
		return
	if not player.combat.try_spend_for(_attack):
		state_machine.transition_to(&"Idle")
		return
	_phase = PHASE_STARTUP
	_phase_time_left = _attack.startup_time
	player.combat.set_blade_visible(true)
	var fallback: StringName = &"heavy_swing" if _attack.causes_heavy_hit_reaction else &"swing"
	var clip: StringName = fallback
	if _attack.animation_clip != &"":
		clip = player.rig.best_clip(_attack.animation_clip, fallback)
	var total: float = _attack.startup_time + _attack.active_time + _attack.recovery_time
	# A chain link cross-fades out of the previous swing so the combo reads as
	# one continuous motion; the opener keeps the snappy default so its startup
	# still reads as a distinct commitment (§20.1).
	var blend: float = 0.18 if _chain_index > 0 else -1.0
	player.rig.play_action(clip, total, false, blend)

func exit() -> void:
	player.combat.weapon_hitbox.end_attack()
	player.combat.set_blade_active(false)
	player.combat.set_blade_visible(false)
	player.rig.clear_action()
	_attack = null

func physics_update(delta: float) -> void:
	if _attack == null:
		return
	match _phase:
		PHASE_STARTUP:
			player.rotate_toward_focus(delta)
			_apply_attack_motion()
		PHASE_ACTIVE:
			_apply_attack_motion()
		PHASE_RECOVERY:
			player.decelerate(delta)
	_phase_time_left -= delta
	if _phase_time_left <= 0.0:
		_advance_phase()

func handle_input(event: InputEvent) -> void:
	if _queued_next != null:
		return  # one link may be buffered, never a queue of them
	if not _is_queue_window_open():
		return
	if not event.is_action_pressed(PlayerCombat.chain_action(_chain)):
		return
	_queued_next = player.combat.get_chain_attack(_chain, _chain_index + 1)

## Startup never accepts a follow-up (§10.1 mashing); attacks that demand
## commitment reopen the window only once their active frames have resolved.
func _is_queue_window_open() -> bool:
	if _chain_index < 0:
		return false
	if _attack.chain_queue_recovery_only:
		return _phase == PHASE_RECOVERY
	return _phase == PHASE_ACTIVE or _phase == PHASE_RECOVERY

## Committed forward motion along facing during startup/active (§10.3
## forward_motion); collision still resolves through move_and_slide.
func _apply_attack_motion() -> void:
	if _attack.forward_motion <= 0.0:
		return
	var facing: Vector3 = -player.global_transform.basis.z
	player.velocity.x = facing.x * _attack.forward_motion
	player.velocity.z = facing.z * _attack.forward_motion

func _advance_phase() -> void:
	match _phase:
		PHASE_STARTUP:
			_phase = PHASE_ACTIVE
			_phase_time_left = _attack.active_time
			player.combat.weapon_hitbox.begin_attack(_attack, player)
			player.combat.set_blade_active(true)
		PHASE_ACTIVE:
			_phase = PHASE_RECOVERY
			_phase_time_left = _attack.recovery_time
			player.combat.weapon_hitbox.end_attack()
			player.combat.set_blade_active(false)
		PHASE_RECOVERY:
			if _queued_next != null and player.combat.can_start(_queued_next):
				state_machine.transition_to(&"Attack", {
					"attack": _queued_next,
					"chain": _chain,
					"chain_index": _chain_index + 1,
				})
				return
			state_machine.transition_to(&"Idle")
