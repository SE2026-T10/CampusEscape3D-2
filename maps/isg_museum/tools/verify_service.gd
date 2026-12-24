extends SceneTree

var level: Node3D
var checks := 0
var failures := 0

func _initialize():
	run.call_deferred()

func check(value: bool,caption: String):
	checks += 1
	if value: print("PASS: ",caption)
	else:
		failures += 1
		push_error(caption)

func frames(count: int):
	for i in count: await physics_frame

func press_e():
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	var release := InputEventAction.new()
	release.action = &"interact"
	Input.parse_input_event(release)
	await frames(4)

func walk_to(player: Node3D,target: Vector3) -> bool:
	player.set_physics_process(true)
	for tick in 360:
		var direction := target-player.global_position
		direction.y = 0
		if direction.length() < .14:
			Input.action_release("move_forward")
			await frames(10)
			player.set_physics_process(false)
			return absf(player.position.y-target.y) < .15
		player.rotation.y = atan2(-direction.x,-direction.z)
		Input.action_press("move_forward")
		await physics_frame
	Input.action_release("move_forward")
	player.set_physics_process(false)
	return false

func run():
	level = load("res://maps/isg_museum/scenes/museum.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	await frames(8)
	var expansion := level.get_node_or_null("NavigationRegion3D/ServiceExpansion")
	if expansion == null:
		expansion = load("res://maps/isg_museum/scenes/service_expansion.tscn").instantiate()
		level.get_node("NavigationRegion3D").add_child(expansion)
	var contract := get_first_node_in_group("museum_contract")
	check(contract != null, "Real contract available")
	for guard: Guard in get_nodes_in_group("guards"):
		guard.set_physics_process(false)
		guard.agent.avoidance_enabled = false
		guard.vision.set_physics_process(false)
		guard.vision.reset()
		guard.hearing.set_physics_process(false)
		guard.get_node("Presentation").process_mode = Node.PROCESS_MODE_DISABLED
	var player := level.get_node("Player")
	player.set_physics_process(false)
	player.get_node("Noise").set_physics_process(false)
	level.get_node("StealthDirector").set_physics_process(false)
	await frames(15)
	var npc := expansion.get_node("Receptionist")
	var ui := expansion.get_node("ServiceUi")
	var captions := get_first_node_in_group("sound_captions") as Control
	var caption_bottom := captions.offset_bottom
	var status := captions.get_parent().get_node("PlayerStatus") as Control
	player.position = Vector3(31.1,0,27)
	player.camera.look_at(npc.global_position)
	await frames(5)
	check(player.get_node("Interactor").find_target() == npc,"Receptionist reachable by actual camera ray above counter")
	await press_e()
	check(ui.visible and ui.mode == "notice" and ui.questions.is_empty(), "Guest must bring the event ticket first")
	await press_e()
	contract.accept_contract()
	var ticket_number: String = contract.ticket_number
	await press_e()
	check(ui.mode == "greeting" and ui.dialogue.speaker.text == "BẠN", "Visitor asks for a pass")
	await press_e()
	check(ui.mode == "intro" and npc.get_node("Presentation").talking, "Receptionist explains verification")
	await press_e()
	check(ui.mode == "quiz" and player.modal_active and not paused, "Quiz locks movement but does not pause")
	check(root.get_visible_rect().encloses(ui.dialogue.get_global_rect()) and not ui.panel.visible, "Lower panel stays in view")
	check(not ui.dialogue.get_global_rect().intersects(captions.get_global_rect()), "Quiz leaves room for sound captions")
	check(not ui.dialogue.get_global_rect().intersects(status.get_global_rect()), "Quiz clears the player status card")
	ui.answers.get_child((ui.questions[0].correct+1)%4).pressed.emit()
	check(ui.wrong_count == 1 and ui.question_index == 0 and not contract.has_ticket, "Incorrect answer leaves the current question open")
	ui.answer(ui.questions[0].correct)
	var f := InputEventKey.new()
	f.physical_keycode = KEY_V
	f.pressed = true
	Input.parse_input_event(f)
	await frames(4)
	f.pressed = false
	Input.parse_input_event(f)
	check(ui.mode=="quiz" and ui.question_index == 1 and not level.get_node("ContractUI").visible, "V never reveals answers during the quiz")
	ui.close_panel()
	check(is_equal_approx(captions.offset_bottom, caption_bottom), "Leaving the quiz restores the caption position")
	check(ui.open_ticket(player), "Guest can inspect ticket away from quiz")
	ui.close_panel()
	await press_e()
	await press_e()
	await press_e()
	check(ui.wrong_count == 1 and ui.question_index == 0 and contract.ticket_number == ticket_number, "Returning always restarts questions and preserves errors and ticket number")
	for i in 2: ui.answer((ui.questions[0].correct+1)%4)
	check(ui.mode=="blocked" and is_equal_approx(ui.cooldown_left,30.0) and not contract.has_ticket, "Third error applies 30 seconds")
	ui.answer(ui.questions[0].correct)
	check(not contract.has_ticket and ui.question_index == 0, "Cooldown prevents rapid retry")
	await frames(220)
	check(not ui.visible and not player.modal_active and npc.get_node("Presentation").watching, "Rejection automatically ends conversation and activates watch")
	await press_e()
	check(ui.mode=="blocked" and ui.dialogue.hint.text.contains("giây"), "Returning during lockout shows time left")
	await press_e()
	var game := GameFlow.find(level)
	game.pause()
	var remaining: float = ui.cooldown_left
	for i in 10: await process_frame
	check(is_equal_approx(ui.cooldown_left,remaining), "Game pause freezes lockout timer")
	game.resume()
	player.position = Vector3(18,0,35)
	await frames(1580)
	check(ui.cooldown_left <= 0 and ui.wrong_count == 0, "Cooldown expires away from the counter")
	player.position = Vector3(31.1,0,27)
	player.camera.look_at(npc.global_position)
	await frames(5)
	await press_e()
	await press_e()
	await press_e()
	for i in 3: ui.answers.get_child(ui.questions[i].correct).pressed.emit()
	check(not contract.has_ticket and ui.question_index == 3, "Correct answers 1–3 do not grant a pass")
	ui.answers.get_child(ui.questions[3].correct).pressed.emit()
	check(contract.has_ticket and ui.mode == "granted" and not ui.answers.visible, "Fourth answer grants ticket in conversation")
	await press_e()
	check(not ui.visible and not player.modal_active,"E closes dialogue and restores player control")
	player.modal_active = true
	check(not ui.open_map(expansion.get_node("WallMap"),player),"Map cannot overlap another modal dialogue")
	player.modal_active = false
	player.keypad_active = true
	check(not ui.open_quiz(npc,player),"Quiz cannot overlap storage keypad")
	player.keypad_active = false
	var door_a := expansion.get_node("TicketGate_A")
	var door_b := expansion.get_node("TicketGate_B")
	contract.has_ticket = false
	player.position = Vector3(10.5,4.5,27)
	check(not door_a.interact(player) and not door_a.is_open,"Ticket gate refuses entry without ticket")
	contract.has_ticket = true
	check(door_a.get_prompt(player).contains("4 số") and door_a.get_prompt(player).contains("[V]"),
		"Verified ticket directs player to use its four-digit number at the reader")
	player.global_position = door_a.global_position + Vector3(-1.0, 0.0, 0.0)
	check(not door_a.interact(player) and not door_a.submit_code("0000", player), "A verified ticket still requires the correct PIN")
	var reader_a := door_a.get_node("WallReader") as Node3D
	player.camera.look_at(reader_a.global_position)
	await frames(4)
	check(player.get_node("Interactor").find_target() == reader_a, "Camera reaches wall reader before the wall collider")
	check(reader_a.interact(player) and door_a.keypad.visible, "The wall reader opens the keypad")
	await frames(2)
	check(not level.get_node("CarryHud/ItemBar").is_visible_in_tree() and not level.get_node("ObjectiveHud")._prompt_box.visible
		and not level.get_node("MuseumDocumentBar").visible, "Keypad hides gameplay prompts, item slots and document shortcuts")
	for digit in contract.ticket_number:
		door_a.keypad._button(digit)
	door_a.keypad._button("✓")
	check(door_a.is_open and contract.ticket_scanned and not door_a.keypad.visible, "Correct PIN opens gate A")
	check(door_b.unlocked and door_b.interact(player) and door_b.is_open,"One scan grants rights at both upper landing gates")
	check(door_b.get_node("Panel/CollisionShape3D").shape.size.x == 2.0,"Gate B covers full two-metre opening")
	check(door_a.get_node("Panel").collision_layer == 0 and door_a.get_node("Passage").enabled,"Opening ticket gate clears collision and enables nav link")
	check(door_a.interact(player) and not door_a.is_open and door_a.get_node("Panel").collision_layer == 1,"Solved ticket door still closes physically")
	check(door_a.interact(player) and door_a.is_open,"Solved ticket door can reopen")
	player.position = Vector3(10.5,4.5,27)
	check(await walk_to(player,Vector3(7.9,4.5,27)),"Real player crosses upper gate A on flat landing without falling")
	check(await walk_to(player,Vector3(10.5,4.5,27)),"Real player returns through upper gate A")
	player.position = Vector3(25.5,4.5,3)
	check(await walk_to(player,Vector3(28.1,4.5,3)),"Real player crosses upper gate B on flat landing without falling")
	check(await walk_to(player,Vector3(25.5,4.5,3)),"Real player returns through upper gate B")
	var nav_path := NavigationServer3D.map_get_path(level.get_world_3d().navigation_map,Vector3(25.5,4.95,3),Vector3(28.1,4.95,3),true)
	check(not nav_path.is_empty() and nav_path[-1].distance_to(Vector3(28.1,4.95,3)) < .8,"Open gate B has a connected baked navigation path")
	var map := expansion.get_node("WallMap")
	player.position = Vector3(32,0,25.7)
	player.camera.look_at(map.global_position)
	await frames(5)
	check(player.get_node("Interactor").find_target() == map,"Wall map reachable by actual camera ray")
	await press_e()
	check(ui.visible and ui.mode == "map" and ui.map_canvas.floor_index == 0,"E opens centred map on floor one")
	await frames(5)
	check(root.get_visible_rect().encloses(ui.panel.get_global_rect()),"Two-floor map UI fits in viewport")
	ui.map_buttons.get_child(1).pressed.emit()
	check(ui.map_canvas.floor_index == 1,"Map tab switches to upper floor")
	check(ui.saved_map,"Reading stores map access for this attempt")
	await press_e()
	player.position = Vector3(18,0,35)
	var m := InputEventKey.new()
	m.physical_keycode = KEY_M
	m.keycode = KEY_M
	m.pressed = true
	Input.parse_input_event(m)
	await frames(5)
	check(ui.visible and ui.mode == "map" and ui.source == null,"M reopens saved map away from wall")
	var flow := GameFlow.find(level)
	flow.pause()
	check(not ui.visible and not player.modal_active,"Pause closes map and releases modal lock")
	flow.resume()
	print("Service verification: %d checks, %d failures"%[checks,failures])
	for sound in level.find_children("*","AudioStreamPlayer3D",true,false):
		sound.stop()
		sound.stream = null
	current_scene = null
	level.free()
	await process_frame
	quit(0 if failures == 0 else 1)
