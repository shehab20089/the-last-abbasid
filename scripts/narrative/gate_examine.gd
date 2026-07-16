class_name GateExamine
extends Area3D
## The Captain's gate (GDD §6.4 Beat 5, §13.4): examining it while the elite
## lives gives a hint; once the elite falls, examining UNSEALS it — the slab
## sinks, the label goes dark, the navmesh rebakes so the arena connects,
## and the state persists like every world flag (§22.13). The fight and the
## chapter ending beyond it belong to the CaptainArenaDirector.
## The interaction shape is built in _ready (no per-instance sub-resources).

const GATE_FLAG: StringName = &"captain_gate_open"

@export var elite_spawner_path: NodePath
@export var arena_seal_path: NodePath
@export var seal_label_path: NodePath
@export var nav_region_path: NodePath
@export var hint_lines: PackedStringArray = []
@export var open_lines: PackedStringArray = []
@export var objective_text: String = ""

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
	# §22.13: persistent objects re-apply saved flags after loading.
	if GameSession.get_world_flag(GATE_FLAG):
		_apply_open(true)

func get_prompt() -> String:
	return "Examine the sealed gate"

func interact(_player_node: Node) -> void:
	if GameSession.get_world_flag(GATE_FLAG):
		return
	var spawner: EnemySpawner = get_node_or_null(elite_spawner_path) as EnemySpawner
	if spawner != null and spawner.has_living_enemy():
		NarrativeUi.push(get_tree(), hint_lines)
		return
	GameSession.set_world_flag(GATE_FLAG, true)
	GameSession.save_now()
	NarrativeUi.push(get_tree(), open_lines, objective_text)
	_apply_open(false)

func _apply_open(instant: bool) -> void:
	set_deferred("monitorable", false)  # prompt clears; no longer interactable
	var label: Label3D = get_node_or_null(seal_label_path) as Label3D
	if label != null:
		label.visible = false
	var seal: StaticBody3D = get_node_or_null(arena_seal_path) as StaticBody3D
	if seal != null:
		seal.set_deferred("collision_layer", 0)
		if instant:
			seal.visible = false
		else:
			var tween: Tween = seal.create_tween()
			tween.tween_property(seal, "position:y", seal.position.y - 3.4, 1.4) \
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.tween_callback(func() -> void: seal.visible = false)
	# Reconnect the arena's navmesh island now that the doorway is clear
	# (layer-0 colliders drop out of the bake's collision mask).
	_rebake_navmesh.call_deferred()

func _rebake_navmesh() -> void:
	var nav: NavigationRegion3D = get_node_or_null(nav_region_path) as NavigationRegion3D
	if nav != null:
		nav.bake_navigation_mesh()
