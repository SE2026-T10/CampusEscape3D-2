extends "res://maps/isg_museum/tools/verify_blockout.gd"

## Additional environment checks. Existing focused suites exercise contracts,
## G3, two actual patrol loops, drawers, carrying, doors and restart end-to-end.
const Art := preload("res://maps/isg_museum/tools/environment_art_builder.gd")
const Apply := preload("res://maps/isg_museum/tools/apply_environment_art.gd")
const TreeLod := preload("res://maps/isg_museum/tools/prepare_tree_lod.gd")

func collision_signature(scene: Node3D) -> String:
	var rows: Array[String] = []
	for node in scene.find_children("*","Node3D",true,false):
		var path := str(scene.get_path_to(node))
		if path.begins_with("Courtyard/Ground") or path.begins_with("EnvironmentArt/Balustrades/") or path.begins_with("Cover/Restoration"):
			continue
		if path.get_slice("/",0) in ["StairA","StairB"] and path.get_slice("/",1) in ["LowerRamp","UpperRamp","SlopeRail0","SlopeRail1","UpperLandingRail","MidLanding"]:
			continue
		if path.split("/").size() > 1 and path.split("/")[0] == "FrontYard" and path.split("/")[1] in ["Planter7","Planter8","Planter9","Planter10"]:
			continue # Exactly the four requested exterior bodies, including shapes.
		if node.get_meta("arch_spandrel_collision",false) or node.get_parent().get_meta("arch_spandrel_collision",false):
			# Only the new masonry bodies/shapes; their count, bounds and rays have a dedicated suite.
			continue
		if not node is CollisionObject3D and not node is CollisionShape3D:
			continue
		var row := str(scene.get_path_to(node))+str(node.get_class())+str(Art.new().relative_transform(scene,node))
		if node is CollisionShape3D:
			row += Apply.resource_key(node.shape)+str(node.disabled)
		if node is CollisionObject3D:
			row += str(node.collision_layer)+str(node.collision_mask)
		rows.append(row)
	rows.sort()
	return "\n".join(rows).sha256_text()

func check_ceiling_lights(main: Node3D) -> void:
	var lighting := main.get_node("InteriorLighting")
	var fixtures := lighting.find_children("modern_ceiling_lamp_01", "MeshInstance3D", true, false)
	check(fixtures.size() == 3, "Service and both stairwells use one ceiling lamp each")
	for fixture: MeshInstance3D in fixtures:
		var shade := fixture.get_active_material(0) as ShaderMaterial
		check(fixture.mesh == fixtures[0].mesh and shade != null and shade.shader != null,
			"Shared ceiling mesh has illuminated glass: " + str(fixture.get_parent().get_parent().name))
	for id in ["ServiceCeiling", "StairACeiling", "StairBCeiling"]:
		var lamp := lighting.get_node(id) as Node3D
		var spot := lamp.get_node("Light") as SpotLight3D
		check(spot.visible and spot.light_energy > 0 and spot.spot_range > lamp.position.y
			and (-spot.basis.z).is_equal_approx(Vector3.DOWN), id + " lights the floor below")
		if id != "ServiceCeiling":
			var stair := "StairA" if id == "StairACeiling" else "StairB"
			var divider := main.get_node("NavigationRegion3D/Geometry/" + stair + "/CentreDivider") as Node3D
			check(Vector2(lamp.position.x, lamp.position.z).is_equal_approx(Vector2(divider.position.x, divider.position.z)),
				stair + " ceiling lamp is centred over the two flights")
	var depot := lighting.get_node("Chandelier_T2Depot") as Node3D
	check(not lighting.has_node("Chandelier_Restoration") and depot.has_node("Light")
		and Vector2(depot.position.x, depot.position.z).is_equal_approx(Vector2(31.5, 24)),
		"The merged T2 depot has one central chandelier")

func check_corridor_lights(main: Node3D) -> void:
	var accents := main.get_node("CourtyardAccents")
	var lights := accents.find_children("*", "Light3D", true, false)
	check(lights.size() == 3, "One upper corridor light per gallery wall")
	var targets := [Vector3(10.5,4.5,15), Vector3(25.5,4.5,15), Vector3(19,4.5,7.5)]
	for i in targets.size():
		var spot := accents.get_node_or_null("Accent%d" % i) as SpotLight3D
		var fixture := accents.get_node("Lantern_Accent%d" % i) as Node3D
		check(spot != null, "Wall lantern %d uses a spotlight" % i)
		if spot == null:
			continue
		var axis := -spot.basis.z
		var target: Vector3 = targets[i] - spot.position
		check(spot.position.y < fixture.position.y and spot.spot_range > target.length()
			and axis.angle_to(target) < deg_to_rad(5.0)
			and axis.angle_to(Vector3.DOWN) + deg_to_rad(spot.spot_angle) < PI / 2,
			"Lantern %d aims at the walkway with the entire cone below horizontal" % i)
		check(not spot.shadow_enabled and spot.light_cull_mask == Art.Gardner.UPPER_CORRIDOR_MASK,
			"Lantern %d lights only corridor surfaces" % i)

