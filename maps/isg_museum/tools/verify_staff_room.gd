extends SceneTree

const SCENE := "res://maps/isg_museum/scenes/museum.tscn"
var level: Node3D
var guard
var player: FirstPersonPlayer
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool,text: String) -> void:
	checks += 1
	if ok:
		print("PASS: ",text)
	else:
		failures += 1
		push_error(text)


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func until(predicate: Callable,count := 2400) -> bool:
	for i in count:
		if predicate.call():
			return true
		await physics_frame
	return predicate.call()


func fresh() -> void:
	paused = false
	if is_instance_valid(level):
		current_scene = null
		level.free()
		await frames(3)
	level = (load(SCENE) as PackedScene).instantiate()
	root.add_child(level)
	current_scene = level
	guard = level.get_node("Guard_G3")
	player = level.get_node("Player")
	player.set_physics_process(false)
	player.get_node("Noise").set_physics_process(false)
	for actor: Guard in get_nodes_in_group("guards"):
		if actor == guard:
			continue
		actor.set_physics_process(false)
		actor.agent.avoidance_enabled = false
		actor.vision.set_physics_process(false)
		actor.vision.reset()
		actor.hearing.set_physics_process(false)
		actor.get_node("Presentation").process_mode = Node.PROCESS_MODE_DISABLED
	level.get_node("StealthDirector").set_physics_process(false)
	await frames(20)


func noise(kind: NoiseEvent.Type,at: Vector3,intensity := -1.0,radius := -1.0) -> void:
	level.get_node("NoiseSystem").emit_noise(at,kind,"environment",intensity,radius)
	await frames(8)


func aim(target: Node3D,feet: Vector3) -> void:
	player.position = feet
	player.velocity = Vector3.ZERO
	player.camera.look_at(target.global_position)
	await frames(4)


func press_e() -> void:
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = InputEventAction.new()
	event.action = &"interact"
	Input.parse_input_event(event)
	await process_frame
	await frames(3)


func walk(points: Array) -> bool:
	player.set_physics_process(true)
	player.get_node("Noise").set_physics_process(true)
	for destination: Vector3 in points:
		var reached := false
		for i in 500:
			var offset := destination-player.position
			offset.y = 0
			if offset.length() < 0.15:
				reached = true
				break
			player.rotation.y = atan2(-offset.x,-offset.z)
			Input.action_press("move_forward")
			await physics_frame
		Input.action_release("move_forward")
		if not reached:
			player.set_physics_process(false)
			return false
	await frames(12)
	player.set_physics_process(false)
	return true


func fan_covers(point: Vector3) -> bool:
	var indicator := level.get_node("Guard_G3/GuardIndicator")
	if not indicator.fan.visible or indicator.fan_mesh.get_surface_count() == 0:
		return false
	var vertices: PackedVector3Array = indicator.fan_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in range(0, vertices.size(), 3):
		var a := vertices[i]
		var b := vertices[i+1]
		var c := vertices[i+2]
		if Geometry2D.point_is_inside_triangle(Vector2(point.x, point.z), Vector2(a.x, a.z),
				Vector2(b.x, b.z), Vector2(c.x, c.z)):
			return true
	return false


