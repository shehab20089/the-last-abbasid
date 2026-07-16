extends CanvasLayer
## Pause menu (GDD §17.2): Resume / Return to Title (with confirmation) /
## Quit. Owns the pause input and the mouse visible/captured swap. Runs
## while the tree is paused; gameplay freezes underneath. GameSession owns
## the pause state itself (§22.3).

@onready var _root: Control = $Root
@onready var _main_panel: PanelContainer = %MainPanel
@onready var _resume_button: Button = %ResumeButton
@onready var _title_button: Button = %ReturnToTitleButton
@onready var _settings_button: Button = %SettingsButton
@onready var _quit_button: Button = %QuitButton
@onready var _confirm_panel: PanelContainer = %ConfirmPanel
@onready var _confirm_yes_button: Button = %ConfirmYesButton
@onready var _confirm_no_button: Button = %ConfirmNoButton
@onready var _settings_menu: Control = %SettingsMenu

var _previous_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_CAPTURED

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.visible = false
	_confirm_panel.visible = false
	_resume_button.pressed.connect(close)
	_title_button.pressed.connect(_open_confirm)
	_settings_button.pressed.connect(_open_settings)
	_quit_button.pressed.connect(_on_quit_pressed)
	_confirm_yes_button.pressed.connect(_on_confirm_return_to_title)
	_confirm_no_button.pressed.connect(_close_confirm)
	_settings_menu.closed.connect(_on_settings_closed)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		if GameSession.is_paused:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()

func open() -> void:
	if GameSession.is_paused:
		return
	_previous_mouse_mode = Input.mouse_mode
	GameSession.set_paused(true)
	_root.visible = true
	_main_panel.visible = true
	_confirm_panel.visible = false
	_settings_menu.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_resume_button.grab_focus()  # controller focus navigation (§25.4)

func close() -> void:
	if not GameSession.is_paused:
		return
	GameSession.set_paused(false)
	_root.visible = false
	_confirm_panel.visible = false
	_settings_menu.visible = false
	Input.mouse_mode = _previous_mouse_mode

## §17.2: returning to the title requires confirmation.
func _open_confirm() -> void:
	_main_panel.visible = false
	_confirm_panel.visible = true
	_confirm_yes_button.grab_focus()

func _close_confirm() -> void:
	_confirm_panel.visible = false
	_main_panel.visible = true
	_resume_button.grab_focus()

func _open_settings() -> void:
	_main_panel.visible = false
	_settings_menu.open()

func _on_settings_closed() -> void:
	_main_panel.visible = true
	_settings_button.grab_focus()

func _on_confirm_return_to_title() -> void:
	# GameSession unpauses; the title screen makes the mouse visible.
	GameSession.return_to_title()

func _on_quit_pressed() -> void:
	get_tree().quit()
