class_name ActorStateMachine
extends Node
## Generic actor state machine (GDD §22.8).
## The owning actor drives it explicitly from `_physics_process` and
## `_unhandled_input`; the machine never processes on its own.

signal state_changed(previous_state: StringName, current_state: StringName)

## Name of the child state to start in. Falls back to the first child state.
@export var initial_state_name: StringName = &""

var current_state: ActorState

var _states: Dictionary = {}

func setup(actor: CharacterBody3D) -> void:
	var first_state: ActorState = null
	for child: Node in get_children():
		var state: ActorState = child as ActorState
		if state == null:
			push_warning("ActorStateMachine: child '%s' is not an ActorState; ignored." % child.name)
			continue
		state.actor = actor
		state.state_machine = self
		_states[StringName(state.name)] = state
		if first_state == null:
			first_state = state
	var starting_state: ActorState = _states.get(initial_state_name, first_state)
	if starting_state == null:
		push_error("ActorStateMachine on '%s': no ActorState children found." % actor.name)
		return
	current_state = starting_state
	current_state.enter()

func physics_update(delta: float) -> void:
	if current_state != null:
		current_state.physics_update(delta)

func handle_input(event: InputEvent) -> void:
	if current_state != null:
		current_state.handle_input(event)

func transition_to(state_name: StringName, message: Dictionary = {}) -> void:
	var next_state: ActorState = _states.get(state_name)
	if next_state == null:
		push_error("ActorStateMachine: unknown state '%s'." % state_name)
		return
	# Re-entering the current state is allowed (attack chains re-enter Attack).
	var previous_name: StringName = current_state.name
	current_state.exit()
	current_state = next_state
	current_state.enter(message)
	state_changed.emit(previous_name, StringName(next_state.name))

func get_current_state_name() -> StringName:
	return current_state.name if current_state != null else &""
