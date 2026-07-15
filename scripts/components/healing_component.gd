class_name HealingComponent
extends Node
## The one healing item type (GDD §9.4): limited charges, restored at
## checkpoints and on respawn (§7.3). Amount, duration, and charge count are
## exported data. Charges are transient combat state and are NOT saved —
## checkpoints refill them anyway (§22.12).

signal charges_changed(current: int, maximum: int)

@export var max_charges: int = 3
@export var heal_amount: float = 40.0
@export var use_duration: float = 1.1
## Fraction of use_duration at which the heal lands — this is where the
## animation event will hook in later (GDD §20.4 heal application).
@export_range(0.1, 1.0) var apply_ratio: float = 0.7
## Movement is allowed but slow while drinking (§9.4: healing must not
## instantly cancel everything, and stays interruptible).
@export_range(0.0, 1.0) var move_speed_multiplier: float = 0.35

var _current_charges: int = 0

var current_charges: int:
	get:
		return _current_charges

func _ready() -> void:
	_current_charges = max_charges

func apply_time() -> float:
	return use_duration * apply_ratio

func has_charge() -> bool:
	return _current_charges > 0

func consume_charge() -> bool:
	if _current_charges <= 0:
		return false
	_current_charges -= 1
	charges_changed.emit(_current_charges, max_charges)
	return true

func restore_charges() -> void:
	if _current_charges == max_charges:
		return
	_current_charges = max_charges
	charges_changed.emit(_current_charges, max_charges)
