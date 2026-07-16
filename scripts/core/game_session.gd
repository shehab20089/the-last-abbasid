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

const TITLE_SCENE: String = "res://scenes/ui/title_screen.tscn"
## Chapter One's playable space (M5 district). A chapter routing table
## replaces this when more chapters exist; the courtyard slice stays as a
## test level.
const GAMEPLAY_SCENE: String = "res://scenes/levels/chapter_01/district.tscn"

var is_paused: bool = false

var chapter_id: StringName = &"sandbox"
var checkpoint_id: StringName = &""
var has_respawn_point: bool = false
var checkpoint_respawn_transform: Transform3D = Transform3D.IDENTITY
var world_flags: Dictionary = {}
var collected_ids: Array[String] = []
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

# --- Session flow (GDD §22.3: start new game and continue) ------------------

func start_new_game() -> void:
	reset_session_state()
	SaveManager.delete_save()
	SceneRouter.change_scene(GAMEPLAY_SCENE)

## Returns false when no valid save exists (§25.3: continue appears only
## with a valid save — the title screen also gates the button).
func continue_from_save() -> bool:
	var data: Dictionary = SaveManager.load_game()
	if data.is_empty():
		return false
	reset_session_state()
	apply_save_data(data)
	SceneRouter.change_scene(GAMEPLAY_SCENE, true)
	return true

func return_to_title() -> void:
	set_paused(false)
	SceneRouter.change_scene(TITLE_SCENE)

func reset_session_state() -> void:
	checkpoint_id = &""
	has_respawn_point = false
	checkpoint_respawn_transform = Transform3D.IDENTITY
	world_flags = {}
	collected_ids = []
	play_time_seconds = 0.0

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

# --- Collectibles (GDD §15.2: collection status can be saved) ----------------

## Saves immediately so a found manuscript survives quitting before a rest.
func collect_item(id: StringName) -> void:
	if is_collected(id):
		return
	collected_ids.append(String(id))
	save_now()

func is_collected(id: StringName) -> bool:
	return collected_ids.has(String(id))

# --- Save data (GDD §22.12 canonical schema) ---------------------------------

func save_now() -> bool:
	return SaveManager.save_game(build_save_data())

## Healing-charge upgrade content grows with its slice.
func build_save_data() -> Dictionary:
	return {
		"chapter_id": String(chapter_id),
		"checkpoint_id": String(checkpoint_id),
		"player": {"healing_upgrade_level": 0},
		"world_flags": world_flags.duplicate(true),
		"collectibles": collected_ids.duplicate(),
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
	collected_ids = []
	var saved_collectibles: Variant = data.get("collectibles", [])
	if saved_collectibles is Array:
		for entry: Variant in saved_collectibles:
			collected_ids.append(str(entry))
	play_time_seconds = float(data.get("play_time_seconds", 0.0))
