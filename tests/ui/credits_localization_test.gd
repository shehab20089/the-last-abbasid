extends Node
## Automated test for the M6 credits screen and localization foundation:
## the title screen exposes Credits (§17.2), the panel carries the engine
## legal notices (§26 M6), and the translation pipeline works — locale
## switching swaps cataloged strings, missing Arabic entries fall back to
## the English source text (English strings are their own keys), and the
## locale persists through GameSettings like every other setting (§25.3).

const TITLE_SCENE_PATH: String = "res://scenes/ui/title_screen.tscn"

var _failures: int = 0

func _ready() -> void:
	var title_scene: PackedScene = load(TITLE_SCENE_PATH)
	var title: Control = title_scene.instantiate() as Control
	add_child(title)
	_run.call_deferred(title)

func _run(title: Control) -> void:
	await _test_sequence(title)
	GameSettings.set_locale("en")  # leave the environment as found
	print("Credits and localization test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence(title: Control) -> void:
	await _wait(0.3)

	# --- Credits panel (§17.2 required menu).
	var credits_button: Button = title.get_node_or_null("%CreditsButton") as Button
	_check(credits_button != null, "title screen has a Credits button")
	var credits_menu: Control = title.get_node_or_null("%CreditsMenu") as Control
	_check(credits_menu != null and not credits_menu.visible, "credits panel starts hidden")
	if credits_button == null or credits_menu == null:
		return
	credits_button.pressed.emit()
	await _wait(0.2)
	_check(credits_menu.visible, "credits opens from the title screen")
	var license_label: Label = credits_menu.get_node_or_null("%LicenseLabel") as Label
	_check(license_label != null and license_label.text.length() > 200 \
			and license_label.text.contains("Godot"),
			"legal notices carry the engine license text")
	var back_button: Button = credits_menu.get_node_or_null("%BackButton") as Button
	_check(back_button != null and back_button.has_focus(),
			"credits panel takes controller focus (25.4)")
	back_button.pressed.emit()
	await _wait(0.2)
	_check(not credits_menu.visible, "back closes the credits panel")
	_check(credits_button.has_focus(), "focus returns to the Credits button")

	# --- Localization pipeline: catalogs swap with the locale.
	TranslationServer.set_locale("ar")
	_check(tr("TEST_LOCALIZATION_PROBE") == "probe-ar",
			"arabic catalog serves translated strings")
	_check(tr("Rest at checkpoint") == "Rest at checkpoint",
			"missing arabic entries fall back to the English source text")
	TranslationServer.set_locale("en")
	_check(tr("TEST_LOCALIZATION_PROBE") == "probe-en",
			"english catalog serves its strings")

	# --- GameSettings owns and persists the locale (§25.3 separation).
	GameSettings.set_locale("ar")
	_check(GameSettings.locale == "ar" and TranslationServer.get_locale().begins_with("ar"),
			"GameSettings applies the locale live")
	var config: ConfigFile = ConfigFile.new()
	var loaded: bool = config.load("user://settings.cfg") == OK
	_check(loaded and str(config.get_value("settings", "locale", "")) == "ar",
			"locale persists to settings.cfg")
	GameSettings.set_locale("xx")
	_check(GameSettings.locale == "ar", "unsupported locales are rejected")
	GameSettings.set_locale("en")
	_check(GameSettings.locale == "en" and TranslationServer.get_locale().begins_with("en"),
			"locale returns to English")

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
