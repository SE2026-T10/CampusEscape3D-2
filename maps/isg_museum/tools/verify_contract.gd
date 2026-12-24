extends SceneTree

## Contract state and real exit/restart integration. Exhibit mechanics have their
## own tests; completing objectives here isolates mission outcomes from furniture layout.
const SCENE := "res://maps/isg_museum/scenes/museum.tscn"
var level: Node3D
var contract: Node
var player: FirstPersonPlayer
var objectives: ObjectiveManager
var failures := 0
var checks := 0
var fixture_contract_index := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, caption: String) -> void:
	checks += 1
	if ok:
		print("PASS: ",caption)
	else:
		failures += 1
		push_error(caption)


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
	player = level.get_node("Player")
	player.set_physics_process(false)
	player.get_node("Noise").set_physics_process(false)
	level.get_node("StealthDirector").set_physics_process(false)
	contract = get_first_node_in_group("museum_contract")
	objectives = level.get_node("ObjectiveManager")


func silence() -> void:
	if not is_instance_valid(level):
		return
	for sound in level.find_children("*","AudioStreamPlayer3D",true,false):
		sound.stop()
		sound.stream = null


func fresh() -> void:
	paused = false
	if is_instance_valid(level):
		silence()
		current_scene = null
		level.free()
		await frames(3)
	level = load(SCENE).instantiate()
	level.get_node("MuseumContract").contract_index_override = fixture_contract_index
	root.add_child(level)
	current_scene = level
	isolate()
	await frames(20)


func press_e() -> void:
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	var release := InputEventAction.new()
	release.action = &"interact"
	Input.parse_input_event(release)
	await process_frame
	await frames(3)


func aim(target: Node3D, feet: Vector3) -> void:
	player.position = feet
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player.camera.rotation = Vector3.ZERO
	player.camera.look_at(target.global_position)
	await frames(4)


func press_key(code: Key) -> void:
	var press := InputEventKey.new()
	press.physical_keycode = code
	press.keycode = code
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	var release := InputEventKey.new()
	release.physical_keycode = code
	release.keycode = code
	Input.parse_input_event(release)
	await process_frame
	await frames(4)


func escape(expected := GameStateMachine.State.WIN, rope_slot := 1) -> bool:
	var exit := level.get_node("Interactables/EscapeWindow") as Interactable
	await aim(exit,Vector3(34.1,4.5,27))
	if player.get_node("Interactor").find_target() != exit:
		check(false,"Exit remains selectable by camera ray")
		return false
	check(not exit.interact(player), "E alone cannot attach the rope")
	await press_key(KEY_1 if rope_slot == 1 else KEY_2)
	check(player.slot_number(player.Tool.ROPE) == rope_slot and player.selected_tool == player.Tool.ROPE,
		"Rope is selected in pickup slot %d" % rope_slot)
	await press_key(KEY_F)
	check(exit.rope_attached and not level.get_node("ObjectiveManager").is_finished(), "F ties without ending the mission")
	await press_e()
	return level.get_node("GameFlow").state == expected


func restart_real() -> bool:
	var old_id := level.get_instance_id()
	var ui := get_first_node_in_group("museum_contract_ui")
	if ui and ui.visible and ui._is_result:
		ui.restart_button.pressed.emit()
	elif not level.get_node("GameFlow").restart():
		return false
	if await wait_for_transition(old_id):
		level = current_scene as Node3D
		isolate()
		await frames(20)
		return true
	return false


func wait_for_transition(old_id: int) -> bool:
	var deadline := Time.get_ticks_msec() + 120000
	var transition = root.get_node("SceneTransition")
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if not transition.busy and current_scene != null and current_scene.get_instance_id() != old_id:
			return true
	return false


