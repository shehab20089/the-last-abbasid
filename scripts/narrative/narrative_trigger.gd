class_name NarrativeTrigger
extends Area3D
## One-shot story trigger (GDD §6.4 beats): entering the zone shows short
## subtitle lines and can update the objective banner. Fires once per save
## via a world flag (§22.13 — persisted to disk at the next save point like
## every world flag). The zone shape is built in _ready from zone_extents so
## hand-authored levels stay free of per-instance sub-resources.

@export var trigger_flag: StringName = &"narrative_trigger"
@export var lines: PackedStringArray = []
@export var objective_text: String = ""
@export var zone_extents: Vector3 = Vector3(3, 2, 3)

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

func _on_body_entered(body: Node3D) -> void:
	if GameSession.get_world_flag(trigger_flag):
		return
	if not body.is_in_group(&"player"):
		return
	GameSession.set_world_flag(trigger_flag, true)
	NarrativeUi.push(get_tree(), lines, objective_text)
