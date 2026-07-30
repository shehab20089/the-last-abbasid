extends Node3D
class_name VistaLod
## Tunes the background city skyline for distance viewing.
##
## The vista is ~660k triangles of imported architecture. Godot's automatic LOD
## is generated per imported mesh, but these meshes are merged-by-material
## soups of many separate shells, which the simplifier handles conservatively —
## so the default bias keeps them near full detail even at 60-90 m.
##
## `lod_bias` below 1.0 makes each MeshInstance3D switch to coarser LODs sooner.
## Shadow casting is also dropped: the skyline sits outside the play area and
## its shadows never fall anywhere the player can see, so they are pure cost.

## Lower = swap to coarser LODs sooner. 1.0 is the engine default.
@export var lod_bias: float = 0.25

## Background geometry does not need to cast into the playable district.
@export var disable_shadows: bool = true


func _ready() -> void:
	var tuned: int = 0
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		mi.lod_bias = lod_bias
		if disable_shadows:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tuned += 1
	if OS.is_debug_build():
		print("VistaLod: tuned %d mesh instances (lod_bias=%.2f)" % [tuned, lod_bias])