func _run() -> void:
	await fresh()
	if contract == null:
		check(false,"Museum scene contains the contract manager")
		quit(1)
		return
	check(not contract.accepted and not contract.has_ticket and not contract.ticket_scanned,
		"New attempt begins without assigned contract or access ticket")
	check(contract.catalog.size() >= 10,"Catalog contains unique IDs for all room collectibles")
	check(objectives.get_mandatory_ids() == [&"escape"] and not objectives.is_finished(),
		"Only escape is mandatory; optional items cannot automatically win the level")
	check(objectives.get_state(&"escape") == ObjectiveManager.State.ACTIVE,
		"Escape objective is available independently of item checklist")
	var exit := level.get_node("Interactables/EscapeWindow") as Interactable
	check(not exit.interact(player),"Escape refuses a player without rope")
	check(contract.exit_failure() == "Bạn chưa nhận nhiệm vụ.","A run without talking to teammate is identified separately")
	check(not contract.scan_ticket() and not contract.ticket_scanned,"Ticket reader cannot grant access without a ticket")
	contract.grant_ticket()
	check(not contract.has_ticket, "Cannot issue a pass without an event ticket")
	objectives.complete(&"take_h1")
	check(not objectives.is_finished(),"Collecting an optional item before assignment keeps gameplay running")
	var teammate := level.get_node("NavigationRegion3D/Teammate") as Node3D
	var marker := teammate.get_node("MissionMarker") as Label3D
	await aim(teammate,Vector3(18,0,35))
	check(marker.visible, "Mission marker is visible from the spawn position")
	await aim(teammate,Vector3(20.5,0,33))
	check(player.get_node("Interactor").find_target() == teammate,"Teammate outside museum is selectable by camera ray")
	await press_e()
	var ui := get_first_node_in_group("museum_contract_ui")
	check(ui.visible and ui.dialogue.visible and not ui.panel.visible and player.modal_active and not paused,
		"E starts the lower-third conversation without stopping the world")
	await press_key(KEY_ESCAPE)
	check(not contract.accepted and not ui.visible and not player.modal_active, "Esc cancels before accepting")
	await press_e()
	await press_e()
	check(not contract.accepted and not teammate.get_node("Label").visible and not marker.visible, "Wait for reply with NPC tag and mission marker hidden")
	await press_e()
	check(contract.accepted and ui.dialogue.line.text == "OK!", "The player's reply accepts the contract")
	await frames(80)
	check(not ui.visible and not player.modal_active and teammate.get_node("Label").visible, "Reply restores movement and name")
	check(not marker.visible, "Accepted contract clears the mission marker")
	await press_key(KEY_J)
	check(ui.visible and ui.page == 1, "J opens the action plan")
	var documents := level.get_node("MuseumDocumentBar")
	await press_key(KEY_M)
	check(ui.visible and ui.page == 1 and documents.get_node("UnlockHint").is_visible_in_tree(),
		"Locked map shortcut explains how to unlock it over the active document")
	check(not level.get_node("CarryHud/ItemBar").is_visible_in_tree() and not level.get_node("ObjectiveHud")._prompt_box.visible,
		"Gameplay controls stay hidden behind the document")
	await press_key(KEY_J)
	await press_key(KEY_F)
	check(not ui.visible, "F no longer opens the ISG dossier")
	await press_key(KEY_K)
	check(ui.visible and ui.panel.visible and not ui._is_result and ui.page == 0, "K opens the dossier")
	check(root.get_visible_rect().encloses(ui.panel.get_global_rect()), "Dossier stays within viewport")
	await press_key(KEY_J)
	check(ui.visible and ui.page == 1, "J switches directly from objectives to the plan")
	await press_key(KEY_K)
	check(ui.visible and ui.page == 0, "K switches directly back to objectives")
	await press_key(KEY_K)
	check(not ui.visible and not player.modal_active,"K returns to play")
	contract.grant_ticket()
	check(contract.has_ticket and contract.scan_ticket() and contract.ticket_scanned, "One verified ticket can be scanned")
	var report: Dictionary = contract.report()
	check(contract.accepted and report.required.size() >= 2 and report.required.size() <= 3,
		"Teammate assigns one fixed contract with two to three targets")
	check(report.required.has("s1") and report.required.has("h1") and report.required.has("t1"),
		"First contract asks for bronze bird, silver medal and T1")
	check(report.collected.has("h1") and not report.missing.has("h1") and not contract.exit_failure().is_empty(),
		"Correct item collected before assignment counts after accepting contract")
	objectives.complete(&"take_b2")
	objectives.complete(&"take_a2")
	report = contract.report()
	check(report.collected.has("b2") and report.collected.has("a2") and report.missing.has("s1") and report.missing.has("t1")
		and not contract.exit_failure().is_empty(), "Extra artwork never substitutes for missing contract targets")
	objectives.complete(&"take_s1")
	objectives.complete(&"take_t1")
	report = contract.report()
	check(contract.exit_failure().is_empty() and report.missing.is_empty(),"All requested IDs complete contract assessment")
	check(not objectives.is_finished() and level.get_node("GameFlow").state == GameStateMachine.State.PLAYING,
		"Completing every contract target still requires explicit escape")
	contract.record_alarm("contract verification")
	contract.record_alarm("contract verification second")
	check(contract.report().alarms == 2,"Report counts distinct alarm events")
	check(not report.has("score") and not report.has("bonus") and not contract.catalog.s1.has("points"),
		"No points or bonuses remain in the catalog or result")
	await fresh()
	objectives.complete(&"take_rope")
	check(await escape(GameStateMachine.State.FAILED) and contract.last_report.reason == "Bạn chưa nhận nhiệm vụ.",
		"Leaving without accepting a mission fails")
	await fresh()
	contract.accept_contract()
	objectives.complete(&"take_rope")
	check(await escape(GameStateMachine.State.FAILED) and not objectives.is_finished(),
		"Rope permits retreat but cannot trigger victory without targets")
	ui = get_first_node_in_group("museum_contract_ui")
	check(ui.visible and ui._is_result and not contract.last_report.success and not level.get_node("GameMenus").failure_panel.visible,
		"Incomplete exit displays only the museum failure card")
	var missing := ui.content.get_node("MissingItems") as Label
	check(missing.is_visible_in_tree() and missing.text.split("\n").size() == 3
		and missing.text.contains(contract.catalog.s1.name) and missing.text.contains(contract.catalog.h1.name)
		and missing.text.contains(contract.catalog.t1.name), "All three missing names are visible without opening details")
	check(await restart_real() and not paused and not contract.accepted and not contract.has_ticket
		and not contract.ticket_scanned and contract.report().collected.is_empty()
		and not objectives.is_completed(&"take_rope"),"Real scene restart clears contract, ticket, loot and rope together")
	for variant in 4:
		fixture_contract_index = variant
		for extras in [false, true]:
			await fresh()
			contract.accept_contract()
			objectives.complete(&"take_key")
			objectives.complete(&"take_rope")
			for id in contract.selected_ids:
				objectives.complete(StringName(contract.catalog[id].objective))
			if extras:
				for id in contract.catalog:
					if id not in contract.selected_ids:
						objectives.complete(StringName(contract.catalog[id].objective))
			check(await escape(GameStateMachine.State.WIN, 2) and contract.last_report.success and contract.last_report.missing.is_empty()
				and not level.get_node("GameMenus").win_panel.visible,
				"Contract %d succeeds with all requested IDs, extras=%s" % [variant+1, extras])
		await fresh()
		contract.accept_contract()
		objectives.complete(&"take_key")
		objectives.complete(&"take_rope")
		var omitted: String = contract.selected_ids[1]
		var count := 5 + variant % 2
		for id in contract.selected_ids:
			if id != omitted:
				objectives.complete(StringName(contract.catalog[id].objective))
		for id in contract.catalog:
			if id not in contract.selected_ids and contract.collected_ids().size() < count:
				objectives.complete(StringName(contract.catalog[id].objective))
		check(await escape(GameStateMachine.State.FAILED, 2) and not contract.last_report.success
			and contract.last_report.collected.size() == count and contract.last_report.missing == [omitted]
			and contract.last_report.reason == "Chưa thu thập đủ hiện vật.",
			"Contract %d fails with %d items and missing only %s" % [variant+1, count, omitted])
		var summary := get_first_node_in_group("museum_contract_ui").content.get_node("MissingItems") as Label
		check(summary.is_visible_in_tree() and summary.text == "• " + contract.catalog[omitted].name,
			"Failure summary lists just the missing artwork")
	fixture_contract_index = 0
	# Live guard facts must block exit even before director aggregation updates.
	await fresh()
	objectives.complete(&"take_rope")
	var guard: Guard = level.get_node("Guard_G1")
	await aim(exit_for_level(),Vector3(34.1,4.5,27))
	await press_key(KEY_1)
	guard.vision.can_see_target = true
	check(player.use_tool() and exit_for_level().rope_attached, "Can attach rope in guard sight")
	check(not exit_for_level().interact(player),"Live guard sight prevents rope exit")
	guard.vision.can_see_target = false
	guard.machine.request_transition(GuardStateMachine.INVESTIGATE, "suspicion", player.position)
	check(contract.report().catches == 0, "Suspicion does not count as a catch")
	guard.machine.request_transition(GuardStateMachine.CHASE,"contract verification",player.position)
	check(not exit_for_level().interact(player),"Live chase prevents rope exit")
	await frames(8)
	check(contract.report().catches == 0, "Chase alone leaves the catch count at zero")
	guard.reset_to_start()
	guard.set_physics_process(false)
	var clock: float = GameFlow.find(level).play_time
	level.get_node("GameFlow").pause()
	await frames(8)
	check(GameFlow.find(level).play_time == clock, "Paused time is excluded")
	check(not exit_for_level().interact(player),"Paused game cannot execute an escape interaction")
	level.get_node("GameFlow").resume()
	# T2 stays uncredited while held or on the floor, then credits once at depot.
	fixture_contract_index = 3
	await fresh()
	objectives.complete(&"take_c2")
	objectives.complete(&"take_h2")
	contract.accept_contract()
	objectives.complete(&"take_key")
	var painting = level.get_node("Interactables/Painting_T2")
	await aim(painting,Vector3(34.3,4.5,10))
	await press_e()
	check(player.is_carrying() and not contract.report().collected.has("t2") and not objectives.is_completed(&"take_t2"),
		"T2 carried in hands is not credited in report")
	player.position = Vector3(32,4.5,16)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player.camera.rotation = Vector3.ZERO
	await frames(4)
	check(painting.try_drop() and not contract.report().collected.has("t2"),"Dropping T2 on floor still does not credit delivery")
	await aim(painting,Vector3(32,4.5,16))
	await press_e()
	var depot := level.get_node("Interactables/T2Depot") as Node3D
	await aim(depot,Vector3(34.2,4.5,24))
	await press_e()
	check(objectives.is_completed(&"take_t2") and contract.report().collected.has("t2")
		and contract.exit_failure().is_empty(),"Only E delivery at depot credits required T2")
	# Recovery keeps the contract, while a fresh scene restores all objects.
	var ticket: String = contract.ticket_number
	contract.grant_ticket()
	contract.scan_ticket()
	get_first_node_in_group("museum_service_ui").saved_map = true
	for count in range(1, 4):
		var key := level.get_node("Interactables/Key") as Node3D
		var rope := level.get_node("Interactables/Rope") as Node3D
		var door := player.gallery_door as Node3D
		check(not door.unlocked and not door.is_open and not exit_for_level().rope_attached,
			"Each attempt starts with Gallery B locked and the rope detached")
		var storage = level.get_node("NavigationRegion3D/Doors/Storage")
		player.position = Vector3(25.5, 0, 21)
		storage.submit_code(storage.current_code(), player)
		for tool_pickup in ([key, rope] if count % 2 == 1 else [rope, key]):
			var feet := Vector3(34, 0, 10.2) if tool_pickup == key else Vector3(33.9, 0, 20.6)
			await aim(tool_pickup, feet)
			await press_e()
		check(player.slot_number(player.Tool.KEY) == (1 if count % 2 == 1 else 2)
			and player.slot_number(player.Tool.ROPE) == (2 if count % 2 == 1 else 1),
			"Both physical pickups are available in pickup order")
		await aim(door, Vector3(25.5, 4.5, 10))
		player.camera.look_at(door.global_position + Vector3.UP * 1.4)
		await frames(3)
		player.select_tool(player.Tool.KEY)
		check(player.use_tool() and door.unlocked, "Key unlocks Gallery B on this attempt")
		await aim(exit_for_level(), Vector3(34.1, 4.5, 27))
		player.select_tool(player.Tool.ROPE)
		check(player.use_tool() and exit_for_level().rope_attached, "Rope attaches on this attempt")
		var director := level.get_node("StealthDirector") as StealthDirector
		var before: float = GameFlow.find(level).play_time
		director._catch(level.get_node("Guard_G1"))
		director._catch(level.get_node("Guard_G2"))
		director.set_physics_process(true)
		await frames(5)
		check(director.catches == count and GameFlow.find(level).state == GameStateMachine.State.CAUGHT
			and level.get_node("StealthHud")._caught.visible and not get_first_node_in_group("museum_contract_ui").visible,
			"Catch shows shared countdown and increments once")
		var old_level := level.get_instance_id()
		await frames(180)
		if not await wait_for_transition(old_level):
			check(false, "Countdown reloads the museum")
			quit(1)
			return
		check(true, "Countdown reloads the museum")
		level = current_scene
		isolate()
		check(contract.accepted and contract.contract_info.number == 4 and contract.ticket_number == ticket
			and player.tool_slots == [0, 0] and player.selected_slot == 0 and player.selected_tool == player.Tool.NONE
			and not contract.has_ticket and not contract.ticket_scanned and contract.collected_ids().is_empty()
			and get_first_node_in_group("museum_service_ui").saved_map and contract.report().catches == count
			and GameFlow.find(level).play_time >= before,
			"Recovery restores contract and cumulative stats while clearing access and loot")
		if count == 1:
			var transition := root.get_node("SceneTransition")
			transition.busy = true
			paused = true
			for shortcut in [KEY_K, KEY_V, KEY_J, KEY_M]:
				await press_key(shortcut)
				check(not player.modal_active, "Document shortcut %s is blocked during recovery" % OS.get_keycode_string(shortcut))
			paused = false
			transition.busy = false
			await press_key(KEY_K)
			check(player.modal_active, "The dossier opens again after recovery")
			await press_key(KEY_K)
	objectives.complete(&"take_rope")
	check(await escape(GameStateMachine.State.FAILED), "Second incomplete attempt ends in failure")
	ui = get_first_node_in_group("museum_contract_ui")
	var old_level_id := level.get_instance_id()
	ui._buttons.get_child(1).pressed.emit()
	await wait_for_transition(old_level_id)
	# Allow the menu's focus/scroll callbacks to settle before unloading the scene.
	for tick in 5:
		await process_frame
	check(not paused and current_scene != null and current_scene.has_node("MapScroll")
		and get_first_node_in_group("museum_contract") == null,
		"Return to menu leaves the failed run and unpauses")
	print("Museum contract verification: %d checks, %d failures"%[checks,failures])
	var menu := current_scene
	current_scene = null
	if is_instance_valid(menu):
		menu.free()
	await process_frame
	quit(0 if failures == 0 else 1)


func exit_for_level() -> Interactable:
	return level.get_node("Interactables/EscapeWindow") as Interactable
