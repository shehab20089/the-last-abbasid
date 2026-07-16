class_name EnemySpawner
extends Node3D
## Test-level convenience: spawns an enemy at this node's transform and
## respawns it after death so sandbox sessions never run dry. Real levels
## place enemies via encounter design (M5), not this spawner.

@export var enemy_scene: PackedScene
@export var respawn_delay: float = 5.0
@export var auto_spawn: bool = true
## Test arenas respawn on a timer; real levels leave the slain down until a
## checkpoint rest or player respawn resets the region (GDD §7.3, §14.4).
@export var respawn_on_timer: bool = true
## Optional world flag that retires this post for good — once set, resets
## and reloads spawn nothing (a defeated boss stays defeated, §22.13).
@export var defeat_flag: StringName = &""

var _current: EnemyController = null

func _ready() -> void:
	GameSession.enemy_reset_requested.connect(_on_reset_requested)
	if enemy_scene == null:
		push_warning("EnemySpawner: no enemy_scene assigned.")
		return
	if auto_spawn:
		_spawn()

func _spawn() -> void:
	if not is_inside_tree():
		return
	if defeat_flag != &"" and GameSession.get_world_flag(defeat_flag):
		return
	if _current != null and is_instance_valid(_current) and not _current.is_queued_for_deletion():
		return
	var enemy: EnemyController = enemy_scene.instantiate() as EnemyController
	if enemy == null:
		push_error("EnemySpawner: enemy_scene root must be an EnemyController.")
		return
	add_child(enemy)
	enemy.global_transform = global_transform
	enemy.health.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)
	_current = enemy

## True while this post's enemy exists and lives (story gates ask this).
func has_living_enemy() -> bool:
	return _current != null and is_instance_valid(_current) \
			and not _current.is_queued_for_deletion() and not _current.health.is_dead

## The living occupant of this post, or null (the arena director asks).
func current_enemy() -> EnemyController:
	if _current != null and is_instance_valid(_current) and not _current.is_queued_for_deletion():
		return _current
	return null

func _on_enemy_died(_context: DamageContext) -> void:
	if respawn_on_timer:
		get_tree().create_timer(respawn_delay).timeout.connect(_spawn, CONNECT_ONE_SHOT)

## Checkpoint rest / player respawn resets transient enemies (GDD §7.3,
## §14.4): replace whatever exists with a fresh soldier at the post.
func _on_reset_requested() -> void:
	if enemy_scene == null:
		return
	if _current != null and is_instance_valid(_current):
		_current.queue_free()
	_current = null
	_spawn.call_deferred()
