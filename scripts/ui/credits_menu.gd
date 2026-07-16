extends Control
## Credits and legal notices panel (GDD §17.2 required menu, §26 M6
## "credits and legal notices"), opened from the title screen. The Godot
## Engine license text is pulled from the engine itself so the notice can
## never drift from the shipped binary; the full third-party copyright
## database ships with the engine (godotengine.org/license) and gets its
## dedicated audit at M8.

signal closed

@onready var _license_label: Label = %LicenseLabel
@onready var _back_button: Button = %BackButton

func _ready() -> void:
	visible = false
	_back_button.pressed.connect(close)
	_license_label.text = "%s\n\n%s" % [
		tr("This game is made with Godot Engine, released under the MIT license:"),
		Engine.get_license_text(),
	]

func open() -> void:
	visible = true
	_back_button.grab_focus()  # controller navigation (§25.4)

func close() -> void:
	visible = false
	closed.emit()
