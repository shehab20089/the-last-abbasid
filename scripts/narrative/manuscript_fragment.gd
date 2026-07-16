class_name ManuscriptFragment
extends Area3D
## Collectible manuscript fragment (GDD §15.2): cheap, narratively useful,
## grants no combat power. Collecting shows its short text and records the
## id in the save's reserved `collectibles` field immediately, so the find
## survives quitting before the next rest.

@export var fragment_id: StringName = &"fragment"
@export var lines: PackedStringArray = []

func _ready() -> void:
	if GameSession.is_collected(fragment_id):
		_disable()

func get_prompt() -> String:
	return "Take manuscript"

func interact(_player_node: Node) -> void:
	if GameSession.is_collected(fragment_id):
		return
	GameSession.collect_item(fragment_id)
	NarrativeUi.push(get_tree(), lines)
	_disable()

func _disable() -> void:
	visible = false
	set_deferred("monitorable", false)
