extends SceneTree
## Copy outside the project and run from an empty directory with --main-pack.
## Depends only on shipped runtime classes/resources, never tests or build tools.
const BASE:="res://maps/intelligence/"
var failures: Array[String]=[]
func _init() -> void: _run.call_deferred()
func _run() -> void:
	for test_mode in [false,true]:
		var path := BASE + "scenes/" + ("intelligence_k17_test.tscn" if test_mode else "intelligence_k17.tscn")
		if change_scene_to_file(path) != OK:
			printerr("Cannot load packed scene " + path)
			quit(1)
			return
		await _frames(30)
		var player:=current_scene.get_node("Player") as FirstPersonPlayer
		player.set_physics_process(false)
		player.global_position=Vector3(8,.05,-20)
		player.camera.look_at(Vector3(8,1,-30))
		var mission:=current_scene.get_node("Gameplay/Mission") as K17MissionController
		mission.set_physics_process(false)
		var objectives := ObjectiveManager.find(current_scene)
		var disguise := current_scene.get_node_or_null("Disguise")
		var team:=current_scene.get_node("Gameplay/Reinforcements")
		_expect(current_scene.get_node("NavigationRegion3D/Sectors").get_child_count()==8,"Packed sector instances")
		_expect(current_scene.get_node("LightmapGI").light_data!=null,"Packed full-compound lightmap")
		_expect(current_scene.get_node("Guards").get_child_count()==(0 if test_mode else 6),"Packed initial actor count")
		_expect(current_scene.get_node("Gameplay/IntelligenceFile").position.y< -2,"Packed B1 document")
		var reader := current_scene.get_node_or_null("Gameplay/ArchiveLock") as Interactable
		if disguise == null or reader == null:
			printerr("Packed K17 scene is missing its disguise controller or archive reader")
			quit(1)
			return
		_expect(disguise.is_in_group("k17_disguise"), "Packed K17 disguise controller is active")
		_expect(not current_scene.has_node("Gameplay/ProjectionRig"), "Packed scene uses disguise without the obsolete projection rig")
		_expect(current_scene.has_node("Gameplay/ProjectionCheckpoint"), "Packed B1 checkpoint is present")
		_expect(not current_scene.has_node("NavigationRegion3D/Sectors/secure_vault/SideObservationGlass"),"Packed B1 has no old observation windows")
		var mandatory := objectives.get_mandatory_ids()
		_expect(objectives.is_graph() and mandatory.size() == (7 if test_mode else 8), "Packed mode-specific objective graph")
		_expect(mandatory.has(K17MissionController.UNIFORM) != test_mode, "Packed uniform objective is required in live mode only")
		_expect(PlayerInventory.find(current_scene).enabled,"Packed inventory is enabled")
		_expect(get_nodes_in_group("security_cameras").size()==3 and get_nodes_in_group("hiding_spots").size()==7,"Packed cameras and cover areas")
		_expect(current_scene.get_node("Gameplay/VaultKeypad") is CodeLock,"Packed interactive keypad")
		_expect(current_scene.has_node("Gameplay/VaultKeypad/Housing/Case"),"Packed unified keypad housing")
		var minimap:=current_scene.get_node("ObjectiveHud/Minimap")
		minimap.update_marker()
		_expect(minimap.layout.shapes_for(0,"walls").size()>50 and minimap.layout.stairs.size()==2,"Packed generated minimap resource includes geometry and both stairs")
		_expect(minimap.marker_local.distance_to(player.position)<.001 and minimap.floor_id==0,"Packed minimap follows actual player position")
		for id in [K17MissionController.ENTER, K17MissionController.PASS, K17MissionController.CODE,
				K17MissionController.ARCHIVE, K17MissionController.VAULT]:
			_expect(objectives.complete(id), "Packed mission advances through " + String(id))
		if test_mode:
			_expect(reader.can_interact(player), "Packed guardless mode can use the reader in civilian clothes")
		else:
			_expect(not reader.can_interact(player), "Packed live reader rejects civilian clothes")
			_expect(not objectives.complete(K17MissionController.FILE), "Packed dossier rejects progress without the uniform")
			await _check_uniform_pickup(player, disguise, objectives)
			player.global_position = Vector3(8, .05, -20)
		_expect(objectives.complete(K17MissionController.FILE), "Packed dossier advances after the required objectives")
		mission.time_left=110
		team._physics_process(0)
		mission.time_left=75
		team._physics_process(0)
		current_scene.get_node("Gameplay/PowerNetwork")._physics_process(0)
		_expect(current_scene.get_node("Gameplay/PowerNetwork").backup_active,"Packed backup follows extraction clock")
		_expect(team.spawned_count==(0 if test_mode else 4),"Packed dispatch honours mode")
		_expect(current_scene.get_node("Guards").get_child_count()==(0 if test_mode else 10),"Packed final actor count")
		for guard in current_scene.get_node("Guards").get_children():
			_expect(guard.has_node("Model/Hips/Torso/MilitaryChest"),"Packed military appearance, including late actors")
		var device:=current_scene.get_node("Gameplay/Sabotage")
		_expect(device.plant(),"Packed sabotage target accepts a valid post-file placement")
		_expect(current_scene.get_node("Gameplay/Sabotage/Target").hold_duration==5,"Packed target keeps five-second interaction")
		_expect(mission.try_extract(&"maintenance","Bảo trì"),"Packed armed extraction starts")
		await _frames(250)
		_expect(GameFlow.find(current_scene).state==GameStateMachine.State.WIN and device.detonated and device.detonations==1,"Packed finale/audio/effects complete exactly once")
		_expect(not minimap.is_visible_in_tree(),"Packed finale/results hide minimap")
		_expect(objectives.is_completed(K17MissionController.SABOTAGE),"Packed sabotage objective completes")
		StealthDirector.find(current_scene).reset_level()
		await _frames(10)
		_expect(team.spawned_count==0,"Packed restore clears reinforcements")
		_expect(not device.armed and not device.detonated,"Packed restore clears sabotage")
		_expect(minimap.marker_local.distance_to(player.position)<.001,"Packed checkpoint refreshes minimap position")
		_expect(not disguise.uniforms and disguise.knocks == 0 and not is_instance_valid(disguise.carried), "Packed retry restores civilian clothes and clears the body state")
		_expect(not objectives.is_completed(K17MissionController.UNIFORM), "Packed retry clears the uniform objective")
		print("[K17 pack] mode=", "guardless" if test_mode else "live", " checks complete")
		current_scene.queue_free()
		await _frames(40)
	for path in ["tools/check_pack.gd", "tools/build_k17.gd", "tests/k17_expansion_tests.gd", "docs/expansion-v3/VALIDATION.md", "docs/gameplay-v6/PLAN.md"]:
		_expect(not FileAccess.file_exists(BASE+path) and not FileAccess.file_exists(BASE+path+".remap"),"Development file excluded: "+path)
	for i in 4:
		OS.delay_msec(50)
		await process_frame
	for failure in failures: printerr(failure)
	print("K17 PACK PASSED" if failures.is_empty() else "K17 PACK FAILED")
	quit(0 if failures.is_empty() else 1)

