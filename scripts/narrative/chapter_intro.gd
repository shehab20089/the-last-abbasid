extends CanvasLayer
## Chapter opening card (GDD §6.4 Beat 1, M5 chapter start): a brief,
## non-blocking title over the first seconds of play, then the opening
## objective. Runs once per save via a world flag; a fresh New Game resets
## the flag, so every new run opens with it.

const INTRO_FLAG: StringName = &"chapter_intro_seen"
const OPENING_OBJECTIVE: String = "Reach the western defenses"

func _ready() -> void:
	layer = 60
	if GameSession.get_world_flag(INTRO_FLAG):
		queue_free()
		return
	GameSession.set_world_flag(INTRO_FLAG, true)
	_play.call_deferred()

func _play() -> void:
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 14)
	root.add_child(box)
	box.add_child(_card("Baghdad, 1258. The city is falling.", 22, Color(0.78, 0.74, 0.66)))
	box.add_child(_card("Chapter One: The Burned Library", 30, Color(0.9, 0.84, 0.68)))
	root.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(root, "modulate:a", 1.0, 0.8)
	tween.tween_interval(3.4)
	tween.tween_property(root, "modulate:a", 0.0, 0.9)
	tween.tween_callback(_finish)

func _finish() -> void:
	NarrativeUi.push(get_tree(), [], OPENING_OBJECTIVE)
	queue_free()

func _card(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = tr(text)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override(&"outline_size", 8)
	return label
