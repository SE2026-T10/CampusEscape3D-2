extends "res://maps/isg_museum/tools/capture_contract.gd"

func shot(name: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var directory := "res://.local/venetian-night-v2/dialogue/%d/" % root.size.x
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var image := root.get_texture().get_image()
	if image.save_png(directory + name + ".png") != OK:
		push_error("Could not save " + name)
		quit(1)
	print("Captured ",name)

func run() -> void:
	level = load("res://maps/isg_museum/scenes/museum.tscn").instantiate()
	level.get_node("MuseumContract").contract_index_override = 3 if "--contract-04" in OS.get_cmdline_user_args() else 0
	root.add_child(level)
	current_scene = level
	# Let the window settle before opening a conversation that closes on focus loss.
	for i in 32: await process_frame
	var flow: GameFlow = level.get_node("GameFlow")
	if flow.state == GameStateMachine.State.PAUSED:
		flow.resume()
	var player = level.get_node("Player")
	player.set_physics_process(false)
	player.get_node("Noise").set_physics_process(false)
	level.get_node("StealthDirector").set_physics_process(false)
	for guard in get_nodes_in_group("guards"):
		guard.process_mode = Node.PROCESS_MODE_DISABLED
	for debug in get_nodes_in_group("debug_visuals"):
		if debug is Node3D:
			debug.hide()
	var teammate := level.get_node("NavigationRegion3D/Teammate")
	player.position = Vector3(18,0,35)
	player.camera.look_at(Vector3(19.5,1.6,30))
	await shot("entrance-n0")
	player.position = Vector3(20.5,0,33.55)
	player.camera.look_at(teammate.global_position + Vector3.UP * .23)
	var sheet := level.get_node("ContractUI")
	teammate.interact(player)
	await shot("n0")
	sheet.advance_dialogue()
	sheet.advance_dialogue()
	await shot("reply")
	sheet.close_sheet()
	sheet.open_contract()
	await shot("dossier")
	sheet.show_page(1)
	await shot("plan")
	sheet.close_sheet()
	var service := level.get_node("NavigationRegion3D/ServiceExpansion")
	player.position = Vector3(31.1,0,27)
	var npc := service.get_node("Receptionist")
	player.camera.look_at(npc.global_position + Vector3.UP * .06)
	var ui := service.get_node("ServiceUi")
	npc.interact(player)
	await shot("guest")
	ui.advance_dialogue()
	await shot("reception")
	ui.advance_dialogue()
	await shot("quiz")
	if ui.questions.size() != 4:
		push_error("Capture interrupted before quiz")
		quit(1)
		return
	for i in 3:
		ui.answer((ui.questions[0].correct + 1) % 4)
	await shot("blocked")
	ui.close_panel()
	ui._process(30.0)
	npc.interact(player)
	ui.advance_dialogue()
	ui.advance_dialogue()
	for i in 4:
		if i == 2:
			await shot("number")
		ui.answer(ui.questions[i].correct)
	await shot("granted")
	ui.close_panel()
	level.get_node("ObjectiveManager").complete(&"take_h2")
	sheet.open_contract()
	await shot("stamp")
	sheet.close_sheet()
	ui.open_ticket(player)
	await shot("ticket")
	ui.close_panel()
	for sound in level.find_children("*","AudioStreamPlayer3D",true,false):
		sound.stop()
		sound.stream = null
	current_scene = null
	level.free()
	await process_frame
	quit()
