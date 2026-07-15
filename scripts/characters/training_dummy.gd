class_name TrainingDummy
extends StaticBody3D
## Damageable practice target for the combat sandbox (M2).
## Shows health above its head, flashes on hits, leaves the lock-on group on
## death (GDD §8.1 auto-release), and respawns after a short delay so the
## sandbox stays usable without restarting.

const LOCK_ON_GROUP: StringName = &"lock_on_targets"
const FLASH_COLOR: Color = Color(1.0, 0.92, 0.85)
const DEAD_COLOR: Color = Color(0.35, 0.33, 0.32)

@export var respawn_delay: float = 3.0

@onready var health: HealthComponent = $Health

@onready var _mesh: MeshInstance3D = $Mesh
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _label: Label3D = $HealthLabel

var _material: StandardMaterial3D = null
var _base_color: Color = Color.WHITE
var _flash_tween: Tween = null

func _ready() -> void:
	# Instances share scene sub-resources; duplicate so each dummy flashes alone.
	var shared: StandardMaterial3D = _mesh.get_surface_override_material(0) as StandardMaterial3D
	if shared != null:
		_material = shared.duplicate() as StandardMaterial3D
		_mesh.set_surface_override_material(0, _material)
		_base_color = _material.albedo_color
	health.health_changed.connect(_on_health_changed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_on_health_changed(health.current_health, health.max_health)

func _on_health_changed(current: float, maximum: float) -> void:
	_label.text = "%d / %d" % [roundi(current), roundi(maximum)]

func _on_damaged(_result: DamageResult) -> void:
	if _material == null or health.is_dead:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_material.albedo_color = FLASH_COLOR
	_flash_tween = create_tween()
	_flash_tween.tween_property(_material, "albedo_color", _base_color, 0.2)

func _on_died(_context: DamageContext) -> void:
	remove_from_group(LOCK_ON_GROUP)
	_hurtbox.set_deferred("monitorable", false)
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	if _material != null:
		_material.albedo_color = DEAD_COLOR
	_label.text = "DEAD"
	get_tree().create_timer(respawn_delay).timeout.connect(_respawn, CONNECT_ONE_SHOT)

func _respawn() -> void:
	if not is_inside_tree():
		return
	health.restore_full()
	add_to_group(LOCK_ON_GROUP)
	_hurtbox.set_deferred("monitorable", true)
	if _material != null:
		_material.albedo_color = _base_color
