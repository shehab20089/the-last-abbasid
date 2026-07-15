class_name TargetingComponent
extends Node
## Lock-on foundation (M1): tracks a single target from the `lock_on_targets`
## group and auto-releases when it becomes invalid or too far (GDD §8.1).
## Target cycling, camera framing, and the HUD marker arrive with combat work.

signal target_changed(new_target: Node3D)

const LOCK_ON_GROUP: StringName = &"lock_on_targets"

@export var max_lock_distance: float = 14.0

var current_target: Node3D = null

var _actor: Node3D

func _ready() -> void:
	_actor = owner as Node3D
	if _actor == null:
		push_error("TargetingComponent: owner must be a Node3D.")

func _physics_process(_delta: float) -> void:
	if current_target == null:
		return
	if not is_instance_valid(current_target) \
			or not current_target.is_in_group(LOCK_ON_GROUP) \
			or _distance_to(current_target) > max_lock_distance:
		clear_target()

func is_locked() -> bool:
	return current_target != null

func toggle_lock() -> void:
	if is_locked():
		clear_target()
	else:
		_acquire_nearest_target()

func clear_target() -> void:
	if current_target == null:
		return
	current_target = null
	target_changed.emit(null)

func _acquire_nearest_target() -> void:
	var nearest: Node3D = null
	var nearest_distance: float = max_lock_distance
	for node: Node in get_tree().get_nodes_in_group(LOCK_ON_GROUP):
		var candidate: Node3D = node as Node3D
		if candidate == null:
			continue
		var distance: float = _distance_to(candidate)
		if distance <= nearest_distance:
			nearest = candidate
			nearest_distance = distance
	if nearest != null:
		current_target = nearest
		target_changed.emit(nearest)

func _distance_to(target: Node3D) -> float:
	return _actor.global_position.distance_to(target.global_position)
