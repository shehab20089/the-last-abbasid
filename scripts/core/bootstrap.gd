extends Control
## Milestone 0 bootstrap screen.
## Proves the M0 exit criteria: the project launches error-free, every input
## action is detected (keyboard/mouse now, gamepad when one is connected),
## and the SceneRouter can route into a gameplay scene.

const MOVEMENT_ARENA_SCENE: String = "res://scenes/levels/test_levels/movement_arena.tscn"

const ECHO_ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right",
	&"camera_left", &"camera_right", &"camera_up", &"camera_down",
	&"attack_light", &"attack_heavy", &"block_parry", &"dodge",
	&"sprint", &"interact", &"heal", &"lock_on",
	&"cycle_target_left", &"cycle_target_right", &"pause",
]

@onready var _version_label: Label = %VersionLabel
@onready var _joypad_label: Label = %JoypadLabel
@onready var _held_actions_label: Label = %HeldActionsLabel
@onready var _last_action_label: Label = %LastActionLabel
@onready var _hint_label: Label = %HintLabel

func _ready() -> void:
	var version: Dictionary = Engine.get_version_info()
	var project_version: String = str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	_version_label.text = "Godot %s  |  project %s" % [version.get("string", "?"), project_version]
	if ResourceLoader.exists(MOVEMENT_ARENA_SCENE):
		_hint_label.text = "Press E (Interact) to enter the movement arena"
	else:
		_hint_label.text = "Movement arena not built yet (arrives with Milestone 1)"

func _process(_delta: float) -> void:
	_update_joypad_label()
	_update_held_actions()

func _unhandled_input(event: InputEvent) -> void:
	for action: StringName in ECHO_ACTIONS:
		if event.is_action_pressed(action):
			_last_action_label.text = "Last action: %s" % action
			break
	if event.is_action_pressed(&"interact") and ResourceLoader.exists(MOVEMENT_ARENA_SCENE):
		SceneRouter.change_scene(MOVEMENT_ARENA_SCENE)

func _update_joypad_label() -> void:
	var joypads: Array[int] = Input.get_connected_joypads()
	if joypads.is_empty():
		_joypad_label.text = "Gamepads: none detected (bindings defined; physical check deferred)"
		return
	var names: PackedStringArray = PackedStringArray()
	for device_id: int in joypads:
		names.append(Input.get_joy_name(device_id))
	_joypad_label.text = "Gamepads: %s" % ", ".join(names)

func _update_held_actions() -> void:
	var held: PackedStringArray = PackedStringArray()
	for action: StringName in ECHO_ACTIONS:
		if Input.is_action_pressed(action):
			held.append(action)
	_held_actions_label.text = "Held actions: %s" % (", ".join(held) if not held.is_empty() else "-")
