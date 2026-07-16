extends Control
## Title screen (GDD §17.2): Continue / New Game / Quit. Continue is enabled
## only when a valid save exists (§25.3); starting a new game over an
## existing save asks first. Settings and credits join with their slices.

@onready var _continue_button: Button = %ContinueButton
@onready var _new_game_button: Button = %NewGameButton
@onready var _quit_button: Button = %QuitButton
@onready var _confirm_panel: PanelContainer = %ConfirmPanel
@onready var _confirm_yes_button: Button = %ConfirmYesButton
@onready var _confirm_no_button: Button = %ConfirmNoButton

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var has_valid_save: bool = not SaveManager.load_game().is_empty()
	_continue_button.disabled = not has_valid_save
	_continue_button.pressed.connect(_on_continue_pressed)
	_new_game_button.pressed.connect(_on_new_game_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_confirm_yes_button.pressed.connect(_start_new_game)
	_confirm_no_button.pressed.connect(_close_confirm)
	_confirm_panel.visible = false
	if has_valid_save:
		_continue_button.grab_focus()
	else:
		_new_game_button.grab_focus()

func _on_continue_pressed() -> void:
	if not GameSession.continue_from_save():
		_continue_button.disabled = true
		_new_game_button.grab_focus()

func _on_new_game_pressed() -> void:
	if SaveManager.has_save():
		_confirm_panel.visible = true
		_confirm_yes_button.grab_focus()
	else:
		_start_new_game()

func _start_new_game() -> void:
	GameSession.start_new_game()

func _close_confirm() -> void:
	_confirm_panel.visible = false
	_new_game_button.grab_focus()

func _on_quit_pressed() -> void:
	get_tree().quit()
