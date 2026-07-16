class_name Checkpoint
extends Area3D
## Rest point (GDD §14.4): saves progression, updates the respawn transform,
## restores the player, and resets regional enemies. Never opens a menu.
## Placeholder visual: a brazier ember that brightens once used.
## Healing-charge restore joins when the healing item slice lands.

@export var checkpoint_id: StringName = &"checkpoint"

@onready var _respawn_point: Node3D = $RespawnPoint
@onready var _ember: MeshInstance3D = $Ember

func _ready() -> void:
	# Unique ember material so multiple checkpoints light independently.
	var shared: StandardMaterial3D = _ember.get_surface_override_material(0) as StandardMaterial3D
	if shared != null:
		_ember.set_surface_override_material(0, shared.duplicate())

func get_prompt() -> String:
	return "Rest at checkpoint"

func interact(player_node: Node) -> void:
	var player: PlayerController = player_node as PlayerController
	if player == null:
		return
	GameSession.checkpoint_reached_at(checkpoint_id, _respawn_point.global_transform)
	player.health.restore_full()
	player.stamina.restore_full()
	player.healing.restore_charges()
	GameSession.request_enemy_reset()
	set_lit(true)

func get_respawn_transform() -> Transform3D:
	return _respawn_point.global_transform

func set_lit(lit: bool) -> void:
	var material: StandardMaterial3D = _ember.get_surface_override_material(0) as StandardMaterial3D
	if material != null:
		material.emission_energy_multiplier = 2.4 if lit else 0.8
