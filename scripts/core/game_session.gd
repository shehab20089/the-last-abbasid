extends Node
## Autoload `GameSession` — global session state (GDD §22.3).
## Owns pause coordination and chapter-flow stubs for now.
## Checkpoint/difficulty state arrives with the checkpoint milestone (M4).

signal pause_state_changed(paused: bool)

var is_paused: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func set_paused(paused: bool) -> void:
	if is_paused == paused:
		return
	is_paused = paused
	get_tree().paused = paused
	pause_state_changed.emit(paused)

func toggle_paused() -> void:
	set_paused(not is_paused)
