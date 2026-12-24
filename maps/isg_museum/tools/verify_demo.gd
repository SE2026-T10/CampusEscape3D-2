extends SceneTree

## Museum interaction regression checks, updated for optional contract loot.
## godot --headless --path . --script res://maps/isg_museum/tools/verify_demo.gd

const SCENE := "res://maps/isg_museum/scenes/museum.tscn"
const IDS := [&"take_key", &"take_t1", &"take_t2", &"take_t3", &"take_rope"]
const PICKUPS := ["Key", "Painting_T1", "Painting_T2", "Painting_T3", "Rope"]
const POSITIONS := [Vector3(34,0,10.2), Vector3(1.7,4.5,12), Vector3(34.3,4.5,10), Vector3(18,4.5,1.8), Vector3(33.9,0,20.6)]
var failures := 0
var checks := 0
var level: Node3D


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("PASS: ", label)
	else:
		failures += 1
		push_error(label)


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func isolate() -> void:
	for guard: Guard in get_nodes_in_group("guards"):
		guard.set_physics_process(false)
		guard.agent.avoidance_enabled = false
		guard.velocity = Vector3.ZERO
		guard.vision.set_physics_process(false)
		guard.vision.reset()
		guard.hearing.set_physics_process(false)
		guard.get_node("Presentation").process_mode = Node.PROCESS_MODE_DISABLED
	level.get_node("Player").set_physics_process(false)
	level.get_node("Player/Noise").set_physics_process(false)
	level.get_node("StealthDirector").set_physics_process(false)


func fresh(quiet := true) -> void:
	paused = false
	if is_instance_valid(level):
		current_scene = null
		root.remove_child(level)
		level.free()
		await frames(2)
	level = (load(SCENE) as PackedScene).instantiate()
	root.add_child(level)
	current_scene = level
	# Audio uses real mixer time; accelerated physics checks do not test presentation.
	for guard in get_nodes_in_group("guards"):
		guard.get_node("Presentation").process_mode = Node.PROCESS_MODE_DISABLED
	if quiet:
		isolate()
	await frames(8)


func clean_start() -> bool:
	var manager := level.get_node("ObjectiveManager") as ObjectiveManager
	var player := level.get_node("Player")
	if player.tool_slots != [0, 0] or player.selected_slot != 0 or player.selected_tool != player.Tool.NONE:
		return false
	if manager.completed_count() != 0 or manager.get_state(&"escape") != ObjectiveManager.State.ACTIVE:
		return false
	for i in IDS.size():
		var pickup := level.get_node("Interactables/" + PICKUPS[i]) as Interactable
		var expected := ObjectiveManager.State.LOCKED if IDS[i] == &"take_t2" else ObjectiveManager.State.ACTIVE
		if manager.get_state(IDS[i]) != expected or not pickup.visible or not pickup.enabled or pickup.collision_layer != Interactable.LAYER:
			return false
	for door in level.get_node("NavigationRegion3D/Doors").get_children():
		if door.is_open or door.get_node("Panel").collision_layer != 1 or door.get_node("Passage").enabled:
			return false
		if door.name == &"Storage" and door.unlocked:
			return false
	return level.get_node("GameFlow").state == GameStateMachine.State.PLAYING \
		and level.get_node("Player").get_spawn_transform().origin.is_equal_approx(Vector3(18,0.1,35))


func aim_at(target: Node3D, feet: Vector3) -> void:
	var player := level.get_node("Player") as FirstPersonPlayer
	player.position = feet
	player.velocity = Vector3.ZERO
	player.camera.look_at(target.global_position, Vector3.UP)
	await frames(3)


func press_e(action := &"interact") -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = InputEventAction.new()
	event.action = action
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame


func reload_from(button: Button) -> void:
	var old_id := level.get_instance_id()
	button.pressed.emit()
	for i in 30:
		await process_frame
		if current_scene != null and current_scene.get_instance_id() != old_id:
			level = current_scene as Node3D
			isolate()
			await frames(8)
			check(level.scene_file_path == SCENE and clean_start(), "Menu reload restores museum and all pickup states")
			return
	check(false, "Menu reload finishes within bounded frames")


func permutations(values: Array) -> Array:
	if values.is_empty():
		return [[]]
	var result := []
	for i in values.size():
		var rest := values.duplicate()
		var first = rest.pop_at(i)
		for tail in permutations(rest):
			result.append([first] + tail)
	return result


