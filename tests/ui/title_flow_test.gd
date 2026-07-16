extends Node
## Bootstrapper: attaches the real test runner directly to the tree root so
## it survives the scene changes the flow under test performs.

const RUNNER_SCRIPT: GDScript = preload("res://tests/ui/title_flow_runner.gd")

func _ready() -> void:
	var runner: Node = RUNNER_SCRIPT.new()
	runner.name = "TitleFlowRunner"
	get_tree().root.add_child.call_deferred(runner)
