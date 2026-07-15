class_name DamageReceiver
extends Node
## Damage resolution owner for one actor, in the canonical GDD §10.5 order:
## validate -> (duplicates handled by the hitbox) -> hit direction ->
## invulnerability -> parry -> block/guard/stamina -> health -> one result.
## Defense state lives in an optional DefenseComponent; actors without one
## (training dummies) skip the defense steps entirely.

signal hit_received(result: DamageResult)

@export var health_path: NodePath
## Optional: required for guard damage to stamina while blocking (GDD §9.3).
@export var stamina_path: NodePath
## Optional: actors that can defend point this at their DefenseComponent.
@export var defense_path: NodePath

var _health: HealthComponent = null
var _stamina: StaminaComponent = null
var _defense: DefenseComponent = null

func _ready() -> void:
	_health = get_node_or_null(health_path) as HealthComponent
	if _health == null:
		push_error("DamageReceiver: health_path must point at a HealthComponent.")
	_stamina = get_node_or_null(stamina_path) as StaminaComponent
	_defense = get_node_or_null(defense_path) as DefenseComponent

func receive_hit(context: DamageContext) -> DamageResult:
	if context == null or _health == null or _health.is_dead:
		return null
	# §10.5 step 4: invulnerability (dodge i-frames) — the attack misses.
	if _defense != null and _defense.is_invulnerable():
		var missed: DamageResult = _base_result(context)
		missed.was_missed = true
		hit_received.emit(missed)
		return missed
	# Step 5: parry — interrupts the attacker, no damage (GDD §10.2).
	if _defense != null and _defense.is_parry_window_active() and _is_parryable(context):
		var parried_result: DamageResult = _base_result(context)
		parried_result.was_parried = true
		_defense.notify_parried(context)
		hit_received.emit(parried_result)
		return parried_result
	# Step 6: block — frontal arc only; guard damage drains stamina and can
	# break the guard at zero (GDD §10.2 guard break).
	if _defense != null and _defense.is_blocking() and _is_blockable(context) \
			and _defense.is_direction_guarded(context.direction):
		var blocked_result: DamageResult = _base_result(context)
		blocked_result.was_blocked = true
		var guard_damage: float = context.attack.guard_damage if context.attack != null else context.damage
		if _stamina != null:
			blocked_result.stamina_damage = _stamina.drain(guard_damage)
			if _stamina.is_depleted:
				blocked_result.caused_guard_break = true
				_defense.notify_guard_broken(context)
			else:
				_defense.notify_blocked(blocked_result)
		else:
			_defense.notify_blocked(blocked_result)
		hit_received.emit(blocked_result)
		return blocked_result
	# Steps 7-9: apply health damage; HealthComponent emits its own signals.
	var result: DamageResult = _health.take_damage(context.damage, context)
	if result != null:
		hit_received.emit(result)
	return result

func _base_result(context: DamageContext) -> DamageResult:
	var result: DamageResult = DamageResult.new()
	result.context = context
	return result

func _is_parryable(context: DamageContext) -> bool:
	return context.attack == null or context.attack.can_be_parried

func _is_blockable(context: DamageContext) -> bool:
	return context.attack == null or context.attack.can_be_blocked
