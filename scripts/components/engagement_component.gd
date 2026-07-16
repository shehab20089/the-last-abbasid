class_name EngagementComponent
extends Node
## An enemy's handle on the level's EngagementCoordinator (GDD §11.4).
## Finds the coordinator once via its group; when a level has none
## (isolated component tests), the primary is always granted and the
## secondary never is, so one-enemy scenes behave normally.

const COORDINATOR_GROUP: StringName = &"engagement_coordinator"

var _coordinator: EngagementCoordinator = null
var _searched: bool = false

func request_primary() -> bool:
	var coordinator: EngagementCoordinator = _get_coordinator()
	if coordinator == null:
		return true
	return coordinator.request_primary(self)

func release_primary() -> void:
	var coordinator: EngagementCoordinator = _get_coordinator()
	if coordinator != null:
		coordinator.release_primary(self)

func has_primary() -> bool:
	var coordinator: EngagementCoordinator = _get_coordinator()
	if coordinator == null:
		return true
	return coordinator.primary_holder() == self

func request_secondary() -> bool:
	var coordinator: EngagementCoordinator = _get_coordinator()
	if coordinator == null:
		return false
	return coordinator.request_secondary(self)

func release_secondary() -> void:
	var coordinator: EngagementCoordinator = _get_coordinator()
	if coordinator != null:
		coordinator.release_secondary(self)

## Releases both slots (death, disengage, leaving the tree).
func release() -> void:
	release_primary()
	release_secondary()

func _exit_tree() -> void:
	release()

func _get_coordinator() -> EngagementCoordinator:
	if not _searched:
		_searched = true
		_coordinator = get_tree().get_first_node_in_group(COORDINATOR_GROUP) as EngagementCoordinator
		if _coordinator == null:
			push_warning("EngagementComponent: no EngagementCoordinator in level; solo fallback active.")
	return _coordinator
