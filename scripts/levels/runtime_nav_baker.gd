extends NavigationRegion3D
## Bakes the navmesh from level geometry at load time, so graybox levels
## stay hand-editable text scenes (no baked binary blobs in .tscn).
## Sources: static colliders of nodes in the `navigation_geometry` group
## (and their children). Final levels can switch to editor-baked meshes
## later without touching enemy code.

func _ready() -> void:
	if navigation_mesh == null:
		navigation_mesh = NavigationMesh.new()
	navigation_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navigation_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	navigation_mesh.geometry_source_group_name = &"navigation_geometry"
	navigation_mesh.agent_radius = 0.5  # multiple of cell_size: exact voxels
	bake_navigation_mesh()