func _check_uniform_pickup(player: FirstPersonPlayer, disguise: Node, objectives: ObjectiveManager) -> void:
	var guard := current_scene.get_node_or_null("Guards/Guard1") as Guard
	_expect(guard != null, "Packed live scene has the entry guard")
	if guard == null:
		return
	# Hold the guard in an open spot with his back to the player.
	guard.set_physics_process(false)
	guard.global_position = Vector3(-24, .05, 39)
	guard.rotation.y = 0.0
	player.global_position = guard.global_position + Vector3.BACK * 1.21
	player.camera.look_at(guard.global_position + Vector3.UP * 1.1)
	await _frames(7)
	await _press_interact()
	_expect(disguise.is_down(guard) and disguise.knocks == 1, "Packed interact input knocks out the entry guard")
	_expect(not objectives.is_completed(K17MissionController.UNIFORM), "A knockout alone does not satisfy the uniform objective")
	player.camera.look_at(guard.global_position + Vector3.UP * .35)
	await _frames(4)
	await _press_interact()
	_expect(disguise.uniforms and objectives.is_completed(K17MissionController.UNIFORM), "Taking the uniform from the guard completes the packed objective")
	_expect(disguise.carried == guard, "Taking the uniform starts carrying the guard")
	await _press_interact()
	_expect(not is_instance_valid(disguise.carried) and disguise.is_down(guard), "Packed interact input puts the guard down")

func _press_interact() -> void:
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	root.push_input(event)
	await _frames(2)
	event = InputEventAction.new()
	event.action = &"interact"
	root.push_input(event)
	await _frames(3)

func _expect(ok: bool,message: String) -> void:
	if not ok: failures.append(message)
func _frames(count: int) -> void:
	for i in count: await physics_frame
