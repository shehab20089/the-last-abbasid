class_name GateExamine
extends Area3D
## The sealed Captain's gate (GDD §6.4 Beat 5 hook, M5 chapter ending):
## examining it while the elite lives gives a hint; once the elite falls it
## plays the closing beat and returns to the title. The real Beat 6
## resolution replaces this sequence when the M6 boss lands behind the gate.
## The interaction shape is built in _ready (no per-instance sub-resources).

const ENDING_FLAG: StringName = &"chapter_one_route_held"

@export var elite_spawner_path: NodePath
@export var hint_lines: PackedStringArray = []
@export var ending_lines: PackedStringArray = []

var _playing: bool = false

func _ready() -> void:
	collision_layer = 128  # layer 8 Interactable (§22.10)
	collision_mask = 0
	add_to_group(&"interactable")
	var shape: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = 2.2
	shape.shape = sphere
	shape.position = Vector3(0, 1, 0)
	add_child(shape)

func get_prompt() -> String:
	return "Examine the sealed gate"

func interact(_player_node: Node) -> void:
	if _playing:
		return
	var spawner: EnemySpawner = get_node_or_null(elite_spawner_path) as EnemySpawner
	if spawner != null and spawner.has_living_enemy():
		NarrativeUi.push(get_tree(), hint_lines)
		return
	_playing = true
	GameSession.set_world_flag(ENDING_FLAG, true)
	GameSession.save_now()
	_play_ending()

## The overlay (and its tween) live on the tree root so they survive the
## scene change back to the title; the overlay frees itself at the end.
func _play_ending() -> void:
	var overlay: CanvasLayer = CanvasLayer.new()
	overlay.layer = 90
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(root)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 1)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 16)
	root.add_child(box)
	for line: String in ending_lines:
		var label: Label = Label.new()
		label.text = line
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override(&"font_size", 24)
		label.add_theme_color_override(&"font_color", Color(0.88, 0.83, 0.7))
		box.add_child(label)
	get_tree().root.add_child(overlay)
	root.modulate.a = 0.0
	var tween: Tween = overlay.create_tween()
	tween.tween_property(root, "modulate:a", 1.0, 1.0)
	tween.tween_interval(4.0)
	tween.tween_callback(GameSession.return_to_title)
	tween.tween_interval(0.4)
	tween.tween_property(root, "modulate:a", 0.0, 0.8)
	tween.tween_callback(overlay.queue_free)
