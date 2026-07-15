class_name DamageReceiver
extends Node
## Damage resolution owner for one actor (GDD §22.6, §10.5).
## Current M2 scope: validates the strike and applies health damage
## (§10.5 steps 1-2 and 7-9). Block, parry, invulnerability, and
## hit-direction evaluation (steps 3-6) land with the defense-states slice
## by extending receive_hit — callers will not change.

signal hit_received(result: DamageResult)

@export var health_path: NodePath

var _health: HealthComponent = null

func _ready() -> void:
	_health = get_node_or_null(health_path) as HealthComponent
	if _health == null:
		push_error("DamageReceiver: health_path must point at a HealthComponent.")

func receive_hit(context: DamageContext) -> DamageResult:
	if context == null or _health == null:
		return null
	# TODO(M2 defense slice): §10.5 steps 3-6 — invulnerability window,
	# parry state, block angle + guard damage to stamina, before health.
	var result: DamageResult = _health.take_damage(context.damage, context)
	if result != null:
		hit_received.emit(result)
	return result
