extends Node
## Autoload `GameSettings` — player-facing settings (GDD §17.3 foundation):
## volumes, camera sensitivity, invert Y, fullscreen, VSync, subtitles
## (§18: on/off + size). Stored in user://settings.cfg, deliberately
## separate from the gameplay save (§25.3). Camera shake, vibration,
## resolution, and remapping join when their systems exist.

signal settings_changed

const SETTINGS_PATH: String = "user://settings.cfg"
const SECTION: String = "settings"

var master_volume: float = 1.0
var effects_volume: float = 1.0
var dialogue_volume: float = 1.0
var ambience_volume: float = 1.0
var mouse_sensitivity_scale: float = 1.0
var stick_sensitivity_scale: float = 1.0
var invert_y: bool = false
var fullscreen: bool = false
var vsync: bool = true
## Subtitles (§17.3, §18): on by default; size is a scale on the HUD's
## authored subtitle font size.
var subtitles_enabled: bool = true
var subtitle_scale: float = 1.0
## Input accessibility (§18 hold-or-toggle): defaults match the original
## behavior — sprint is hold, lock-on is toggle.
var sprint_toggle: bool = false
var lock_on_hold: bool = false
## Windowed-mode resolution (§17.3). ZERO = project default (the window is
## never touched); fullscreen always uses the screen's native size, and the
## chosen size re-applies when leaving fullscreen.
var resolution: Vector2i = Vector2i.ZERO

const SUPPORTED_RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900),
	Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160),
]

const SUBTITLE_SCALE_MIN: float = 0.8
const SUBTITLE_SCALE_MAX: float = 1.6
## Localization foundation (§21.3, M6): en ships; ar strings join after the
## §5.2 language review. Config-file settable; the visible picker ships with
## reviewed content.
var locale: String = "en"

const SUPPORTED_LOCALES: Array[String] = ["en", "ar"]

func _ready() -> void:
	load_settings()
	apply_all()

# --- Setters (apply live, persist immediately) -------------------------------

func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_apply_bus_volume(&"Master", master_volume)
	_persist()

func set_effects_volume(value: float) -> void:
	effects_volume = clampf(value, 0.0, 1.0)
	_apply_bus_volume(&"Effects", effects_volume)
	_persist()

func set_dialogue_volume(value: float) -> void:
	dialogue_volume = clampf(value, 0.0, 1.0)
	_apply_bus_volume(&"Dialogue", dialogue_volume)
	_persist()

func set_ambience_volume(value: float) -> void:
	ambience_volume = clampf(value, 0.0, 1.0)
	_apply_bus_volume(&"Ambience", ambience_volume)
	_persist()

func set_mouse_sensitivity_scale(value: float) -> void:
	mouse_sensitivity_scale = clampf(value, 0.2, 3.0)
	_persist()

func set_stick_sensitivity_scale(value: float) -> void:
	stick_sensitivity_scale = clampf(value, 0.2, 3.0)
	_persist()

func set_invert_y(value: bool) -> void:
	invert_y = value
	_persist()

func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_window_mode()
	if not fullscreen:
		_apply_resolution()  # leaving fullscreen restores the chosen size
	_persist()

func set_resolution(value: Vector2i) -> void:
	if value != Vector2i.ZERO and not SUPPORTED_RESOLUTIONS.has(value):
		push_warning("GameSettings: unsupported resolution %s ignored." % value)
		return
	resolution = value
	_apply_resolution()
	_persist()

func set_vsync(value: bool) -> void:
	vsync = value
	_apply_vsync()
	_persist()

func set_subtitles_enabled(value: bool) -> void:
	subtitles_enabled = value
	_persist()

func set_subtitle_scale(value: float) -> void:
	subtitle_scale = clampf(value, SUBTITLE_SCALE_MIN, SUBTITLE_SCALE_MAX)
	_persist()

func set_sprint_toggle(value: bool) -> void:
	sprint_toggle = value
	_persist()

func set_lock_on_hold(value: bool) -> void:
	lock_on_hold = value
	_persist()

func set_locale(value: String) -> void:
	if not SUPPORTED_LOCALES.has(value):
		push_warning("GameSettings: unsupported locale '%s' ignored." % value)
		return
	locale = value
	_apply_locale()
	_persist()

# --- Apply / persist ----------------------------------------------------------

func apply_all() -> void:
	_apply_bus_volume(&"Master", master_volume)
	_apply_bus_volume(&"Effects", effects_volume)
	_apply_bus_volume(&"Dialogue", dialogue_volume)
	_apply_bus_volume(&"Ambience", ambience_volume)
	_apply_window_mode()
	_apply_resolution()
	_apply_vsync()
	_apply_locale()

