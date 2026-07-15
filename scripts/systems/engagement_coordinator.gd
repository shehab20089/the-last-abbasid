class_name EngagementCoordinator
extends Node
## Attack-token owner (GDD §11.4): one primary attacker may commit at a time.
## M3 keeps it minimal — a single token, granted on request when free.
## Secondary pressure slots and rotation heuristics arrive with group combat.

var _holder: EngagementComponent = null

func request_token(component: EngagementComponent) -> bool:
	if component == null:
		return false
	if _holder == null or not is_instance_valid(_holder) or _holder == component:
		_holder = component
		return true
	return false

func release_token(component: EngagementComponent) -> void:
	if _holder == component:
		_holder = null

func holder() -> EngagementComponent:
	return _holder
