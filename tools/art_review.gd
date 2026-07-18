extends Node3D
## Dev-only driver: cycles the rigged character through its clips and shows
## the current clip name. Orientation is baked in the source GLB and scale
## comes from the importer's root_scale, so this script sets no transforms.
## Not shipped.

const CYCLE: Array[StringName] = [
	&"idle", &"walk", &"run", &"swing", &"swing_2", &"swing_3", &"heavy_swing",
	&"heavy_swing_2", &"block_pose", &"block_walk", &"dodge_roll",
	&"dodge_back", &"dodge_left", &"dodge_right", &"flinch",
	&"heal_drink", &"death_fall",
]
const SECONDS_PER_CLIP: float = 3.0

var _player: AnimationPlayer = null
var _label: Label = null
var _index: int = -1
var _time_left: float = 0.0

func _ready() -> void:
	var rigged: Node3D = get_node_or_null("C1Rigged") as Node3D
	if rigged != null:
		_player = rigged.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(24, 24)
	_label.add_theme_font_size_override(&"font_size", 30)
	layer.add_child(_label)
	if _player == null:
		_label.text = "C1Rigged has no AnimationPlayer!"
		return
	_advance()

func _process(delta: float) -> void:
	if _player == null:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_advance()

func _advance() -> void:
	_index = (_index + 1) % CYCLE.size()
	var clip: StringName = CYCLE[_index]
	if _player.has_animation(clip):
		_player.play(clip)
		_time_left = SECONDS_PER_CLIP
		_label.text = "NOW PLAYING: %s" % clip
	else:
		_label.text = "MISSING: %s" % clip
		_time_left = 1.0
