class_name EngagementCoordinator
extends Node
## Attack-token owner (GDD §11.4): one PRIMARY attacker may commit at a
## time; one SECONDARY may press in close; everyone else circles. The
## primary token is held only for the duration of a commit, so each enemy's
## own attack cooldown naturally rotates the token between fighters —
## simple by design (readability, not choreography).

var _primary: EngagementComponent = null
var _secondary: EngagementComponent = null

func request_primary(component: EngagementComponent) -> bool:
	if component == null:
		return false
	if _primary == null or not is_instance_valid(_primary) or _primary == component:
		_primary = component
		if _secondary == component:
			_secondary = null
		return true
	return false

func release_primary(component: EngagementComponent) -> void:
	if _primary == component:
		_primary = null

func request_secondary(component: EngagementComponent) -> bool:
	if component == null or _primary == component:
		return false
	if _secondary == null or not is_instance_valid(_secondary) or _secondary == component:
		_secondary = component
		return true
	return false

func release_secondary(component: EngagementComponent) -> void:
	if _secondary == component:
		_secondary = null

func primary_holder() -> EngagementComponent:
	return _primary

func secondary_holder() -> EngagementComponent:
	return _secondary
