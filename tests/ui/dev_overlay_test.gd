extends Node
## Guards what a PLAYER is allowed to see (GDD §17: PlayerHud is the real HUD;
## the debug overlay is dev-only).
##
## Both shipping Chapter One levels instance scenes/ui/debug_hud.tscn
## unconditionally, so nothing in the scene tree stops an FPS / speed / state
## readout reaching players — the gate is in debug_hud.gd, and this asserts it
## exists. The suites run in a debug build, so the release path cannot be
## observed directly; instead this checks the guard is present and that the
## overlay is a self-contained CanvasLayer that hides itself rather than
## something a level would have to remember to strip.

const DEBUG_HUD_SCRIPT: String = "res://scripts/ui/debug_hud.gd"
const SHIPPING_LEVELS: Array[String] = [
	"res://scenes/levels/chapter_01/district.tscn",
	"res://scenes/levels/chapter_01/courtyard_slice.tscn",
]

var _failures: int = 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	_test_sequence()
	print("Dev overlay test finished: %d failure(s)." % _failures)
	get_tree().quit(1 if _failures > 0 else 0)

func _test_sequence() -> void:
	var source: String = FileAccess.get_file_as_string(DEBUG_HUD_SCRIPT)
	_check(not source.is_empty(), "debug hud script readable")
	# The overlay must gate itself on the build type. Without this the panel
	# ships: both levels below instance it with no condition of their own.
	_check(source.contains("OS.is_debug_build()"),
			"debug overlay gates itself on OS.is_debug_build()")
	_check(source.contains("visible = false"),
			"debug overlay hides itself in a release build")
	_check(source.contains("set_process(false)"),
			"debug overlay stops polling in a release build")

	# It is still instanced by the shipping levels — that is precisely why the
	# script-side gate has to exist. If a level ever stops instancing it this
	# check should be revisited rather than silently passing.
	for level_path: String in SHIPPING_LEVELS:
		var text: String = FileAccess.get_file_as_string(level_path)
		_check(text.contains("debug_hud.tscn"),
				"%s still instances the debug overlay (gate must hold)"
				% level_path.get_file())

	# In a debug run the overlay behaves normally, so the gate cannot be a
	# blanket disable that also kills it for developers.
	var hud: Node = (load("res://scenes/ui/debug_hud.tscn") as PackedScene).instantiate()
	add_child(hud)
	var layer: CanvasLayer = hud as CanvasLayer
	_check(layer != null, "debug overlay is a CanvasLayer")
	if layer != null:
		_check(layer.visible, "debug overlay still shows in a debug build")
	hud.queue_free()

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		printerr("FAIL: %s" % label)
