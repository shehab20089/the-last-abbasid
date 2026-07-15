class_name ShortcutDoor
extends Area3D
## One-time shortcut gate (GDD §14.1, §22.13, §7.3): opening it sets a
## persistent world flag and saves immediately; the level re-applies the
## flag on load, and the state survives death and respawn. Placeholder
## visual: a stone slab that sinks into the ground.

@export var flag_id: StringName = &"shortcut_open"

@onready var _barrier: StaticBody3D = $Barrier
@onready var _panel: MeshInstance3D = $Barrier/Panel

var is_open: bool = false

func _ready() -> void:
	# §22.13: persistent objects read saved flags after loading.
	if GameSession.get_world_flag(flag_id):
		_apply_open(true)

func get_prompt() -> String:
	return "Open shortcut"

func interact(_player_node: Node) -> void:
	if is_open:
		return
	GameSession.set_world_flag(flag_id, true)
	GameSession.save_now()
	_apply_open(false)

func _apply_open(instant: bool) -> void:
	is_open = true
	_barrier.set_deferred("collision_layer", 0)
	set_deferred("monitorable", false)  # prompt clears; no longer interactable
	if instant:
		_panel.visible = false
		return
	var tween: Tween = create_tween()
	tween.tween_property(_panel, "position:y", _panel.position.y - 3.2, 1.1) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: _panel.visible = false)
