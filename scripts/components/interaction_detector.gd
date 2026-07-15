class_name InteractionDetector
extends Area3D
## Player-side interactable scanner — the single interaction interface the
## GDD requires (§9.5): checkpoints, doors, and story objects all go through
## this. An interactable is an Area3D on the Interactable layer, in the
## `interactable` group, exposing `interact(player)` and optionally
## `get_prompt() -> String`.

signal nearest_changed(interactable: Area3D)

var current: Area3D = null

func _ready() -> void:
	monitorable = false
	area_entered.connect(_on_overlap_changed)
	area_exited.connect(_on_overlap_changed)

func try_interact(player: Node) -> bool:
	if current == null or not is_instance_valid(current):
		return false
	current.interact(player)
	return true

func _on_overlap_changed(_area: Area3D) -> void:
	_recompute_nearest()

func _recompute_nearest() -> void:
	var nearest: Area3D = null
	var nearest_distance: float = 1e9
	for area: Area3D in get_overlapping_areas():
		if not area.is_in_group(&"interactable") or not area.has_method("interact"):
			continue
		var distance: float = global_position.distance_to(area.global_position)
		if distance < nearest_distance:
			nearest = area
			nearest_distance = distance
	if nearest != current:
		current = nearest
		nearest_changed.emit(current)
