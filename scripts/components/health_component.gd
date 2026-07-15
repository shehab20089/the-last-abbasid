class_name HealthComponent
extends Node
## Health math owner (GDD §22.6): clamps health, prevents duplicate death,
## exposes read-only state, and never chooses animations or audio — listeners
## react to the signals. Defense evaluation (block/parry/i-frames/hit angle)
## is the DamageReceiver's job and happens before this component is called.

signal health_changed(current: float, maximum: float)
signal damaged(result: DamageResult)
signal died(context: DamageContext)

@export var max_health: float = 100.0

var _current_health: float = 0.0
var _is_dead: bool = false

var current_health: float:
	get:
		return _current_health

var is_dead: bool:
	get:
		return _is_dead

func _ready() -> void:
	_current_health = max_health

## Applies already-mitigated damage. Returns the DamageResult, or null when
## the hit was rejected (already dead, or non-positive amount).
func take_damage(amount: float, context: DamageContext = null) -> DamageResult:
	if _is_dead:
		return null
	if amount <= 0.0:
		push_warning("HealthComponent: ignored non-positive damage (%.2f)." % amount)
		return null
	var applied: float = minf(amount, _current_health)
	_current_health = maxf(_current_health - amount, 0.0)
	var result: DamageResult = DamageResult.new()
	result.context = context
	result.health_damage = applied
	result.was_lethal = _current_health <= 0.0
	health_changed.emit(_current_health, max_health)
	damaged.emit(result)
	if result.was_lethal:
		_is_dead = true
		died.emit(context)
	return result

func heal(amount: float) -> void:
	if _is_dead:
		return
	if amount <= 0.0:
		push_warning("HealthComponent: ignored non-positive heal (%.2f)." % amount)
		return
	if _current_health >= max_health:
		return
	_current_health = minf(_current_health + amount, max_health)
	health_changed.emit(_current_health, max_health)

## Checkpoint/respawn restore (GDD §7.3): revives and refills.
func restore_full() -> void:
	_is_dead = false
	_current_health = max_health
	health_changed.emit(_current_health, max_health)