func verify_fan() -> void:
	var door := level.get_node("NavigationRegion3D/Doors/Staff")
	var indicator := level.get_node("Guard_G3/GuardIndicator")
	var doorway := Vector3(26.2,0,10)
	player.position = doorway
	player.camera.look_at(guard.vision.global_position)
	await frames(10)
	check(not guard.vision.can_see_target and not indicator.fan.visible, "Closed door hides G3 and the floor overlay")
	door.interact(player)
	await frames(12)
	check(guard.vision.can_see_target and fan_covers(doorway), "Open doorway is in sight and highlighted beyond desk")
	player.camera.look_at(doorway + Vector3(0.4,0,0))
	await frames(9)
	check(not player.camera.is_position_in_frustum(guard.vision.global_position) and fan_covers(doorway),
		"Looking down at the exposed floor keeps the doorway fan visible")
	var front := Vector3(30.55,0,11.9)
	check(fan_covers(front) and not fan_covers(Vector3(32.2,0,12)), "Standing exposure resumes beyond the solid desk")
	for z in [10.57, 11.13, 12.04, 12.53, 13.48]:
		check(fan_covers(Vector3(31.42, 0, z)) and not fan_covers(Vector3(31.6, 0, z)),
			"Exposed floor reaches the desk edge without crossing the desk at z=" + str(z))
	player.set_crouching(true)
	await frames(9)
	check(not fan_covers(front), "Crouched player has a gap in the fan behind the desk")
	guard.set_physics_process(false)
	guard.vision.rotation.y = 0.0
	for depth in [0.5, 1.0, 1.5, 2.0, 3.0]:
		player.position = Vector3(31.5 - depth, 0, 12)
		await frames(8)
		# The exact edge can vary with capsule contact and radial sampling.
		if depth == 1.5:
			print("Cover boundary at 1.5 m: visible=", guard.vision.can_see_target)
		else:
			check(guard.vision.can_see_target == (depth > 1.5) and fan_covers(player.position) == (depth > 1.5),
				"Crouched sight and floor agree at %.1f m from desk" % depth)
	player.position = doorway
	await frames(8)
	check(guard.vision.can_see_target and fan_covers(doorway), "Crouching in the open doorway does not hide the player")
	player.set_crouching(false)
	player.camera.look_at(guard.vision.global_position)
	await frames(9)
	check(fan_covers(front), "Standing restores the fan")
	guard.set_physics_process(false)
	guard.vision.rotation.y = deg_to_rad(50)
	await frames(9)
	check(not fan_covers(doorway) and not guard.vision.can_see_target, "Turning away removes the exposed doorway from the fan")
	guard.vision.rotation.y = 0
	guard.stand_up()
	guard.position = Vector3(33.65, 0, 11.6)
	await frames(9)
	check(fan_covers(doorway) and guard.vision.can_see_target, "After G3 moves, the fan follows his standing eyes")
	door.interact(player)
	await frames(8)
	check(not guard.vision.can_see_target and not indicator.fan.visible and not indicator.meter.visible,
		"Closing the door removes the floor and detection indicators")


func verify_hearing() -> void:
	var visited: Array[int] = []
	guard.patrol_point_reached.connect(func(i: int): visited.append(i))
	var peer: Guard = level.get_node("Guard_G1")
	var listener := peer.hearing
	listener.global_position = guard.hearing.global_position
	listener.set_physics_process(true)
	check(guard.hearing.get_script() == listener.get_script() and guard.hearing.sensitivity == listener.sensitivity
		and guard.hearing.wall_factor == listener.wall_factor and guard.hearing.min_loudness == listener.min_loudness,
		"G3 inherits the same hearing sensor and tuning as G1")
	for sample in [
		[NoiseEvent.Type.RUN, Vector3(25.5,0,12), -1.0,-1.0, false],
		[NoiseEvent.Type.RUN, Vector3(28.5,0,8), -1.0,-1.0, false],
		[NoiseEvent.Type.WALK, Vector3(31,0,12), 0.2,2.0, false],
		[NoiseEvent.Type.WALK, Vector3(34,0,11), -1.0,-1.0, true],
		[NoiseEvent.Type.WALK, Vector3(34,0,11.7), 0.2,2.0, true],
		[NoiseEvent.Type.RUN, Vector3(34,0,8), -1.0,-1.0, true],
	]:
		listener.reset()
		guard.hearing.reset()
		var before: int = guard.hearing.reported_count
		await noise(sample[0],sample[1],sample[2],sample[3])
		check(guard.hearing.reported_count == listener.reported_count and (guard.hearing.reported_count > before) == sample[4],
			"G3 and G1 agree on sound %d at %s, radius %s" % [sample[0],sample[1],sample[3]])
	check(guard.phase == &"rising", "Ordinary audible footsteps start an inspection")
	var estimate: Vector3 = guard.room_point(guard.hearing.last_estimate)
	check(await until(func(): return guard.phase == &"searching", 160)
		and guard.machine.get_current_state().target.is_equal_approx(estimate),
		"G3 investigates the latest hearing estimate after standing up")
	check(await until(func(): return guard.phase == &"seated_watch", 2200), "After a noise search G3 resumes scanning from the chair")
	check(visited == [0,1,2,3,4,5], "Inspection after a hearing estimate still covers all six desk stops")


