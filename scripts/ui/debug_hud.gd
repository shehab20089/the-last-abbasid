extends CanvasLayer
## M1 debug HUD (GDD Milestone 1 deliverable): FPS, speed, state, joypads.
## Dev-only overlay; the real game HUD is separate later work (GDD §17).

@export var player_path: NodePath

@onready var _fps_label: Label = %FpsLabel
@onready var _speed_label: Label = %SpeedLabel
@onready var _state_label: Label = %StateLabel
@onready var _joypad_label: Label = %JoypadLabel

var _player: PlayerController

func _ready() -> void:
	# Dev-only, and both shipping Chapter One levels instance it unconditionally
	# — so the gate lives here rather than in each level. In an exported build
	# it stays hidden and stops polling instead of showing players an FPS and
	# state readout (GDD §17: the real HUD is PlayerHud).
	if not OS.is_debug_build():
		visible = false
		set_process(false)
		return
	_player = get_node_or_null(player_path) as PlayerController
	if _player == null:
		push_warning("DebugHud: player_path not set; showing FPS only.")
		return
	_player.state_machine.state_changed.connect(_on_state_changed)
	_state_label.text = "State: %s" % _player.state_machine.get_current_state_name()

func _process(_delta: float) -> void:
	_fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	_joypad_label.text = "Joypads: %d" % Input.get_connected_joypads().size()
	if _player != null:
		_speed_label.text = "Speed: %.2f m/s" % _player.get_horizontal_speed()

func _on_state_changed(_previous_state: StringName, current_state: StringName) -> void:
	_state_label.text = "State: %s" % current_state