func check_corridor_surfaces(geometry: Node3D) -> void:
	for id in ["Floor2", "Walls"]:
		var surface := geometry.get_node("GardnerPalette/" + id) as MeshInstance3D
		check((surface.layers & Art.Gardner.UPPER_CORRIDOR_MASK) != 0, id + " receives corridor lighting")
	var oak := Art.Gardner.new().material_for_role("railing_oak") as StandardMaterial3D
	var tones := {}
	for batch in geometry.get_node("EnvironmentArt/Balustrades").get_children():
		if not (batch is MeshInstance3D and batch.get_meta("art_batch", false)):
			continue
		var material := batch.material_override as StandardMaterial3D
		if material and material.albedo_texture == oak.albedo_texture:
			tones[material.albedo_color] = true
			check((batch.layers & Art.Gardner.UPPER_CORRIDOR_MASK) != 0, "Oak batch receives corridor lighting: " + str(batch.name))
	check(tones.size() == 3, "Spindles, base and handrail share oak grain with three distinct tints")

func _run() -> void:
	var builder := Art.new()
	var layout := builder.load_layout()
	var saved_geometry := load(Art.BASE+"scenes/museum_geometry.tscn").instantiate() as Node3D
	var arcade := saved_geometry.get_node("EnvironmentArt/Arcade")
	var foliage_valid := true
	var foliage_count := 0
	for leaves in saved_geometry.get_node("EnvironmentArt").get_children():
		if not str(leaves.name).begins_with("HedgeLeaves_"):
			continue
		foliage_count += 1
		var bounds: AABB = leaves.transform*leaves.get_aabb()
		foliage_valid = foliage_valid and bounds.end.y <= 1.201
		for column in arcade.get_children():
			if str(column.name).begins_with("Column") and not column is StaticBody3D:
				var column_bounds: AABB = AABB(column.position-Vector3(.14,0,.14),Vector3(.28,1.2,.28))
				foliage_valid = foliage_valid and not bounds.intersects(column_bounds)
	check(foliage_valid and foliage_count >= 16,"Dense hedge segments stay below 1.2m and outside transformed column exclusions")
	for room_id in ["GalleryA", "GalleryB", "GalleryC"]:
		var room := saved_geometry.get_node("EnvironmentArt/InteriorFinishes/"+room_id)
		var paints := room.get_node("Walls")
		var panels := room.get_node("Wainscot")
		check(panels.get_child_count() > 0, "%s has wood panels to verify" % room_id)
		for panel: MeshInstance3D in panels.get_children():
			# Match the wall segment by orientation and horizontal footprint.
			# Panel height differs from paint height, so measure along the face normal.
			var normal := panel.basis.z
			var tangent := panel.basis.x
			var separation := INF
			for paint: MeshInstance3D in paints.get_children():
				if not panel.basis.is_equal_approx(paint.basis):
					continue
				var delta := panel.position-paint.position
				if absf(delta.dot(tangent)) > .001 or absf(panel.mesh.size.x-paint.mesh.size.x) > .001:
					continue
				var candidate := delta.dot(normal)
				if absf(candidate) < absf(separation):
					separation = candidate
			check(absf(separation-.012) < .001,
				"%s/%s sits 12 mm in front of its painted wall (measured %.2f mm)" %
				[room_id, panel.name, separation*1000.0])
	saved_geometry.free()
	var column := load(Art.BASE+"scenes/art/modules/gothic_column.tscn").instantiate() as Node3D
	check(column.get_node("VisualPivot").get_child(0).material_override.get_meta("material_role","") == "architectural_stone",
		"Prepared Gothic module keeps the shared lit architectural stone role")
	column.free()
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Art.MODELS+"derived/tree_lod_manifest.json"))
	var fit := Transform3D.IDENTITY
	for i in manifest.levels.size():
		var lod: Dictionary = manifest.levels[i]
		var profile: Dictionary = TreeLod.lod_profiles(layout)[i]
		check(int(lod.requested_budget) == int(profile.budget),"LOD reads the configured budget: "+lod.id)
		check(lod.actual_triangles <= profile.budget*1.1,"LOD stays within its budget tolerance: "+lod.id)
		var visual := builder.prepare_visual("derived/tree_small_02_%s.scn" % lod.id,
			Vector3(4.4,5.2,4.8),0,[],null,layout.courtyard.tree)
		var scale: Vector3 = visual.get_meta("fit_scale")
		check(is_equal_approx(scale.x,scale.y) and is_equal_approx(scale.y,scale.z),"Vegetation uses uniform scale: "+lod.id)
		if i == 0:
			fit = visual.get_node("VisualPivot").transform
		check(visual.get_node("VisualPivot").transform.is_equal_approx(fit),"LOD normalization/anchor matches near: "+lod.id)
		visual.free()
	var changed := layout.duplicate(true)
	changed.quality.tree_near_triangle_budget = 32000
	check(TreeLod.lod_profiles(changed)[0].budget == 32000 and TreeLod.leaf_grid_resolution(24000,117) < TreeLod.leaf_grid_resolution(36000,117),
		"Changing JSON budget changes the generator policy and leaf tessellation")
	for id in ["museum_geometry","exhibits_expansion","service_expansion"]:
		var scene := (load(Art.BASE+"scenes/"+id+".tscn") as PackedScene).instantiate()
		var method: String = {"museum_geometry":"apply_to_geometry","exhibits_expansion":"apply_to_exhibits",
			"service_expansion":"apply_to_service"}[id]
		var saved := Apply.rebuild_snapshot(scene)
		if id == "museum_geometry":
			check_corridor_surfaces(scene)
		builder.call(method,scene,layout)
		check(Apply.rebuild_matches(saved,scene,true),"Saved art matches authoring: "+id)
		var once := Apply.signature(scene)
		builder.call(method,scene,layout)
		check(once == Apply.signature(scene),"Second art pass preserves nodes, resources and colliders: "+id)
		if id == "museum_geometry":
			var baseline := load(Art.BASE+"docs/reports/environment-art-v1_1/snapshots/before-source/museum_geometry.tscn").instantiate() as Node3D
			# The staff room redesign retired exactly two noise triggers from v1.
			for name in ["NoisyBottle24", "NoisyBottle25"]:
				var bottle := baseline.get_node_or_null("StaffInterior/"+name)
				check(bottle is Area3D and bottle.get_node_or_null("Trigger") is CollisionShape3D,
					"Original staff noise trigger in v1: "+name)
				if bottle is Area3D:
					bottle.free()
			check(scene.get_node("StaffInterior").find_children("NoisyBottle*", "", true, false).is_empty(),
				"Staff room has no remaining noise bottles or triggers")
			check(collision_signature(baseline) == collision_signature(scene),"Unchanged collision matches v1 outside redesigned stairs, rails, depot, staff triggers and garden additions")
			check(builder.validate_arcade_joints(scene.get_node("EnvironmentArt/Arcade")).is_empty(),"Saved transformed arcade spring points join actual capitals")
			check(not scene.has_node("FrontYard/Planter7") and not scene.has_node("FrontYard/Planter8") and not scene.has_node("FrontYard/Planter9") and not scene.has_node("FrontYard/Planter10"),"Exactly four exterior planter bodies removed")
			baseline.free()
			var light := scene.get_node("EnvironmentArt/CourtyardLight_NW") as OmniLight3D
			check(is_equal_approx(light.light_energy,layout.lighting.courtyard.energy) and is_equal_approx(light.omni_range,layout.lighting.courtyard.range),
				"Courtyard light energy and range come from JSON")
			check(scene.get_node("EnvironmentArt/Statue0/VisualPivot").get_child(0).material_override.get_meta("material_role","") == "sculpture_stone","Statue uses the lit textured sculpture role")
			for batch in scene.get_node("EnvironmentArt/Arcade").get_children():
				if batch is MeshInstance3D and batch.get_meta("art_batch",false):
					check(batch.material_override.get_meta("material_role","") in ["architectural_stone","courtyard_plaster"] and batch.material_override.normal_enabled,"Batch keeps its own lit stone/plaster role")
			var palette = load(Art.BASE+"tools/material_palette.gd")
			palette.apply_geometry(scene)
			builder.apply_to_geometry(scene,layout)
			check(once == Apply.signature(scene),"Palette plus art rebuild keeps materials, trees and lamps without duplication")
			var shadows := layout.duplicate(true)
			shadows.quality.shadows = false
			shadows.lighting.courtyard.shadows = true
			builder.apply_to_geometry(scene,shadows)
			check(not scene.get_node("EnvironmentArt/CourtyardLight_NW").shadow_enabled,"Quality shadow switch controls local fixtures")
		scene.free()
	var main := load(SCENE).instantiate() as Node3D
	check_ceiling_lights(main)
	check_corridor_lights(main)
	builder.apply_to_main(main,layout)
	check(is_equal_approx(main.get_node("WorldEnvironment").environment.ambient_light_energy,layout.lighting.ambient.energy),"Ambient energy comes from JSON")
	var environment: Environment = main.get_node("WorldEnvironment").environment
	var sun := main.get_node("DirectionalLight3D") as DirectionalLight3D
	check(environment.ambient_light_color == builder.rgb(layout.lighting.ambient.color) and sun.light_color == builder.rgb(layout.lighting.sun.color)
		and is_equal_approx(sun.light_energy,layout.lighting.sun.energy)
		and environment.sky.sky_material.sky_top_color == builder.rgb(layout.lighting.sky.top),"Ambient, sun and sky colors come from JSON")
	check(main.get_node("DirectionalLight3D").shadow_enabled and main.get_node("DirectionalLight3D").rotation_degrees.is_equal_approx(builder.vec(layout.lighting.sun.rotation_degrees)),"Sun direction and directional shadows come from JSON")
	changed.lighting.ambient.energy = .27
	changed.lighting.sun.energy = .63
	changed.quality.shadows = false
	builder.apply_to_main(main,changed)
	check(is_equal_approx(main.get_node("WorldEnvironment").environment.ambient_light_energy,.27) and is_equal_approx(main.get_node("DirectionalLight3D").light_energy,.63) and not main.get_node("DirectionalLight3D").shadow_enabled,
		"Lighting edits and master shadow switch actually change generated scene")
	main.free()
	level = load(SCENE).instantiate()
	root.add_child(level)
	current_scene = level
	await frames(8)
	var flow := level.get_node("GameFlow")
	if flow.state == GameStateMachine.State.PAUSED:
		flow.resume()
	for guard in get_nodes_in_group("guards"):
		guard.process_mode = Node.PROCESS_MODE_DISABLED
	level.get_node("StealthDirector").set_physics_process(false)
	var player := level.get_node("Player") as FirstPersonPlayer
	player.set_physics_process(false)
	var geometry := level.get_node("NavigationRegion3D/Geometry")
	for x in [6.0,11.0,25.0,30.0]:
		var ground := ray(Vector3(x,2,34),Vector3(x,-1,34))
		check(not ground.is_empty() and ground.position.y < .05,"Former front planter is flush walkable grass: "+str(x))
	for batch in geometry.get_node("EnvironmentArt/Arcade").get_children():
		if batch is MeshInstance3D and batch.get_meta("art_batch",false):
			var bounds: AABB = batch.transform*batch.get_aabb()
			check(bounds.size.x >= 12 and bounds.end.y > 7.4 and bounds.position.z >= 8.5,
				"Saved arcade batch retains real geometry and all instance transforms")
	check(builder.validate_clearances(geometry).is_empty(),"Offline collision bounds preserve four full-width entrances")
	var observer := level.get_node("Guard_G4")
	for i in 4:
		var p := builder.vec(layout.courtyard.statues[i])
		var pedestal := geometry.get_node("Courtyard/Planter%d" % i)
		check(pedestal.get_node("Collision").shape.size.is_equal_approx(Vector3(1.3,1.2,1.3)),
			"Pedestal visible footprint equals preserved cover collider %d" % i)
		check(not ray(p+Vector3(0,1.6,3),p+Vector3(0,.85,-1)).is_empty(),
			"Crouched player is covered from same-floor observer at pedestal %d" % i)
		check(ray(p+Vector3(0,1.7,3),p+Vector3(0,1.7,-1)).is_empty(),
			"Standing player can be seen over pedestal %d" % i)
		check(ray(p+Vector3(1.1,1.6,3),p+Vector3(1.1,.85,-1)).is_empty(),
			"Player stepping out of cover becomes exposed %d" % i)
		observer.position = p+Vector3(0,0,3)
		observer.face_yaw(0)
		player.position = p+Vector3(0,0,-1)
		player.set_crouching(true)
		player.head.position.y = player.crouch_eye_height
		await frames(3)
		check(not observer.vision._check_sight(),"Actual guard vision cannot see crouched player behind pedestal %d" % i)
		player.set_crouching(false)
		player.head.position.y = player.stand_eye_height
		await frames(3)
		check(observer.vision._check_sight(),"Actual guard vision sees standing player over pedestal %d" % i)
	for pair in [[Vector3(18,0,8),Vector3(18,0,11)], [Vector3(18,0,22),Vector3(18,0,19)],
		[Vector3(11,0,15),Vector3(14,0,15)], [Vector3(25,0,15),Vector3(22,0,15)]]:
		player.position = pair[0]
		player.velocity = Vector3.ZERO
		await frames(3)
		check(ray(pair[0]+Vector3.UP,pair[1]+Vector3.UP).is_empty(),"Entrance has no invisible wall: "+str(pair[0]))
		check(await walk(player,[pair[1]]),"Player walks through courtyard entrance: "+str(pair[0]))
	var route: Array = []
	for i in range(1,33):
		var angle := TAU*i/32
		route.append(Vector3(18+3.1*cos(angle),0,15+3.1*sin(angle)))
	player.position = Vector3(21.1,0,15)
	player.velocity = Vector3.ZERO
	check(await walk(player,route),"Player completes the full fountain ring without snagging or falling")
	check(not ray(Vector3(15,1,8),Vector3(15,1,10)).is_empty(),"Dense hedge blocks actual sight ray")
	check(ray(Vector3(18.5,5.1,8),Vector3(18.5,5.1,10)).is_empty(),"Visible balustrade gap passes sight ray")
	check(not ray(Vector3(18.1325,5.1,8),Vector3(18.1325,5.1,10)).is_empty(),"Wood spindle blocks sight ray")
	check(not geometry.has_node("Cover/RestorationWest") and not geometry.has_node("Cover/RestorationEast"),"Depot floor is clear")
	for id in ["StairA","StairB"]:
		var stair := geometry.get_node(id)
		check(not stair.has_node("SlopeRail0") and not stair.has_node("SlopeRail1") and is_equal_approx(stair.get_node("LowerRamp/Collision").shape.size.z,2.7) and is_equal_approx(stair.get_node("UpperRamp/Collision").shape.size.z,2.7),"Full-width stair flights "+id)
	var correct_layers := true
	for body in geometry.find_children("*","CollisionObject3D",true,false):
		correct_layers = correct_layers and (body.collision_layer == 1 or body is Area3D)
	check(correct_layers,"Decoration uses world collision and never steals interaction rays")
	var statue := geometry.get_node("EnvironmentArt/Statue0/VisualPivot").get_child(0) as MeshInstance3D
	check(statue.material_override.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL,"Statues receive lighting")
	for mesh in geometry.get_node("EnvironmentArt/Roof").find_children("*","CollisionShape3D",true,false):
		check(false,"Roof must have no navigation collider: "+str(mesh.name))
	var t1 := level.get_node("Interactables/Painting_T1")
	check(t1.has_node("Frame/EnvironmentArt/Frame") and t1.has_node("Canvas") and t1.has_node("InspectionTarget"),"T1 imported frame and gameplay anchors preserved")
	var t2 := level.get_node("Interactables/Painting_T2")
	check(t2.has_node("Visual/EnvironmentArt/Frame"),"T2 frame remains inside reparented Visual")
	var t2_bounds := builder.compute_visual_bounds(t2.get_node("Visual"))
	check(t2_bounds.size.x <= 1.57 and t2_bounds.size.y <= 1.19 and t2_bounds.size.z <= .18,
		"T2 remains inside carry placement envelope")
	for id in ["S1","S2"]:
		var exhibit := level.get_node("NavigationRegion3D/ExhibitsExpansion/"+id)
		check(exhibit.has_node("Glass") and exhibit.has_node("Shards") and exhibit.has_node("Artifact"),"Independent case states: "+id)
	var source_text := FileAccess.get_file_as_string(Art.BASE+"scenes/museum_geometry.tscn")
	var has_tree_source_dependency := false
	for line in source_text.split("\n"):
		if line.begins_with("[ext_resource") and "tree_small_02_2k.gltf" in line:
			has_tree_source_dependency = true
	check(not has_tree_source_dependency,"Runtime scene has no original tree LOD0 dependency")
	for id in Apply.SCENES:
		var text := FileAccess.get_file_as_string(Art.BASE+"scenes/"+id+".tscn")
		check(not ".local/" in text and not "asset-design-preview" in text,"No authoring-only runtime dependency: "+id)
	print("Environment art verification: %d checks, %d failures" % [checks,failures])
	for sound in level.find_children("*","AudioStreamPlayer3D",true,false):
		sound.stop()
		sound.stream = null
	current_scene = null
	level.free()
	await process_frame
	quit(0 if failures == 0 else 1)
