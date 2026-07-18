extends PlayerState
## Attack timeline (GDD §10.2, §10.4): startup -> active -> recovery, all
## timed by AttackData. Stamina is spent on entry (missing/blocked swings
## still cost, §10.2). The next light attack queues only during the active
## and recovery phases — mashing during startup is ignored (§10.1).
## Phase changes are the future animation-event hook points (§20.4).

const PHASE_STARTUP: int = 0
const PHASE_ACTIVE: int = 1
const PHASE_RECOVERY: int = 2

var _attack: AttackData = null
var _chain_index: int = -1
var _phase: int = PHASE_STARTUP
var _phase_time_left: float = 0.0
var _next_queued: bool = false

func enter(message: Dictionary = {}) -> void:
	_attack = message.get("attack") as AttackData
	_chain_index = int(message.get("chain_index", -1))
	_next_queued = false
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
	elif _attack.causes_heavy_hit_reaction:
		# Heavies have no gameplay chain (§10.2) — alternate the visual only.
		clip = player.combat.next_heavy_clip()
	var total: float = _attack.startup_time + _attack.active_time + _attack.recovery_time
	player.rig.play_action(clip, total)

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
	if _phase == PHASE_STARTUP:
		return
	if event.is_action_pressed(&"attack_light") and _has_next_chain_attack():
		_next_queued = true

func _has_next_chain_attack() -> bool:
	return _chain_index >= 0 and player.combat.get_light_attack(_chain_index + 1) != null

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
			if _next_queued and _has_next_chain_attack():
				var next_index: int = _chain_index + 1
				var next_attack: AttackData = player.combat.get_light_attack(next_index)
				if player.combat.can_start(next_attack):
					state_machine.transition_to(&"Attack", {"attack": next_attack, "chain_index": next_index})
					return
			state_machine.transition_to(&"Idle")
