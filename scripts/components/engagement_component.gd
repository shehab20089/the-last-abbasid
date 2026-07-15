class_name EngagementComponent
extends Node
## An enemy's handle on the level's EngagementCoordinator (GDD §11.4).
## Finds the coordinator once via its group; when a level has none (isolated
## component tests), the token is always granted so one-enemy scenes work.

const COORDINATOR_GROUP: StringName = &"engagement_coordinator"

var _coordinator: EngagementCoordinator = null
var _searched: bool = false

func has_token() -> bool:
	var coordinator: EngagementCoordinator = _get_coordinator()
	if coordinator == null:
		return true
	return coordinator.holder() == self

func request() -> bool:
	var coordinator: EngagementCoordinator = _get_coordinator()
	if coordinator == null:
		return true
	return coordinator.request_token(self)

func release() -> void:
	var coordinator: EngagementCoordinator = _get_coordinator()
	if coordinator != null:
		coordinator.release_token(self)

func _exit_tree() -> void:
	release()

func _get_coordinator() -> EngagementCoordinator:
	if not _searched:
		_searched = true
		_coordinator = get_tree().get_first_node_in_group(COORDINATOR_GROUP) as EngagementCoordinator
		if _coordinator == null:
			push_warning("EngagementComponent: no EngagementCoordinator in level; token always granted.")
	return _coordinator
