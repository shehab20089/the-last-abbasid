class_name EnemySpawner
extends Node3D
## Test-level convenience: spawns an enemy at this node's transform and
## respawns it after death so sandbox sessions never run dry. Real levels
## place enemies via encounter design (M5), not this spawner.

@export var enemy_scene: PackedScene
@export var respawn_delay: float = 5.0
@export var auto_spawn: bool = true

func _ready() -> void:
	if enemy_scene == null:
		push_warning("EnemySpawner: no enemy_scene assigned.")
		return
	if auto_spawn:
		_spawn()

func _spawn() -> void:
	if not is_inside_tree():
		return
	var enemy: EnemyController = enemy_scene.instantiate() as EnemyController
	if enemy == null:
		push_error("EnemySpawner: enemy_scene root must be an EnemyController.")
		return
	add_child(enemy)
	enemy.global_transform = global_transform
	enemy.health.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)

func _on_enemy_died(_context: DamageContext) -> void:
	get_tree().create_timer(respawn_delay).timeout.connect(_spawn, CONNECT_ONE_SHOT)
