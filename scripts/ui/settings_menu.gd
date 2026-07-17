extends Control
## Reusable settings panel (GDD §17.3 foundation), opened from the title
## screen and the pause menu. Widgets apply through GameSettings, which
## persists immediately. Uses *_no_signal when syncing so loading values
## never feeds back into the setters.

signal closed

@onready var _master_slider: HSlider = %MasterSlider
@onready var _effects_slider: HSlider = %EffectsSlider
@onready var _dialogue_slider: HSlider = %DialogueSlider
@onready var _ambience_slider: HSlider = %AmbienceSlider
@onready var _mouse_sens_slider: HSlider = %MouseSensSlider
@onready var _stick_sens_slider: HSlider = %StickSensSlider
@onready var _invert_y_check: CheckButton = %InvertYCheck
@onready var _fullscreen_check: CheckButton = %FullscreenCheck
@onready var _vsync_check: CheckButton = %VsyncCheck
@onready var _subtitles_check: CheckButton = %SubtitlesCheck
@onready var _subtitle_size_slider: HSlider = %SubtitleSizeSlider
@onready var _sprint_toggle_check: CheckButton = %SprintToggleCheck
@onready var _lock_on_hold_check: CheckButton = %LockOnHoldCheck
@onready var _resolution_option: OptionButton = %ResolutionOption
@onready var _back_button: Button = %BackButton

func _ready() -> void:
	visible = false
	_master_slider.value_changed.connect(func(value: float) -> void: GameSettings.set_master_volume(value))
	_effects_slider.value_changed.connect(func(value: float) -> void: GameSettings.set_effects_volume(value))
	_dialogue_slider.value_changed.connect(func(value: float) -> void: GameSettings.set_dialogue_volume(value))
	_ambience_slider.value_changed.connect(func(value: float) -> void: GameSettings.set_ambience_volume(value))
	_mouse_sens_slider.value_changed.connect(func(value: float) -> void: GameSettings.set_mouse_sensitivity_scale(value))
	_stick_sens_slider.value_changed.connect(func(value: float) -> void: GameSettings.set_stick_sensitivity_scale(value))
	_invert_y_check.toggled.connect(func(pressed: bool) -> void: GameSettings.set_invert_y(pressed))
	_fullscreen_check.toggled.connect(func(pressed: bool) -> void: GameSettings.set_fullscreen(pressed))
	_vsync_check.toggled.connect(func(pressed: bool) -> void: GameSettings.set_vsync(pressed))
	_subtitles_check.toggled.connect(func(pressed: bool) -> void: GameSettings.set_subtitles_enabled(pressed))
	_subtitle_size_slider.value_changed.connect(func(value: float) -> void: GameSettings.set_subtitle_scale(value))
	_sprint_toggle_check.toggled.connect(func(pressed: bool) -> void: GameSettings.set_sprint_toggle(pressed))
	_lock_on_hold_check.toggled.connect(func(pressed: bool) -> void: GameSettings.set_lock_on_hold(pressed))
	_populate_resolutions()
	_resolution_option.item_selected.connect(func(index: int) -> void:
		GameSettings.set_resolution(_resolution_option.get_item_metadata(index)))
	_back_button.pressed.connect(close)
	_sync_from_settings()

## Windowed sizes that fit the current screen (§17.3); "Default" is the
## ZERO sentinel — the project's own window size, never applied.
func _populate_resolutions() -> void:
	_resolution_option.clear()
	_resolution_option.add_item(tr("Default"))
	_resolution_option.set_item_metadata(0, Vector2i.ZERO)
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	for candidate: Vector2i in GameSettings.SUPPORTED_RESOLUTIONS:
		if screen_size.x > 0 and (candidate.x > screen_size.x or candidate.y > screen_size.y):
			continue
		_resolution_option.add_item("%d x %d" % [candidate.x, candidate.y])
		_resolution_option.set_item_metadata(_resolution_option.item_count - 1, candidate)

func open() -> void:
	_sync_from_settings()
	visible = true
	_master_slider.grab_focus()  # controller navigation (§25.4)

func close() -> void:
	visible = false
	closed.emit()

func _sync_from_settings() -> void:
	_master_slider.set_value_no_signal(GameSettings.master_volume)
	_effects_slider.set_value_no_signal(GameSettings.effects_volume)
	_dialogue_slider.set_value_no_signal(GameSettings.dialogue_volume)
	_ambience_slider.set_value_no_signal(GameSettings.ambience_volume)
	_mouse_sens_slider.set_value_no_signal(GameSettings.mouse_sensitivity_scale)
	_stick_sens_slider.set_value_no_signal(GameSettings.stick_sensitivity_scale)
	_invert_y_check.set_pressed_no_signal(GameSettings.invert_y)
	_fullscreen_check.set_pressed_no_signal(GameSettings.fullscreen)
	_vsync_check.set_pressed_no_signal(GameSettings.vsync)
	_subtitles_check.set_pressed_no_signal(GameSettings.subtitles_enabled)
	_subtitle_size_slider.set_value_no_signal(GameSettings.subtitle_scale)
	_sprint_toggle_check.set_pressed_no_signal(GameSettings.sprint_toggle)
	_lock_on_hold_check.set_pressed_no_signal(GameSettings.lock_on_hold)
	_resolution_option.select(0)
	for index: int in _resolution_option.item_count:
		if _resolution_option.get_item_metadata(index) == GameSettings.resolution:
			_resolution_option.select(index)
			break
