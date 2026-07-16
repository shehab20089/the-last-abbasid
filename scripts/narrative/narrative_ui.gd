class_name NarrativeUi
extends RefCounted
## Locator for the HUD's narrative surface (GDD §6.5 short purposeful lines,
## §17.1 brief objective text). Narrative objects push through here so they
## stay decoupled from the HUD scene; if no HUD is present (bare test
## arenas), pushes are silently dropped.


static func push(tree: SceneTree, lines: PackedStringArray, objective_text: String = "") -> void:
	var hud: Node = tree.get_first_node_in_group(&"narrative_ui")
	if hud == null:
		return
	if not lines.is_empty():
		hud.call(&"show_narrative_lines", lines)
	if objective_text != "":
		hud.call(&"show_objective", objective_text)