func save_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value(SECTION, "master_volume", master_volume)
	config.set_value(SECTION, "effects_volume", effects_volume)
	config.set_value(SECTION, "dialogue_volume", dialogue_volume)
	config.set_value(SECTION, "ambience_volume", ambience_volume)
	config.set_value(SECTION, "mouse_sensitivity_scale", mouse_sensitivity_scale)
	config.set_value(SECTION, "stick_sensitivity_scale", stick_sensitivity_scale)
	config.set_value(SECTION, "invert_y", invert_y)
	config.set_value(SECTION, "fullscreen", fullscreen)
	config.set_value(SECTION, "vsync", vsync)
	config.set_value(SECTION, "subtitles_enabled", subtitles_enabled)
	config.set_value(SECTION, "subtitle_scale", subtitle_scale)
	config.set_value(SECTION, "sprint_toggle", sprint_toggle)
	config.set_value(SECTION, "lock_on_hold", lock_on_hold)
	config.set_value(SECTION, "resolution", resolution)
	config.set_value(SECTION, "locale", locale)
	var error: Error = config.save(SETTINGS_PATH)
	if error != OK:
		push_warning("GameSettings: could not save settings (error %d)." % error)

func load_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return  # first run: defaults stand
	master_volume = clampf(float(config.get_value(SECTION, "master_volume", master_volume)), 0.0, 1.0)
	effects_volume = clampf(float(config.get_value(SECTION, "effects_volume", effects_volume)), 0.0, 1.0)
	dialogue_volume = clampf(float(config.get_value(SECTION, "dialogue_volume", dialogue_volume)), 0.0, 1.0)
	ambience_volume = clampf(float(config.get_value(SECTION, "ambience_volume", ambience_volume)), 0.0, 1.0)
	mouse_sensitivity_scale = clampf(float(config.get_value(SECTION, "mouse_sensitivity_scale", mouse_sensitivity_scale)), 0.2, 3.0)
	stick_sensitivity_scale = clampf(float(config.get_value(SECTION, "stick_sensitivity_scale", stick_sensitivity_scale)), 0.2, 3.0)
	invert_y = bool(config.get_value(SECTION, "invert_y", invert_y))
	fullscreen = bool(config.get_value(SECTION, "fullscreen", fullscreen))
	vsync = bool(config.get_value(SECTION, "vsync", vsync))
	subtitles_enabled = bool(config.get_value(SECTION, "subtitles_enabled", subtitles_enabled))
	subtitle_scale = clampf(float(config.get_value(SECTION, "subtitle_scale", subtitle_scale)),
			SUBTITLE_SCALE_MIN, SUBTITLE_SCALE_MAX)
	sprint_toggle = bool(config.get_value(SECTION, "sprint_toggle", sprint_toggle))
	lock_on_hold = bool(config.get_value(SECTION, "lock_on_hold", lock_on_hold))
	var loaded_resolution: Variant = config.get_value(SECTION, "resolution", resolution)
	if loaded_resolution is Vector2i \
			and (loaded_resolution == Vector2i.ZERO or SUPPORTED_RESOLUTIONS.has(loaded_resolution)):
		resolution = loaded_resolution
	var loaded_locale: String = str(config.get_value(SECTION, "locale", locale))
	if SUPPORTED_LOCALES.has(loaded_locale):
		locale = loaded_locale

func reset_to_defaults() -> void:
	master_volume = 1.0
	effects_volume = 1.0
	dialogue_volume = 1.0
	ambience_volume = 1.0
	mouse_sensitivity_scale = 1.0
	stick_sensitivity_scale = 1.0
	invert_y = false
	fullscreen = false
	vsync = true
	subtitles_enabled = true
	subtitle_scale = 1.0
	sprint_toggle = false
	lock_on_hold = false
	resolution = Vector2i.ZERO
	locale = "en"
	apply_all()
	_persist()

func _persist() -> void:
	save_settings()
	settings_changed.emit()

func _apply_bus_volume(bus_name: StringName, linear: float) -> void:
	var index: int = AudioServer.get_bus_index(String(bus_name))
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))

func _apply_window_mode() -> void:
	var mode: int = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)

func _apply_vsync() -> void:
	var mode: int = DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(mode)

## Windowed-size apply (§17.3): no-op at the ZERO sentinel, in fullscreen,
## and headless. Recenters so the resize never strands the window.
func _apply_resolution() -> void:
	if resolution == Vector2i.ZERO or fullscreen or DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_size(resolution)
	var screen: int = DisplayServer.window_get_current_screen()
	var screen_size: Vector2i = DisplayServer.screen_get_size(screen)
	if screen_size.x <= 0 or screen_size.y <= 0:
		return
	@warning_ignore("integer_division")  # pixel centering is integer math
	DisplayServer.window_set_position(
			DisplayServer.screen_get_position(screen) + (screen_size - DisplayServer.window_get_size()) / 2)

## Deterministic locale regardless of OS language: missing translations
## fall back to English source strings (they are their own keys).
func _apply_locale() -> void:
	TranslationServer.set_locale(locale)
