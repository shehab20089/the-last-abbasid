extends SceneTree
## Dev tool (M7 art pipeline): prints the structure, materials, and bounds
## of an imported scene, then dry-runs it through the HumanoidRig visual
## seam. Run headless:
##   godot --headless --path . --script res://tools/inspect_scene.gd -- <res_path>
## Defaults to the first real character asset when no path is given.

const RIG_SCENE_PATH: String = "res://scenes/characters/shared/humanoid_rig.tscn"

func _init() -> void:
	var path: String = "res://assets/characters/c1_defender/c1_defender.glb"
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		path = args[0]
	print("== Inspecting: %s" % path)
	var packed: PackedScene = load(path)
	if packed == null:
		print("FAILED: could not load the scene")
		quit(1)
		return
	var scene: Node = packed.instantiate()
	_walk(scene, 0)
	var bounds: AABB = _combined_aabb(scene, Transform3D.IDENTITY)
	print("== bounds: position=%s size=%s  (height %.3f, width %.3f, depth %.3f)"
			% [bounds.position, bounds.size, bounds.size.y, bounds.size.x, bounds.size.z])
	scene.free()

	print("== Visual seam dry-run (HumanoidRig.set_visual_scene)")
	var rig_scene: PackedScene = load(RIG_SCENE_PATH)
	var rig: HumanoidRig = rig_scene.instantiate()
	root.add_child(rig)
	rig.set_visual_scene(packed)
	var meshes: Array[Node] = rig.find_children("*", "MeshInstance3D", true, false)
	var override_count: int = 0
	for mesh_node: Node in meshes:
		var mesh_instance: MeshInstance3D = mesh_node as MeshInstance3D
		for s: int in mesh_instance.get_surface_override_material_count():
			if mesh_instance.get_surface_override_material(s) != null:
				override_count += 1
	print("   meshes under rig: %d, tintable surface overrides: %d" % [meshes.size(), override_count])
	rig.set_base_color(Color(0.2, 0.8, 0.2))
	var sample: MeshInstance3D = meshes[0] as MeshInstance3D if not meshes.is_empty() else null
	if sample != null:
		var material: BaseMaterial3D = sample.get_surface_override_material(0) as BaseMaterial3D
		if material != null:
			print("   identity tint check: albedo now %s (expect green-ish)" % material.albedo_color)
	rig.queue_free()
	quit(0)

func _walk(node: Node, depth: int) -> void:
	var line: String = "%s- %s (%s)" % ["  ".repeat(depth), node.name, node.get_class()]
	var mesh_instance: MeshInstance3D = node as MeshInstance3D
	if mesh_instance != null and mesh_instance.mesh != null:
		line += " surfaces=%d" % mesh_instance.mesh.get_surface_count()
		for s: int in mesh_instance.mesh.get_surface_count():
			var material: Material = mesh_instance.get_surface_override_material(s)
			if material == null:
				material = mesh_instance.mesh.surface_get_material(s)
			var label: String = material.get_class() if material != null else "none"
			var base: BaseMaterial3D = material as BaseMaterial3D
			if base != null and base.albedo_texture != null:
				label += "+tex%dx%d" % [base.albedo_texture.get_width(), base.albedo_texture.get_height()]
			line += " [mat%d=%s]" % [s, label]
	print(line)
	for child: Node in node.get_children():
		_walk(child, depth + 1)

func _combined_aabb(node: Node, parent_transform: Transform3D) -> AABB:
	var transform: Transform3D = parent_transform
	var node_3d: Node3D = node as Node3D
	if node_3d != null:
		transform = parent_transform * node_3d.transform
	var result: AABB = AABB()
	var has_result: bool = false
	var mesh_instance: MeshInstance3D = node as MeshInstance3D
	if mesh_instance != null and mesh_instance.mesh != null:
		result = transform * mesh_instance.mesh.get_aabb()
		has_result = true
	for child: Node in node.get_children():
		var child_aabb: AABB = _combined_aabb(child, transform)
		if child_aabb.size != Vector3.ZERO:
			result = result.merge(child_aabb) if has_result else child_aabb
			has_result = true
	return result