func _run() -> void:
	await fresh()
	var manager := level.get_node("ObjectiveManager") as ObjectiveManager
	check(clean_start() and manager.is_graph() and manager.get_mandatory_ids() == [&"escape"], "Scene initializes optional loot and sole mandatory escape before child readiness")
	var entrance: Interactable = level.get_node("NavigationRegion3D/Doors/Entrance")
	await aim_at(entrance,Vector3(18,0,31.4))
	level.get_node("Player").camera.look_at(entrance.position+Vector3(0,1.4,0))
	await frames(3)
	await press_e()
	check(entrance.is_open and manager.completed_count() == 0, "Main entrance opens with E before any item is collected")
	level.get_node("GameFlow").pause()
	await reload_from(level.get_node("GameMenus").restart_button)
	check(level.get_node("Player").position.distance_to(Vector3(18,0.1,35)) < 0.12,
		"Restart returns to exterior spawn and recloses main entrance")
	manager = level.get_node("ObjectiveManager") as ObjectiveManager
	check(not level.get_node("ObjectiveHud").get_layout_controls().objectives.visible, "Checklist stays in the dossier instead of covering gameplay")
	var service: Interactable = level.get_node("NavigationRegion3D/Doors/Service")
	var service_player := level.get_node("Player") as FirstPersonPlayer
	await aim_at(service,Vector3(25.5,0,27))
	service_player.camera.look_at(service.position+Vector3(0,1.4,0))
	await frames(3)
	check(service_player.get_node("Interactor").find_target() == service,"Service door can be selected from lobby")
	await press_e()
	check(service.is_open and service.get_node("Passage").enabled,"E opens service door without key")
	check(service.get_prompt(service_player).contains("Đóng") and service.collision_layer == Interactable.LAYER,"Open door keeps a reachable close interaction")
	await press_e()
	check(not service.is_open and service.get_node("Panel").visible and service.get_node("Panel").collision_layer == 1
		and not service.get_node("Passage").enabled,"Second E restores panel collision and disables navigation link")
	var watcher := level.get_node("Guard_G1") as Guard
	watcher.position = Vector3(25,0,27)
	watcher.rotation.y = -PI/2
	service_player.position = Vector3(29,0,27)
	watcher.vision.set_physics_process(true)
	await frames(5)
	check(not watcher.vision.can_see_target,"Closed service door blocks actual guard vision")
	check(service.interact(service_player),"Service door opens from room side")
	await frames(5)
	check(watcher.vision.can_see_target,"Opening service door exposes player to actual guard vision")
	check(service.interact(service_player),"Service door can close from room side")
	await frames(5)
	check(not watcher.vision.can_see_target,"Closing door breaks actual guard line of sight")
	service.interact(service_player)
	service_player.position = Vector3(27,0,27)
	await frames(3)
	check(not service.interact(service_player) and service.is_open,"Door refuses to close through player standing in doorway")
	service_player.position = Vector3(29,0,27)
	watcher.position = Vector3(27,0,27)
	await frames(3)
	check(not service.interact(service_player) and service.is_open,"Door refuses to close through a guard")
	watcher.position = Vector3(7,0.1,15)
	watcher.vision.set_physics_process(false)
	watcher.vision.reset()
	service_player.position = Vector3(29,0,27)
	await frames(3)
	service.interact(service_player)
	level.get_node("GameFlow").pause()
	check(not service.interact(service_player) and not service.is_open,"Pause prevents door toggle")
	level.get_node("GameFlow").resume()
	var storage := level.get_node("NavigationRegion3D/Doors/Storage")
	service_player.position = Vector3(25.5,0,21)
	storage.submit_code(level.get_node("NavigationRegion3D/Doors/Storage").current_code(),service_player)
	await aim_at(level.get_node("Interactables/Rope"),Vector3(33.9,0,20.6))
	await press_e()
	var carrier = level.get_node("Player")
	check(carrier.tool_slots == [2, 0] and carrier.selected_tool == 2, "Rope first selects slot one")
	var hud := level.get_node("ObjectiveHud")
	var bar := level.get_node("CarryHud/ItemBar")
	check(bar.slots[0].text == "Dây thoát hiểm" and bar.slots[1].text == "—" and hud.get_message_text().contains("Ô 1"),
		"Rope-first HUD and pickup notice agree on the first slot")
	await press_e(&"item_slot_2")
	check(carrier.selected_slot == 1 and carrier.selected_tool == carrier.Tool.NONE,
		"Selecting an empty slot moves the highlight")
	check(manager.is_completed(&"take_rope") and not manager.is_completed(&"take_key")
		and not level.get_node("NavigationRegion3D/Doors/GalleryB").is_open
		and not level.get_node("NavigationRegion3D/Doors").has_node("RestorationShortcut"),
		"Camera-ray E collects rope early while K is missing and both doors remain closed")
	await aim_at(level.get_node("Interactables/Key"), POSITIONS[0])
	await press_e()
	var door := level.get_node("NavigationRegion3D/Doors/GalleryB")
	await press_e(&"item_slot_1")
	await aim_at(door, Vector3(25.5,4.5,10))
	carrier.camera.look_at(door.global_position + Vector3.UP * 1.4)
	await frames(3)
	check(bar.slots[1].text == "Chìa khóa B" and hud.get_prompt_text() == "[2] Chọn chìa khóa",
		"Gallery B prompts for the actual key slot after rope-first pickup")
	await press_e(&"use_item")
	check(not door.unlocked, "F with the rope cannot unlock Gallery B")
	await press_e(&"item_slot_2")
	check(carrier.tool_slots == [2, 1] and carrier.selected_tool == 1, "Second slot selects key after rope")
	check(hud.get_prompt_text() == "[F] Mở khóa", "Selecting the key offers F")
	await press_e(&"use_item")
	check(door.is_open and bar.slots[1].text == "—" and carrier.selected_tool == carrier.Tool.NONE,
		"Using the second-slot key opens B and clears only that slot")
	await aim_at(level.get_node("Interactables/EscapeWindow"), Vector3(34.1,4.5,27))
	check(hud.get_prompt_text() == "[1] Chọn dây", "Escape window prompts for first-slot rope")
	await press_e(&"item_slot_1")
	check(carrier.selected_tool == 2, "First slot reselects rope")
	await press_e(&"use_item")
	check(carrier.escape_window.rope_attached and bar.slots[0].text == "—" and not manager.is_finished(),
		"F attaches the first-slot rope without escaping")
	await fresh()
	manager = level.get_node("ObjectiveManager") as ObjectiveManager
	var exit := level.get_node("Interactables/EscapeWindow") as Interactable
	var player := level.get_node("Player") as FirstPersonPlayer
	for missing in IDS:
		manager.reset()
		for id in IDS:
			if id != missing:
				manager.complete(id)
		exit.rope_attached = false
		exit.attach_rope(player)
		var permitted: bool = exit._blocked_reason().is_empty()
		check(permitted == (missing != &"take_rope") and not manager.is_finished(), "Only missing rope blocks optional-loot escape; absent item: " + str(missing))
	var orders := permutations(Array(IDS))
	var all_orders := orders.size() == 120
	var legal_orders := 0
	for order in orders:
		if order.find(&"take_key") > order.find(&"take_t2"):
			continue
		legal_orders += 1
		manager.reset()
		for id in order:
			all_orders = manager.complete(id) and all_orders
		all_orders = all_orders and manager.get_state(&"escape") == ObjectiveManager.State.ACTIVE and not manager.is_finished()
	check(all_orders and legal_orders == 60, "All 60 valid optional collection orders (K before T2) preserve explicit escape without automatic WIN")
	await fresh()
	manager = level.get_node("ObjectiveManager") as ObjectiveManager
	exit = level.get_node("Interactables/EscapeWindow") as Interactable
	player = level.get_node("Player") as FirstPersonPlayer
	await aim_at(exit, Vector3(34.1, 4.5, 27))
	var interactor := player.get_node("Interactor") as PlayerInteractor
	check(interactor.find_target() == exit, "Escape Area is reachable by camera ray")
	await press_e()
	check(level.get_node("ObjectiveHud").get_layout_controls().message.text.contains("dây"), "Missing-rope E interaction displays HUD rejection")
	# A ray within reach must still stop at the world collision.
	var target := level.get_node("Interactables/Painting_T3") as Interactable
	var original := target.position
	player.set_crouching(true)
	player.head.position.y = player.crouch_eye_height
	target.position = Vector3(3.8, 5.3, 9.8)
	await aim_at(target, Vector3(3.0, 4.5, 10.5))
	check(interactor.find_target() == null, "Opaque plinth blocks a crouched pickup ray")
	await aim_at(target, Vector3(3.8, 4.5, 8.5))
	check(interactor.find_target() == target, "Same pickup is reachable from exposed side of plinth")
	player.set_crouching(false)
	player.head.position.y = player.stand_eye_height
	target.position = Vector3(18, 6, -0.2)
	await aim_at(target, Vector3(18, 4.5, 1.5))
	check(interactor.find_target() == null, "Room wall blocks interaction with pickup behind wall")
	target.position = original
	var gallery_door: Interactable = level.get_node("NavigationRegion3D/Doors/GalleryB")
	var closed_wall := level.get_node("NavigationRegion3D/Geometry/Floor2Rooms/ShortcutPartition_0")
	await aim_at(gallery_door, Vector3(25.5,4.5,10))
	player.camera.look_at(gallery_door.position + Vector3(0,1.4,0))
	await frames(3)
	check(interactor.find_target() == gallery_door, "Camera selects closed gallery door before its solid panel")
	await press_e()
	check(not gallery_door.is_open and gallery_door.get_node("Panel").collision_layer == 1, "Without K, E leaves gallery door physically closed")
	check(level.get_node("ObjectiveHud").get_layout_controls().message.text.contains("chìa khóa"), "Locked door explains missing key in HUD")
	check(not level.get_node("Interactables/Painting_T2").interact(player), "T2 cannot be collected before K")
	player.position = Vector3(32,4.5,19.5)
	check(closed_wall.collision_layer == 1, "Former shortcut is now solid world collision")
	for i in PICKUPS.size():
		var pickup := level.get_node("Interactables/" + PICKUPS[i]) as Interactable
		if PICKUPS[i] == "Rope":
			player.position = Vector3(25.5,0,21)
			level.get_node("NavigationRegion3D/Doors/Storage").submit_code(level.get_node("NavigationRegion3D/Doors/Storage").current_code(),player)
		await aim_at(pickup, POSITIONS[i])
		check(interactor.find_target() == pickup, "Camera ray finds " + PICKUPS[i])
		await press_e()
		if IDS[i] == &"take_t2":
			check(player.is_carrying() and pickup.state == pickup.State.CARRIED
				and not manager.is_completed(&"take_t2") and pickup.visual.is_visible_in_tree()
				and not pickup.enabled and pickup.collision_layer == 0,
				"E holds T2 visibly without completing its transport objective")
		else:
			var removed_artwork: bool = not pickup.get_node("Canvas").visible and pickup.get_node("Frame").is_visible_in_tree() if IDS[i] == &"take_t1" else not pickup.visible
			check(manager.is_completed(IDS[i]) and removed_artwork and not pickup.enabled and pickup.collision_layer == 0, "E collects artwork and removes interaction collision: " + PICKUPS[i])
		check(not pickup.interact(player), "Pickup cannot be collected twice: " + PICKUPS[i])
		if IDS[i] == &"take_key":
			await aim_at(gallery_door, Vector3(25.5,4.5,10))
			player.camera.look_at(gallery_door.position + Vector3(0,1.4,0))
			await frames(3)
			await press_e()
			check(not gallery_door.is_open, "E cannot bypass the key slot")
			check(player.selected_tool == 1, "First key pickup auto-selects slot one")
			await press_e(&"item_slot_1")
			await press_e(&"use_item")
			check(gallery_door.is_open and gallery_door.get_node("Panel").collision_layer == 0 and gallery_door.get_node("Passage").enabled,
				"F with selected key removes solid door collision and enables navigation passage")
	check(not level.get_node("NavigationRegion3D/Doors").has_node("RestorationShortcut"),"B-to-restoration doorway removed" )
	check(gallery_door.interact(player) and not gallery_door.is_open
		and gallery_door.interact(player) and gallery_door.is_open,"Gallery door can close and reopen after key unlock")
	check(not exit.rope_attached and not manager.is_completed(&"take_t2")
		and not get_first_node_in_group("museum_contract").collected_ids().has("t2"),
		"Rope is loose while carried T2 remains uncredited until depot delivery")
	var depot := level.get_node("Interactables/T2Depot") as Interactable
	await aim_at(depot, Vector3(34.2,4.5,24))
	player.camera.look_at(depot.global_position + Vector3(0,0.65,0))
	await frames(3)
	check(interactor.find_target() == depot, "Held T2 does not block camera interaction with depot")
	await press_e()
	check(manager.is_completed(&"take_t2") and not player.is_carrying(),
		"E at depot completes T2 transport and frees the player")
	check(not manager.is_finished() and level.get_node("GameFlow").state == GameStateMachine.State.PLAYING, "All items collected still requires explicit escape")
	var director := level.get_node("StealthDirector") as StealthDirector
	var guard := level.get_node("Guard_G1") as Guard
	await aim_at(exit, Vector3(34.1, 4.5, 27))
	level.get_node("Player").select_tool(2)
	await press_e(&"use_item")
	check(exit.rope_attached, "Rope attached before guard checks")
	for status in [StealthDirector.Status.SPOTTED, StealthDirector.Status.CHASE, StealthDirector.Status.CAUGHT]:
		director.status = status
		check(not exit.interact(player), "Exit refuses director state " + str(status))
	director.status = StealthDirector.Status.NONE
	guard.vision.can_see_target = true
	check(not exit.interact(player), "Live guard sight blocks exit before director aggregate updates")
	guard.vision.can_see_target = false
	guard.machine.request_transition(GuardStateMachine.CHASE, "verification", player.position)
	check(not exit.interact(player), "Live guard CHASE blocks exit before director aggregate updates")
	guard.reset_to_start()
	guard.set_physics_process(false)
	var mission := get_first_node_in_group("museum_contract")
	mission.accept_contract()
	for id in mission.selected_ids:
		manager.complete(StringName(mission.catalog[id].objective))
	await aim_at(exit, Vector3(34.1, 4.5, 27))
	await press_e()
	var flow := level.get_node("GameFlow") as GameFlow
	var menus := level.get_node("GameMenus") as GameMenus
	var contract_ui := get_first_node_in_group("museum_contract_ui")
	check(manager.is_finished() and flow.state == GameStateMachine.State.WIN and contract_ui.visible and contract_ui._is_result, "Successful camera-ray E escape shows contract result")
	check(director.status == StealthDirector.Status.ESCAPED and player.process_mode == Node.PROCESS_MODE_DISABLED and guard.process_mode == Node.PROCESS_MODE_DISABLED, "WIN freezes player and guard through StealthDirector")
	check(manager.escape_route == &"museum_rope", "Win records museum rope escape route")
	await reload_from(contract_ui.restart_button)
	# Restart with partial collection must likewise restore actual scene instances.
	level.get_node("Interactables/Painting_T1").interact(level.get_node("Player"))
	level.get_node("GameFlow").pause()
	await reload_from(level.get_node("GameMenus").restart_button)
	# Real perception and capture preserve the result until explicit restart.
	await fresh(false)
	level.get_node("Player").position = Vector3(25.5,0,21)
	level.get_node("NavigationRegion3D/Doors/Storage").submit_code(level.get_node("NavigationRegion3D/Doors/Storage").current_code(),level.get_node("Player"))
	level.get_node("Interactables/Rope").interact(level.get_node("Player"))
	player = level.get_node("Player") as FirstPersonPlayer
	# Also exercise full door/key restoration after an actual catch, not just WIN.
	level.get_node("Interactables/Key").interact(player)
	level.get_node("NavigationRegion3D/Doors/GalleryB").unlock_with_key(player)
	player.position = Vector3(32,4.5,16.5)

	player.set_physics_process(false)
	player.get_node("Noise").set_physics_process(false)
	player.position = Vector3(7, 0, 13)
	guard = level.get_node("Guard_G1") as Guard
	guard.position = Vector3(7, 0, 10.5)
	guard.rotation.y = PI
	guard.vision.reset()
	# Let the guard observe naturally before a patrol turn can face away.
	guard.stop_moving()
	guard.face_yaw(PI)
	var watching := guard.machine.get_state(GuardStateMachine.PATROL) as PatrolState
	watching.waiting = true
	watching.wait_left = 5.0
	director = level.get_node("StealthDirector") as StealthDirector
	var previous_id := level.get_instance_id()
	var caught := false
	for i in 600:
		await physics_frame
		if is_instance_valid(director) and director.status == StealthDirector.Status.CAUGHT:
			caught = level.get_node("GameFlow").state == GameStateMachine.State.CAUGHT
			break
	check(caught, "Real guard catch shows CAUGHT state and attempt result")
	await frames(180)
	level = current_scene
	check(level.get_instance_id() != previous_id and StealthDirector.find(level).catches == 1,
		"Catch automatically reloads at the entrance and preserves the count")
	check(level.get_node("Player").position.distance_to(Vector3(18, 0.1, 35)) < 0.12,
		"Automatic recovery returns the player to the exterior spawn")
	paused = false
	current_scene = null
	root.remove_child(level)
	level.free()
	await frames(3)
	print("Museum demo verification: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
