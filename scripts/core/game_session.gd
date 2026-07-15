extends Node
## Autoload `GameSession` — global session state (GDD §22.3).
## Owns pause coordination, the current checkpoint/respawn point, world
## flags, and play time. SaveManager owns the file IO; this class owns what
## gets saved (§22.12 schema) and applies loaded data.

signal pause_state_changed(paused: bool)
signal checkpoint_reached(checkpoint_id: StringName)
## Emitted when transient enemies should reset (GDD §7.3, §14.4):
## on checkpoint rest and on player respawn.
signal enemy_reset_requested

var is_paused: bool = false

var chapter_id: StringName = &"sandbox"
var checkpoint_id: StringName = &""
var has_respawn_point: bool = false
var checkpoint_respawn_transform: Transform3D = Transform3D.IDENTITY
var world_flags: Dictionary = {}
var play_time_seconds: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if not is_paused:
		play_time_seconds += delta

func set_paused(paused: bool) -> void:
	if is_paused == paused:
		return
	is_paused = paused
	get_tree().paused = paused
	pause_state_changed.emit(paused)

func toggle_paused() -> void:
	set_paused(not is_paused)

# --- Checkpoints and world state (GDD §14.4, §22.13) ------------------------

func checkpoint_reached_at(id: StringName, respawn_transform: Transform3D) -> void:
	checkpoint_id = id
	checkpoint_respawn_transform = respawn_transform
	has_respawn_point = true
	checkpoint_reached.emit(id)
	save_now()

func request_enemy_reset() -> void:
	enemy_reset_requested.emit()

func set_world_flag(flag: StringName, value: bool) -> void:
	world_flags[String(flag)] = value

func get_world_flag(flag: StringName) -> bool:
	return bool(world_flags.get(String(flag), false))

# --- Save data (GDD §22.12 canonical schema) ---------------------------------

func save_now() -> bool:
	return SaveManager.save_game(build_save_data())

## Healing-charge and collectible content grows with those slices.
func build_save_data() -> Dictionary:
	return {
		"chapter_id": String(chapter_id),
		"checkpoint_id": String(checkpoint_id),
		"player": {"healing_upgrade_level": 0},
		"world_flags": world_flags.duplicate(true),
		"collectibles": [],
		"play_time_seconds": play_time_seconds,
		"settings_profile_id": "default",
	}

## Applies loaded state. The level resolves checkpoint_id to a respawn
## transform on scene load (continue flow arrives with the M4 menu slice).
func apply_save_data(data: Dictionary) -> void:
	chapter_id = StringName(str(data.get("chapter_id", "sandbox")))
	checkpoint_id = StringName(str(data.get("checkpoint_id", "")))
	var flags: Variant = data.get("world_flags", {})
	world_flags = flags.duplicate(true) if flags is Dictionary else {}
	play_time_seconds = float(data.get("play_time_seconds", 0.0))
