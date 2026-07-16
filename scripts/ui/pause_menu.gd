extends CanvasLayer
## Pause menu (GDD §17.2): Resume / Quit. Owns the pause input and the mouse
## visible/captured swap (replacing the old dev Esc-toggles-capture hack).
## Runs while the tree is paused; gameplay freezes underneath. GameSession
## owns the pause state itself (§22.3). Return-to-title with confirmation
## arrives with the title-screen slice.

@onready var _root: Control = $Root
@onready var _resume_button: Button = %ResumeButton
@onready var _quit_button: Button = %QuitButton

var _previous_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_CAPTURED

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.visible = false
	_resume_button.pressed.connect(close)
	_quit_button.pressed.connect(_on_quit_pressed)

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
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_resume_button.grab_focus()  # controller focus navigation (§25.4)

func close() -> void:
	if not GameSession.is_paused:
		return
	GameSession.set_paused(false)
	_root.visible = false
	Input.mouse_mode = _previous_mouse_mode

func _on_quit_pressed() -> void:
	get_tree().quit()
