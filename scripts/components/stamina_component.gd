class_name StaminaComponent
extends Node
## Stamina math owner (GDD §22.6, §9.3): validated spending, regeneration
## delay and rate, never negative, no duplicate spending (validate + spend is
## one atomic call). Contains no combat decision logic — states decide what
## costs stamina; this component only enforces the accounting.

signal stamina_changed(current: float, maximum: float)
signal stamina_depleted
## Emitted once when stamina regenerates back to maximum after having
## dropped below it (full-bar semantics).
signal stamina_recovered

@export var max_stamina: float = 100.0
## Stamina restored per second once the regen delay has elapsed.
@export var regen_rate: float = 25.0
## Seconds after the last spend/drain before regeneration starts (GDD §9.3).
@export var regen_delay: float = 0.9

var _current_stamina: float = 0.0
var _regen_cooldown: float = 0.0

var current_stamina: float:
	get:
		return _current_stamina

var is_depleted: bool:
	get:
		return _current_stamina <= 0.0

func _ready() -> void:
	_current_stamina = max_stamina

func _physics_process(delta: float) -> void:
	if _regen_cooldown > 0.0:
		_regen_cooldown = maxf(_regen_cooldown - delta, 0.0)
		return
	if _current_stamina >= max_stamina:
		return
	_current_stamina = minf(_current_stamina + regen_rate * delta, max_stamina)
	stamina_changed.emit(_current_stamina, max_stamina)
	if _current_stamina >= max_stamina:
		stamina_recovered.emit()

func can_afford(cost: float) -> bool:
	return cost > 0.0 and _current_stamina >= cost

## Atomic validate-and-spend for player/enemy actions: the action must not
## start unless the full cost is available (GDD §9.3).
func try_spend(cost: float) -> bool:
	if cost <= 0.0:
		push_warning("StaminaComponent: ignored non-positive cost (%.2f)." % cost)
		return false
	if _current_stamina < cost:
		return false
	_apply_reduction(cost)
	return true

## Forced reduction that may hit zero (e.g. guard damage while blocking,
## GDD §9.3/§10.2). Applies up to the available stamina and returns the
## amount actually drained; hitting zero emits stamina_depleted (guard break).
func drain(amount: float) -> float:
	if amount <= 0.0:
		return 0.0
	var drained: float = minf(amount, _current_stamina)
	if drained > 0.0:
		_apply_reduction(drained)
	return drained

## Checkpoint/respawn restore. Does not emit stamina_recovered (that signal
## is reserved for natural regeneration reaching full).
func restore_full() -> void:
	_current_stamina = max_stamina
	_regen_cooldown = 0.0
	stamina_changed.emit(_current_stamina, max_stamina)

func _apply_reduction(amount: float) -> void:
	var was_positive: bool = _current_stamina > 0.0
	_current_stamina = maxf(_current_stamina - amount, 0.0)
	_regen_cooldown = regen_delay
	stamina_changed.emit(_current_stamina, max_stamina)
	if was_positive and _current_stamina <= 0.0:
		stamina_depleted.emit()
