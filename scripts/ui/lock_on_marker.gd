class_name LockOnMarker
extends Control
## High-contrast lock-on indicator (GDD §17.1 lock-on marker; §18 "high-
## contrast lock-on indicator"): a bright diamond over a near-black rim so
## it reads on any background — sky, shadowed alley, or mid-fight noise —
## without relying on color alone (§17.4). Drawn in code at placeholder
## stage; the U4 UI-skin asset replaces only this drawing. The PlayerHud
## owns placement (projected over the locked target each frame).

const CORE_COLOR: Color = Color(1.0, 0.92, 0.55)
const OUTLINE_COLOR: Color = Color(0.05, 0.05, 0.06, 0.95)
const HALF_SIZE: float = 12.0
const OUTLINE_WIDTH: float = 5.0
const CORE_WIDTH: float = 2.5

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	# Diamond centered on this control's position: dark rim first, bright
	# core over it.
	var points: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, -HALF_SIZE), Vector2(HALF_SIZE, 0.0),
		Vector2(0.0, HALF_SIZE), Vector2(-HALF_SIZE, 0.0),
		Vector2(0.0, -HALF_SIZE),
	])
	draw_polyline(points, OUTLINE_COLOR, OUTLINE_WIDTH)
	draw_polyline(points, CORE_COLOR, CORE_WIDTH)