func _run() -> void:
	await fresh()
	check(guard.phase == &"seated_watch" and guard.is_seated() and guard.vision.is_physics_processing(),"G3 starts seated with active sight")
	await verify_hearing()
	await fresh()
	await verify_fan()
	await fresh()
	await noise(NoiseEvent.Type.RUN,Vector3(18,0,35))
	check(guard.phase == &"seated_watch","Distant noise does not trigger inspection")
	player.position = Vector3(30.55,0,12)
	player.set_crouching(true)
	await frames(260)
	check(not guard.vision.can_see_target and guard.phase == &"seated_watch","Desk covers crouched player during a seated scan")
	player.set_crouching(false)
	guard.sit_and_watch()
	await frames(7)
	check(guard.vision.can_see_target,"Standing at the same spot exposes the player")
	await fresh()
	# Safe route follows E -> C -> north end of A -> D with actual crouch footsteps.
	var interior := level.get_node("NavigationRegion3D/Geometry/StaffInterior")
	check(not interior.has_node("FilingCabinet"), "Staff circulation stays clear")
	check(interior.get_node("Desk").position.is_equal_approx(Vector3(32.2,0.55,12)), "Desk A keeps its cover footprint")
	check(level.get_node("Interactables/Key").position.is_equal_approx(Vector3(34.95,1.2,10.2)), "Key stays on locker D")
	player.position = Vector3(26.1,0,10)
	Input.action_press("crouch")
	check(await until(func(): return guard.scan_yaw > deg_to_rad(45.0), 1000),
		"Player can wait outside the closed door until G3 looks south")
	level.get_node("NavigationRegion3D/Doors/Staff").interact(player)
	check(await walk([Vector3(30.45,0,10.8)]) and guard.phase == &"seated_watch",
		"Crouched player crosses the exposed entrance to desk cover while G3 looks away")
	check(await until(func(): return guard.scan_yaw > deg_to_rad(48.0), 1000), "Player can wait for G3 to look south")
	check(await walk([Vector3(30.45,0,8.9),Vector3(34,0,8.9),Vector3(34,0,10.2)]),"Crouched player can reach locker D via the north end")
	Input.action_release("crouch")
	check(player.get_node("Noise").steps_emitted > 0 and guard.phase == &"seated_watch","Safe route with real footsteps does not trigger an investigation")
	var key := level.get_node("Interactables/Key") as Interactable
	await aim(key,Vector3(34,0,10.2))
	check(player.get_node("Interactor").find_target() == key,"New key position is reachable by camera")
	await press_e()
	check(level.get_node("ObjectiveManager").is_completed(&"take_key") and guard.phase == &"seated_watch","Taking K quietly completes objective without provoking G3")
	player.set_crouching(false)
	player.head.position.y = player.stand_eye_height
	var board := level.get_node("NavigationRegion3D/Geometry/StaffInterior/MaintenanceBoard")
	await aim(board,Vector3(28.7,0,16))
	await press_e()
	var reader := level.get_node("StaffReader")
	check(reader.panel.visible and reader._calendar_mode,"E opens the monthly calendar")
	check(not paused,"Reading keeps world running")
	var real_clock: Callable = board.time_provider
	var fake_now := {"day":31,"month":12,"year":2026,"hour":23,"minute":59,"second":59,"weekday":4}
	board.time_provider = func(): return fake_now
	board.refresh_clock()
	await frames(65)
	check(reader.body.text.contains("31/12/2026") and board.get_code() == "3112","Calendar and door code follow current date")
	fake_now.merge({"day":1,"month":1,"year":2027,"hour":0,"minute":0,"second":0,"weekday":5},true)
	await frames(65)
	check(reader.body.text.contains("01/01/2027") and board.current_date.year == 2027,"Live calendar rolls over day, month and year")
	check(board.get_code() == "0101" and not reader.body.text.contains("14/03"),"Puzzle code changes with the calendar date")
	board.time_provider = real_clock
	board.refresh_clock()
	await press_e()
	check(not reader.panel.visible,"E closes document without immediately reopening it")
	var note := level.get_node("NavigationRegion3D/Geometry/StaffInterior/CodeNote")
	check(note.position.is_equal_approx(Vector3(32.2,1.112,11.04)) and note.scale.x < 0.3,"G is a small note pinned next to the desk lamp")
	await aim(note,Vector3(30.6,0,11))
	await press_e()
	check(reader.panel.visible and reader.body.text.contains("DDMM"),"Code note explains day/month puzzle")
	check(reader.panel.get_global_rect().get_center().distance_to(root.get_visible_rect().get_center()) < 2
		and root.get_visible_rect().encloses(reader.panel.get_global_rect()),
		"Paper reading sheet is centred on viewport")
	await press_e()
	check(not interior.has_node("ShiftLog"),"Shift handover book has been removed")
	await aim(note,Vector3(30.6,0,11))
	await press_e()
	check(reader.panel.visible and interior.get_node("KeyLabelText").text.contains("TẦNG 2"),"Key rack has the room B label")
	var close_event := InputEventAction.new()
	close_event.action = &"pause"
	close_event.pressed = true
	Input.parse_input_event(close_event)
	await process_frame
	close_event = InputEventAction.new()
	close_event.action = &"pause"
	Input.parse_input_event(close_event)
	await process_frame
	check(not reader.panel.visible and not paused,"Escape closes document before opening pause menu")
	await fresh()
	var staff := level.get_node("NavigationRegion3D/Geometry/StaffInterior")
	check(staff.find_children("NoisyBottle*", "", false, false).is_empty(), "Both bottles and their triggers are gone")
	for at in [Vector3(34.7,0,14.9), Vector3(34.8,0,15.4)]:
		player.position = at
		await frames(12)
	check(guard.hearing.reported_count == 0 and guard.phase == &"seated_watch", "Former bottle positions emit no contact noise")
	await fresh()
	# A visible player prompts investigation. Withdraw during the stand-up.
	var visited_h: Array[int] = []
	guard.patrol_point_reached.connect(func(index: int): visited_h.append(index))
	player.position = Vector3(30.55,0,12)
	guard.sit_and_watch()
	check(await until(func(): return guard.phase == &"rising", 120),"Real sight suspicion starts the stand-up")
	player.position = Vector3(18,0.1,35)
	var search_positions: Array[Vector3] = []
	for tick in 1500:
		await physics_frame
		if tick%60 == 0:
			search_positions.append(guard.position)
		if guard.phase == &"seated_watch":
			break
	check(search_positions.any(func(p): return p.x < 31),"H search physically passes west side of A")
	check(visited_h == [0,1,2,3,4,5],"G3 physically visits all six H waypoints in order")
	check(guard.phase == &"seated_watch" and guard.position.distance_to(Vector3(34.1,0,12)) < 0.15,"Unsuccessful H inspection returns to chair B and resumes watching")
	# Fully visible player legitimately raises red alert and can be caught.
	await noise(NoiseEvent.Type.RUN,Vector3(33.8,0,13.6))
	player.position = Vector3(33.8,0,13.6)
	guard.face_yaw(3.0)
	check(await until(func(): return guard.machine.current == GuardStateMachine.CHASE,360),"Confirmed real sight triggers red pursuit")
	check(guard.vision.has_last_known_position,"Chase is backed by an actual last sighting")
	var director := level.get_node("StealthDirector") as StealthDirector
	director.set_physics_process(true)
	var old_id := level.get_instance_id()
	var caught := false
	var reloaded := false
	for tick in 700:
		await physics_frame
		if current_scene != null and current_scene.get_instance_id() != old_id:
			level = current_scene
			guard = level.get_node("Guard_G3")
			reloaded = true
			break
		if director.status == StealthDirector.Status.CAUGHT:
			caught = true
			break
	check(caught,"G3 pursuit can actually catch player")
	# Contract mode keeps the caught summary until the player chooses Restart.
	var result_ui := level.get_node("ContractUI")
	var contract := get_first_node_in_group("museum_contract")
	if caught and not contract.last_report.success:
		result_ui.restart_button.pressed.emit()
		for tick in 60:
			await process_frame
			if current_scene != null and current_scene.get_instance_id() != old_id:
				level = current_scene
				guard = level.get_node("Guard_G3")
				reloaded = true
				break
	await frames(12)
	check(reloaded and guard.phase == &"seated_watch" and level.get_node("Interactables/Key").visible
		and not level.get_node("ObjectiveManager").is_completed(&"take_key"),"Caught reload restores seated watch, key and room state")
	await fresh()
	player.position = Vector3(33.8,0,13.5)
	player.rotation.y = PI
	player.get_node("Noise").set_physics_process(true)
	player.set_physics_process(true)
	Input.action_press("sprint")
	Input.action_press("move_forward")
	await frames(40)
	Input.action_release("sprint")
	Input.action_release("move_forward")
	player.set_physics_process(false)
	player.get_node("Noise").set_physics_process(false)
	check(guard.hearing.reported_count >= 1 and guard.phase != &"seated_watch","Actual sprint footsteps from PlayerNoise wake G3")
	player.position = Vector3(18,0.1,35)
	check(await until(func(): return guard.phase == &"seated_watch",2400),"G3 resumes seated watch after runner withdraws")
	await noise(NoiseEvent.Type.RUN,Vector3(33.8,0,13.6))
	player.position = Vector3(33.8,0,13.6)
	guard.face_yaw(3.0)
	check(await until(func(): return guard.machine.current == GuardStateMachine.CHASE,360),"Escape fixture reaches genuine red pursuit")
	player.position = Vector3(18,0.1,35)
	check(await until(func(): return guard.phase == &"seated_watch",3000),"Losing player during chase leads through search and return to chair, not permanent pursuit")
	guard.position = Vector3(25.5,0,10)
	var staff_door := level.get_node("NavigationRegion3D/Doors/Staff")
	await frames(3)
	if staff_door.is_open:
		staff_door.interact(player)
	guard.return_to_seat()
	check(await until(func(): return guard.phase == &"seated_watch",1800) and staff_door.is_open,
		"G3 stranded outside opens its staff door and physically returns to chair")
	for quiet_mode in ["walk","crouch"]:
		await fresh()
		player.position = Vector3(28.5,0,12)
		player.rotation.y = 0.0
		player.get_node("Noise").set_physics_process(true)
		player.set_physics_process(true)
		await frames(5)
		if quiet_mode == "crouch":
			Input.action_press("crouch")
		Input.action_press("move_forward")
		await frames(40)
		Input.action_release("move_forward")
		Input.action_release("crouch")
		player.set_physics_process(false)
		player.get_node("Noise").set_physics_process(false)
		check(player.get_node("Noise").steps_emitted > 0 and guard.hearing.reported_count == 0,
			"Actual quiet movement does not alert G3 by sound: " + quiet_mode)
	# End audio explicitly before freeing an accelerated physics fixture.
	for audio in level.find_children("*","AudioStreamPlayer3D",true,false):
		audio.stop()
		audio.stream = null
	await frames(5)
	paused = false
	current_scene = null
	level.free()
	await frames(3)
	print("Staff room verification: %d checks, %d failures"%[checks,failures])
	quit(0 if failures == 0 else 1)
