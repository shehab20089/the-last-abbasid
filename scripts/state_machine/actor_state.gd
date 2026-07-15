class_name ActorState
extends Node
## Base state for actor state machines (GDD §22.8).
## States live as children of an ActorStateMachine; the machine injects
## `actor` and `state_machine` during setup. Only the active state is updated.

var actor: CharacterBody3D
var state_machine: ActorStateMachine

func enter(_message: Dictionary = {}) -> void:
	pass

func exit() -> void:
	pass

func physics_update(_delta: float) -> void:
	pass

func handle_input(_event: InputEvent) -> void:
	pass
