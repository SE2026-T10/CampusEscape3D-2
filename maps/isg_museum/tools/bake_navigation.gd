extends SceneTree

## Rebake after changing the museum's floor, walls or cover.
## godot --headless --path . --script res://maps/isg_museum/tools/bake_navigation.gd

const SCENE := "res://maps/isg_museum/scenes/museum.tscn"
const NAVMESH := "res://maps/isg_museum/resources/museum_navigation.tres"


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	var level := (load(SCENE) as PackedScene).instantiate()
	# Bake only the region's static geometry; actors and HUD must not run.
	level.set_script(null)
	for child in level.get_children():
		if not child is NavigationRegion3D:
			level.remove_child(child)
			child.free()
	level.process_mode = Node.PROCESS_MODE_DISABLED
	NavigationServer3D.map_set_cell_size(root.world_3d.navigation_map, 0.1)
	root.add_child(level)
	await process_frame
	await physics_frame
	var region := level.get_node("NavigationRegion3D") as NavigationRegion3D
	# Include closed door panels under this region. Runtime links only bridge
	# their baked gaps after the corresponding door has actually opened.
	# Closed stair doors isolate the small switchback landings during baking.
	region.navigation_mesh.region_min_size = 0.0
	region.navigation_mesh.sample_partition_type = NavigationMesh.SAMPLE_PARTITION_MONOTONE
	region.navigation_mesh.agent_height = 1.8
	region.navigation_mesh.agent_radius = 0.4
	region.navigation_mesh.cell_size = 0.1
	region.navigation_mesh.agent_max_climb = 0.25
	region.navigation_mesh.agent_max_slope = 40.0
	region.bake_navigation_mesh(false)
	var count := region.navigation_mesh.get_polygon_count()
	if count == 0:
		push_error("Museum navigation bake produced no polygons.")
		quit(1)
		return
	var error := ResourceSaver.save(region.navigation_mesh, NAVMESH)
	if error != OK:
		push_error("Could not save museum navigation mesh: %d" % error)
		quit(1)
		return
	print("Museum navigation baked: %d polygons -> %s" % [count, NAVMESH])
	quit(0)
