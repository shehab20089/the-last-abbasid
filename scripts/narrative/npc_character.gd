class_name NpcCharacter
extends Area3D
## Placeholder story NPC (GDD §14.1 wounded NPC / scholar moments, §6.4
## beats): stands at a post and talks through the single interaction
## interface (§9.5) with short purposeful lines (§6.5). The first
## conversation sets a story flag and can update the objective; later talks
## repeat a shorter line. Uses the shared HumanoidRig, so the real character
## model swap costs nothing here (§19.2).

@export var npc_name: String = "Survivor"
@export var body_color: Color = Color(0.5, 0.45, 0.38)
@export var first_lines: PackedStringArray = []
@export var repeat_lines: PackedStringArray = []
@export var objective_text: String = ""
@export var met_flag: StringName = &"npc_met"

@onready var _rig: HumanoidRig = $Rig
@onready var _name_label: Label3D = $NameLabel

func _ready() -> void:
	_rig.set_base_color(body_color)
	_rig.set_blade_visible(false)
	_rig.set_shield_visible(false)
	_rig.update_locomotion(0.0)
	_name_label.text = npc_name

func get_prompt() -> String:
	# Translate the parts, not the composed result: "Talk to Ibn Rashid" can
	# never match a translation key, and the phrasing around the name differs
	# per language (§5.2).
	return tr("Talk to %s") % tr(npc_name)

func interact(_player_node: Node) -> void:
	if not GameSession.get_world_flag(met_flag):
		GameSession.set_world_flag(met_flag, true)
		NarrativeUi.push(get_tree(), _prefixed(first_lines), objective_text)
	else:
		NarrativeUi.push(get_tree(), _prefixed(repeat_lines))

## Speaker name and line are each translated before being composed — the
## composed string is not a translatable unit, and the UI's own tr() then
## passes it through untouched.
func _prefixed(lines: PackedStringArray) -> PackedStringArray:
	var result: PackedStringArray = []
	for line: String in lines:
		result.append("%s: %s" % [tr(npc_name), tr(line)])
	return result
