extends SceneTree
## Dev-only: loads every mesh in the Abbasid architecture pack and asserts it
## actually survived the glTF round trip — surfaces present, vertices non-zero,
## UV1 present (the tiling stone materials are useless without it), and a
## sane world-space size so a scale mistake can never reach a level.
##
## Run headless:
##   <GODOT> --headless --path . --script res://tools/verify_abbasid_pack.gd
## Exit code 0 = pass.

const PACK_DIR: String = "res://assets/environment/abbasid_pack/models"

## name -> [min_metres, max_metres] for the largest horizontal dimension.
## Buildings are authored in metres; anything outside this means the importer
## scaled them or the source drifted.
const EXPECTED_SPAN: Dictionary = {
	"mosque": [40.0, 60.0],
	"palace": [40.0, 50.0],
	"madrasa": [22.0, 30.0],
	"caravanserai": [33.0, 42.0],
	"market": [26.0, 36.0],
	"watchtower": [10.0, 18.0],
	"house_a": [8.0, 14.0],
	"house_b": [8.0, 14.0],
	"house_c": [8.0, 14.0],
	"house_d": [8.0, 14.0],
	"wall_segment_20m": [19.0, 21.0],
	# True baked extents. Measuring the source in Blender via bound_box corners
	# over-reports rotated parts (it transforms a local AABB), which is why
	# these look smaller than the authoring figures.
	"wall_tower": [10.0, 13.0],
	"city_gate": [31.0, 35.0],
}


func _initialize() -> void:
	var failures: int = 0
	var checked: int = 0
	var total_tris: int = 0

	for piece: String in EXPECTED_SPAN.keys():
		var path: String = "%s/%s.glb" % [PACK_DIR, piece]
		if not ResourceLoader.exists(path):
			push_error("MISSING %s" % path)
			failures += 1
			continue
		var packed: PackedScene = load(path) as PackedScene
		if packed == null:
			push_error("LOAD FAILED %s" % path)
			failures += 1
			continue
		var root: Node = packed.instantiate()
		var meshes: Array[MeshInstance3D] = []
		_collect(root, meshes)

		if meshes.is_empty():
			push_error("%s: no MeshInstance3D" % piece)
			failures += 1
			root.free()
			continue

		var aabb: AABB = AABB()
		var first: bool = true
		var verts: int = 0
		var tris: int = 0
		var missing_uv: int = 0
		for mi: MeshInstance3D in meshes:
			var mesh: Mesh = mi.mesh
			for s: int in mesh.get_surface_count():
				var arrays: Array = mesh.surface_get_arrays(s)
				var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				verts += pos.size()
				var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				tris += (idx.size() / 3) if idx.size() > 0 else (pos.size() / 3)
				if arrays[Mesh.ARRAY_TEX_UV] == null:
					missing_uv += 1
			var box: AABB = mi.global_transform * mi.get_aabb() if mi.is_inside_tree() \
					else mi.transform * mi.get_aabb()
			if first:
				aabb = box
				first = false
			else:
				aabb = aabb.merge(box)

		var span: float = maxf(aabb.size.x, aabb.size.z)
		var bounds: Array = EXPECTED_SPAN[piece]
		var ok: bool = span >= float(bounds[0]) and span <= float(bounds[1])
		if not ok:
			push_error("%s: span %.2f m outside expected %.1f-%.1f m"
					% [piece, span, bounds[0], bounds[1]])
			failures += 1
		if missing_uv > 0:
			push_error("%s: %d surfaces have no UV1" % [piece, missing_uv])
			failures += 1
		if verts == 0:
			push_error("%s: zero vertices" % piece)
			failures += 1

		total_tris += tris
		checked += 1
		print("%-18s meshes=%2d tris=%6d span=%6.2fm height=%6.2fm %s"
				% [piece, meshes.size(), tris, span, aabb.size.y,
				"OK" if ok and missing_uv == 0 else "FAIL"])
		root.free()

	print("--")
	print("verify_abbasid_pack: %d pieces, %d tris, finished: %d failure(s)."
			% [checked, total_tris, failures])
	quit(1 if failures > 0 else 0)


func _collect(node: Node, out: Array[MeshInstance3D]) -> void:
	var mi: MeshInstance3D = node as MeshInstance3D
	if mi != null and mi.mesh != null:
		out.append(mi)
	for child: Node in node.get_children():
		_collect(child, out)
