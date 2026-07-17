extends SceneTree
## Prints motion profiles for clips so trim windows can be chosen from data:
## per 0.25s sample: hips height, right-hand height, and pose delta vs the
## previous sample (sum of key-bone rotation changes).
func _init() -> void:
	var packed: PackedScene = load("res://assets/characters/c1_defender/c1_defender_rigged.glb")
	var scene: Node = packed.instantiate()
	root.add_child(scene)
	var ap: AnimationPlayer = scene.find_child("AnimationPlayer", true, false)
	var skel: Skeleton3D = scene.find_child("Skeleton3D", true, false)
	var hips: int = skel.find_bone("mixamorig_Hips")
	var hand: int = skel.find_bone("mixamorig_RightHand")
	var bones: Array[int] = []
	for n in ["mixamorig_Hips", "mixamorig_Spine", "mixamorig_RightArm", "mixamorig_LeftArm", "mixamorig_RightUpLeg", "mixamorig_Head"]:
		bones.append(skel.find_bone(n))
	for clip in ["death_fall", "heal_drink", "dodge_roll", "flinch"]:
		ap.play(StringName(clip))
		var length: float = ap.current_animation_length
		print("== %s (%.2fs)" % [clip, length])
		var prev: Array[Quaternion] = []
		var t: float = 0.0
		while t <= length + 0.01:
			ap.seek(minf(t, length - 0.01), true)
			var cur: Array[Quaternion] = []
			for b in bones:
				cur.append(skel.get_bone_pose_rotation(b))
			var delta: float = 0.0
			if prev.size() > 0:
				for i in bones.size():
					delta += prev[i].angle_to(cur[i])
			prev = cur
			var hips_y: float = (skel.global_transform * skel.get_bone_global_pose(hips)).origin.y
			var hand_y: float = (skel.global_transform * skel.get_bone_global_pose(hand)).origin.y
			print("  t=%5.2f hipsY=%.3f handY=%.3f delta=%.3f" % [t, hips_y, hand_y, delta])
			t += 0.25
	quit(0)
