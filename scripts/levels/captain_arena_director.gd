class_name CaptainArenaDirector
extends Area3D
## Runs the boss encounter framing (GDD §13.4, §17.1, §6.4 Beat 6): crossing
## into the arena raises the boss health bar while the Captain lives; his
## death retires the post for good (world flag, §22.13), then the chapter's
## real ending plays — survivors and manuscripts out, fade, title. The entry
## zone shape is built in _ready (no per-instance sub-resources).

const DEFEAT_FLAG: StringName = &"captain_defeated"
const ENDING_DELAY_SECONDS: float = 2.4

@export var boss_spawner_path: NodePath
@export var zone_extents: Vector3 = Vector3(3, 2, 1.25)
@export var ending_lines: PackedStringArray = []

var _ending_started: bool = false

func _ready() -> void:
	collision_layer = 512  # layer 10 Trigger (§22.10)
	collision_mask = 2  # layer 2 PlayerBody
	monitorable = false
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = zone_extents * 2.0
	shape.shape = box
	shape.position = Vector3(0, zone_extents.y, 0)
	add_child(shape)
	body_entered.connect(_on_body_entered)
	GameSession.enemy_reset_requested.connect(_on_enemy_reset)

## Arena entry: raise the bar for a living Captain (§17.1 boss health when
## active). Re-entries re-wire it to the current spawn.
func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group(&"player"):
		return
	var spawner: EnemySpawner = get_node_or_null(boss_spawner_path) as EnemySpawner
	if spawner == null or not spawner.has_living_enemy():
		return
	var boss: EnemyController = spawner.current_enemy()
	_hud_call(&"show_boss_bar", [boss.profile.display_name, boss.health])
	if not boss.health.died.is_connected(_on_boss_died):
		boss.health.died.connect(_on_boss_died, CONNECT_ONE_SHOT)

## Rest/respawn respawns a living boss fresh; drop the stale bar.
func _on_enemy_reset() -> void:
	_hud_call(&"hide_boss_bar", [])

func _on_boss_died(_context: DamageContext) -> void:
	if _ending_started:
		return
	_ending_started = true
	_hud_call(&"hide_boss_bar", [])
	GameSession.set_world_flag(DEFEAT_FLAG, true)
	GameSession.save_now()
	_play_ending()

## Beat 6 (§6.4): preservation, not victory. The overlay (and its tween)
## live on the tree root so they survive the scene change back to the title;
## the overlay frees itself at the end.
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
		label.text = tr(line)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override(&"font_size", 24)
		label.add_theme_color_override(&"font_color", Color(0.88, 0.83, 0.7))
		box.add_child(label)
	get_tree().root.add_child(overlay)
	root.modulate.a = 0.0
	var tween: Tween = overlay.create_tween()
	tween.tween_interval(ENDING_DELAY_SECONDS)  # let the death fall land
	tween.tween_property(root, "modulate:a", 1.0, 1.2)
	tween.tween_interval(4.6)
	tween.tween_callback(GameSession.return_to_title)
	tween.tween_interval(0.4)
	tween.tween_property(root, "modulate:a", 0.0, 0.8)
	tween.tween_callback(overlay.queue_free)

func _hud_call(method: StringName, args: Array) -> void:
	var hud: Node = get_tree().get_first_node_in_group(&"narrative_ui")
	if hud != null:
		hud.callv(method, args)
