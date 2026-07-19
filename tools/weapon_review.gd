extends Node3D
## Dev-only: parks the real player (weapons and all) in front of a fixed
## camera and cycles the combat clips, so weapon fit can actually be judged.
## The in-game camera pitch-clamps and orbits, which makes it useless for
## checking whether a sword sits right in a fist. Not shipped.

const PLAYER_SCENE: String = "res://scenes/characters/player/player.tscn"
const CYCLE: Array[StringName] = [
	&"block_pose", &"idle", &"swing", &"heavy_swing",
]
const SECONDS_PER_CLIP: float = 2.2

## Camera presets so the same pose can be judged from several sides.
const VIEWS: Array[Dictionary] = [
	{"name": "front", "pos": Vector3(0.0, 1.25, 2.6)},
	{"name": "right", "pos": Vector3(2.5, 1.25, 0.9)},
	{"name": "left", "pos": Vector3(-2.5, 1.25, 0.9)},
]

var _rig: HumanoidRig = null
var _label: Label = null
var _camera: Camera3D = null
var _index: int = -1
var _view: int = 0
var _time_left: float = 0.0

func _ready() -> void:
	var player: Node = (load(PLAYER_SCENE) as PackedScene).instantiate()
	add_child(player)
	# Freeze gameplay: no gravity, no input, no state machine driving clips.
	player.set_physics_process(false)
	player.set_process_input(false)
	var machine: Node = player.get_node_or_null("StateMachine")
	if machine != null:
		machine.set_physics_process(false)
		machine.set_process(false)
	_rig = player.get_node("VisualRoot/Rig") as HumanoidRig

	_camera = Camera3D.new()
	add_child(_camera)
	_apply_view()

	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, 35, 0)
	key.light_energy = 1.35
	add_child(key)

	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(24, 24)
	_label.add_theme_font_size_override(&"font_size", 26)
	layer.add_child(_label)
	_advance()

func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		_advance()

func _advance() -> void:
	_index += 1
	if _index >= CYCLE.size():
		_index = 0
		_view = (_view + 1) % VIEWS.size()
		_apply_view()
	var clip: StringName = CYCLE[_index]
	_time_left = SECONDS_PER_CLIP
	if _rig == null:
		return
	if clip == &"idle" or clip == &"walk":
		_rig.clear_action()
		_rig.update_locomotion(0.0 if clip == &"idle" else 3.0)
	else:
		_rig.play_action(clip)
	_label.text = "%s   —   %s view" % [clip, VIEWS[_view]["name"]]

func _apply_view() -> void:
	var pos: Vector3 = VIEWS[_view]["pos"]
	_camera.position = pos
	_camera.look_at(Vector3(0, 1.05, 0), Vector3.UP)
