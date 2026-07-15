class_name DefenseComponent
extends Node
## Holds an actor's momentary defense state. States write the flags; the
## DamageReceiver reads them during resolution (GDD §22.6, §10.5 steps 4-6).
## Pure state + guard-arc geometry — no combat decisions live here.

signal parried(context: DamageContext)
signal blocked(result: DamageResult)
signal guard_broken(context: DamageContext)

## Frontal arc that normal blocking covers (GDD §10.2: attacks from behind
## bypass the guard).
@export_range(10.0, 360.0) var guard_angle_degrees: float = 120.0

var blocking: bool = false
var parry_window: bool = false
var invulnerable: bool = false

var _actor: Node3D = null

func _ready() -> void:
	_actor = owner as Node3D
	if _actor == null:
		push_error("DefenseComponent: owner must be a Node3D.")

func is_blocking() -> bool:
	return blocking

func is_parry_window_active() -> bool:
	return parry_window

func is_invulnerable() -> bool:
	return invulnerable

func reset_flags() -> void:
	blocking = false
	parry_window = false
	invulnerable = false

## True when the strike falls inside the frontal guard arc.
## `direction` is world-space attacker -> defender (from the DamageContext).
func is_direction_guarded(direction: Vector3) -> bool:
	if _actor == null:
		return false
	var to_attacker: Vector3 = -direction
	to_attacker.y = 0.0
	if to_attacker.length_squared() < 0.0001:
		return true
	var facing: Vector3 = -_actor.global_transform.basis.z
	facing.y = 0.0
	var cos_half_arc: float = cos(deg_to_rad(guard_angle_degrees * 0.5))
	return facing.normalized().dot(to_attacker.normalized()) >= cos_half_arc

func notify_parried(context: DamageContext) -> void:
	parried.emit(context)

func notify_blocked(result: DamageResult) -> void:
	blocked.emit(result)

func notify_guard_broken(context: DamageContext) -> void:
	guard_broken.emit(context)
