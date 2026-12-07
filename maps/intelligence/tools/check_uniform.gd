extends SceneTree
## Verify K17 with the real scene, E/F actions, bottle impacts and navigation.
const LEVEL := "res://maps/intelligence/scenes/intelligence_k17.tscn"
const M := preload("res://maps/intelligence/scripts/mission_controller.gd")
const G := preload("res://maps/intelligence/scripts/projection_guard.gd")
const Appearance := preload("res://maps/intelligence/scripts/military_appearance.gd")
const Cleanup := preload("res://tests/test_utils.gd")
var level: Node3D
var player: FirstPersonPlayer
var disguise: Node
var post: Guard
var flow: GameFlow
var objectives: ObjectiveManager
var inventory: PlayerInventory
var failed := 0
var scenario := "chain"

func _initialize() -> void:
	root.unfocusable = true
	run.call_deferred()

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--case="):
			scenario = arg.trim_prefix("--case=")
	change_scene_to_file(LEVEL)
	await scene_changed
	level = current_scene
	player = level.get_node("Player")
	disguise = level.get_node("Disguise")
	post = level.get_node("Guards/Guard6")
	flow = GameFlow.find(level)
	StealthDirector.find(level).player_caught.connect(func(guard): print("[K17 caught] ", guard.name, " An=",player.global_position," time=",flow.play_time))
	objectives = ObjectiveManager.find(level)
	inventory = PlayerInventory.find(level)
	await frames(30)
	# Fixed fixtures put An at the beginning of each test. All subsequent E/F
	# inputs, vision, navigation, pickups and holds use the game systems.
	match scenario:
		"chain", "early", "alarm":
			await check_bottles()
		"first", "other", "miss", "body", "exposed":
			await check_uniform()
		"radio-patrol":
			await check_radio_patrol()
		"yard-rendering":
			await check_yard_rendering()
		_:
			expect(false, "Unknown scenario")
	print("K17 UNIFORM PROTOTYPE ", "PASS " if failed == 0 else "FAIL ", scenario, " failed=", failed)
	current_scene = null
	level.queue_free()
	await frames(30)
	await Cleanup.settle_async_audio(self)
	quit(0 if failed == 0 else 1)

func check_yard_rendering() -> void:
	place(Vector3(-36,.05,35), Vector3(-36,1.5,28))
	await frames(24)
	var moon := level.get_node("K17Environment/Moon") as DirectionalLight3D
	var starting_distance := moon.directional_shadow_max_distance
	var starting_mode := moon.directional_shadow_mode
	var near_guard := level.get_node("Guards/Guard1") as Guard
	var distant_guard := level.get_node("Guards/Guard2") as Guard
	var entries: Array = distant_guard.get_meta(Appearance.SHADOW_CASTERS)
	var distant_meshes := entries.filter(func(entry: Array): return entry[4] != null)
	var animation := distant_guard.get_node("Presentation/AnimationPlayer") as AnimationPlayer
	var starting_animation_mode := animation.callback_mode_process
	place(Vector3(-36,.05,44), Vector3(-20,1.5,18))
	player.camera.make_current()
	await frames(24)
	expect(Appearance.shadow_band(near_guard) == 0 and Appearance.shadow_band(distant_guard) == 1,
		"yard keeps the near soldier intact and uses the distant soldier budget")
	expect(not distant_meshes.is_empty() and distant_meshes.all(func(entry: Array): return entry[0].mesh == entry[4]),
		"the distant soldier uses combined surfaces without hiding the model")
	expect(animation.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL,
		"only the distant soldier's pose uses the reduced visual cadence")
	expect(moon.directional_shadow_max_distance < starting_distance, "the main yard view limits distant moon shadows")
	var finale := level.get_node("Gameplay/ExtractionFinale")
	finale._apply_workshop_shadows()
	expect(moon.directional_shadow_max_distance == 24.0 and moon.directional_shadow_mode == starting_mode,
		"the workshop shot receives its established shadow settings")
	finale._restore_workshop_shadows()
	expect(moon.directional_shadow_max_distance == starting_distance, "the workshop shot restores the original moon distance")
	place(Vector3(-36,.05,35), Vector3(-36,1.5,28))
	await frames(24)
	expect(Appearance.shadow_band(distant_guard) == 0 and distant_meshes.all(func(entry: Array): return entry[0].mesh == entry[3]),
		"leaving the yard restores each original surface")
	expect(animation.callback_mode_process == starting_animation_mode, "leaving the yard restores the original animation cadence")
	expect(moon.directional_shadow_max_distance == starting_distance and moon.directional_shadow_mode == starting_mode,
		"leaving the yard restores the original moon shadows")

func check_radio_patrol() -> void:
	place(Vector3(43, .05, 52), Vector3(42, 1, 46))
	var guard := level.get_node("Guards/Guard3") as Guard
	var route := guard.patrol_route
	var size := route.get_point_count()
	var reached: Array[int] = []
	var stuck: Array[int] = []
	var states: Array[int] = []
	guard.got_stuck.connect(func(index): stuck.append(index))
	guard.ai_state_changed.connect(func(_from, to, _reason): states.append(to))
	guard.patrol_point_reached.connect(func(index):
		var offset := guard.global_position - route.get_point_position(index)
		if Vector2(offset.x, offset.z).length() > .66:
			expect(false, "Guard3 reports arriving outside patrol point " + str(index))
		reached.append(index))
	for _frame in range(10800):
		if reached.size() >= size * 3:
			break
		await frames(1)
	var ordered := true
	for i in reached.size():
		ordered = ordered and reached[i] == posmod(reached[0] + i, size)
	expect(reached.size() == size * 3 and ordered and stuck.is_empty(), "Guard3 visits all " + str(size * 3) + " route points in order without a stall")
	NoiseSystem.find(level).emit_noise(Vector3(4, .05, 7), NoiseEvent.Type.INTERACTION, "distraction", 1.0, 14.0)
	for _frame in range(4200):
		if states.has(GuardStateMachine.INVESTIGATE) and reached.size() > size * 3:
			break
		await frames(1)
	expect(states.has(GuardStateMachine.INVESTIGATE) and guard.machine.current == GuardStateMachine.PATROL
		and reached.size() > size * 3 and stuck.is_empty(), "Guard3 investigates audible noise and physically rejoins the patrol")
	expect(StealthDirector.find(level).catches == 0, "the patrol fixture runs without resetting the level")

func check_bottles() -> void:
	if scenario == "chain":
		check_side_hall()
	disguise.set_uniform(true)
	for id in [M.ENTER, M.UNIFORM, M.PASS, M.CODE, M.ARCHIVE, M.VAULT]:
		objectives.complete(id)
	level.get_node("Gameplay/VaultDoor").open()
	for _i in 2:
		inventory.add(ItemCatalog.BOTTLE)
	place(Vector3(4.0,-4,-44.25), Vector3(4,-3,-50.9))
	level.get_node("Gameplay/PowerNetwork").set_powered(&"surveillance", false)
	var camera: Node = get_first_node_in_group("k17_b1_surveillance")
	if camera:
		camera.hack()
	await frames(10)
	var entry := level.get_node("Guards/Guard4") as Guard
	print("[K17 test] before gate ",player.global_position," uniform=",disguise.uniforms," entry=",entry.global_position," angle=",entry.rotation.y)
	# Walk through the intersection during the real guard's alternate facing.
	for _i in 660:
		if (-entry.global_basis.z).dot(Vector3.BACK) < .2:
			break
		await frames(1)
	print("[K17 test] gate ready ",player.global_position," uniform=",disguise.uniforms," angle=",entry.rotation.y)
	await walk_to(Vector3(3.9,-4,-47))
	await walk_to(Vector3(-2.55,-4,-47))
	expect(not disguise.local_alarm, "An crosses the guard at mốc 6 without a knockout or alarm")
	if scenario == "alarm":
		disguise.raise_local_alarm("Báo động thử nghiệm", player.global_position, "TEST_ALERT")
	await throw_at(Vector3(-13.55,-3.98,-47))
	if scenario == "alarm":
		await frames(320)
		await walk_to(Vector3(4.1,-4,-47))
		await walk_to(Vector3(3.2,-4,-49.3))
		await walk_to(Vector3(2.75,-4,-50.0))
		await throw_at(Vector3(3.8,-3.96,-45.8))
		expect(post.global_position.distance_to(G.Config.POST) < .55, "alarm causes chốt 1 to remain at anchor")
		expect(post.bottle_search == G.BottleSearch.IDLE, "post refuses bottle when alarm is active")
		return
	expect(post.bottle_search != G.BottleSearch.IDLE, "post heard first bottle")
	await walk_to(Vector3(4.1,-4,-47))
	await walk_to(Vector3(3.2,-4,-49.3))
	await walk_to(Vector3(2.75,-4,-50.0))
	if scenario == "early":
		await throw_at(Vector3(3.8,-3.96,-45.8))
		expect(not (post.bottle_search in [G.BottleSearch.SECOND, G.BottleSearch.INSPECT]), "early bottle does not pull the post")
		await frames(100)
		return
	for _i in 1080:
		if post.bottle_search == G.BottleSearch.LISTEN:
			break
		await frames(1)
	expect(post.bottle_search == G.BottleSearch.LISTEN, "post traverses first landing and follow-on sweep")
	await throw_at(Vector3(3.8,-3.96,-45.8))
	expect(post.bottle_search in [G.BottleSearch.SECOND, G.BottleSearch.INSPECT], "post heard second bottle after sweep")
	for _i in 660:
		if post.bottle_search == G.BottleSearch.INSPECT:
			break
		await frames(1)
	await walk_to(Vector3(3.2,-4,-47.6))
	await walk_to(Vector3(-15,-4,-47))
	var lock := level.get_node("Gameplay/ArchiveLock") as Interactable
	await aim_at(lock.global_position)
	expect(player.get_node("Interactor").focused == lock, "archive reader is in reach")
	print("[K17 test] before hold ",lock.can_interact(player)," post=",post.global_position," state=",post.bottle_search," alarm=",disguise.local_alarm)
	await press("interact", 365)
	expect(lock.is_open, "An opens the reader with a real six-second hold")
	if lock.is_open:
		await walk_to(Vector3(-14.2,-4,-47))
		await walk_to(Vector3(-14.2,-4,-42))
		await walk_to(Vector3(-19,-4,-42.6))
		await aim_at(level.get_node("Gameplay/IntelligenceFile").global_position)
		await press("interact", 220)
		expect(level.get_node("Gameplay/Mission").has_file, "mandatory uniform allows actual dossier pickup")
	expect(StealthDirector.find(level).catches == 0, "not caught during chain")

func check_side_hall() -> void:
	var world := level.get_world_3d()
	for x in [-3.0, -10.2]:
		var ray := PhysicsRayQueryParameters3D.create(Vector3(x,-2.8,-46.9), Vector3(x,-2.8,-44.0), 1)
		expect(not world.direct_space_state.intersect_ray(ray).is_empty(), "wall closes old window at x=" + str(x))
	var destination := Vector3(-10.2,-4,-36.3)
	var path := NavigationServer3D.map_get_path(world.navigation_map, Vector3(4,-4,-35.5), destination, true)
	expect(not path.is_empty() and path[-1].distance_to(destination) < .8, "side hall remains reachable from the A/B fork")

func check_uniform() -> void:
	var actor := level.get_node("Guards/Guard1" if scenario == "first" else "Guards/Guard5") as Guard
	# Keep the chosen guard in the opening stance while the fixture settles.
	actor.set_physics_process(false)
	var anchor := Vector3(-24,0.05,39) if scenario in ["first", "body"] else Vector3(6.8,.05,-20.1)
	actor.global_position = anchor
	actor.rotation.y = 0
	place(anchor + Vector3.BACK * 1.21, anchor + Vector3.UP * 1.1)
	if scenario == "exposed":
		var entrance := level.get_node("Guards/Guard1") as Guard
		entrance.set_physics_process(false)
		entrance.rotation.y = PI / 2
		place(Vector3(-36,0,38), Vector3(-30,1,41.2))
		objectives.complete(M.ENTER)
		await frames(8)
		expect(not disguise.exposed_uniform, "the garage wall blocks uniform recognition")
		entrance.set_physics_process(true)
		place(anchor + Vector3.FORWARD * 3.4, anchor + Vector3.UP)
	elif scenario == "miss":
		# A side hit before the guard turns should raise the alarm.
		place(anchor + Vector3.RIGHT * 1.3, anchor + Vector3.UP)
	await frames(7)
	objectives.complete(M.ENTER)
	if scenario == "exposed":
		await frames(7)
		expect(disguise.exposed_uniform, "a real sight ray spots the clothes immediately")
		expect(actor.machine.current == GuardStateMachine.CHASE, "spotting enters chase")
		place(Vector3(-44,0,50), Vector3(-42,1,42))
		await frames(19 * 60)
		var team := level.get_node("Gameplay/Reinforcements")
		expect(team.spawned_count == 4, "exposure deploys four additional NPCs")
		var snapshot: Dictionary = team.get_checkpoint_state()
		team.restore_checkpoint_state({})
		expect(team.spawned_count == 0, "pre-exposure checkpoint clears dispatch")
		team.restore_checkpoint_state(snapshot)
		expect(team.spawned_count == 4, "alert checkpoint restores four NPCs")
		await recover_after_exposure()
		return
	await press("interact")
	if scenario == "miss":
		expect(disguise.knocks == 0 and disguise.local_alarm, "mistimed E raises an alarm")
		return
	expect(disguise.knocks == 1 and disguise.is_down(actor), "E knocks out the selected soldier")
	expect(not objectives.is_completed(M.UNIFORM), "knockout alone does not give the uniform")
	await aim_at(actor.global_position + Vector3.UP * .35)
	await press("interact")
	expect(disguise.uniforms and objectives.is_completed(M.UNIFORM), "a second E equips uniform")
	expect(disguise.carried == actor, "An is carrying the selected soldier")
	if scenario == "body":
		var witness := level.get_node("Guards/Guard3") as Guard
		witness.set_physics_process(false)
		witness.global_position = actor.global_position + Vector3(-.3,0,4)
		witness.rotation.y = 0
		await press("interact")
		await aim_at(witness.global_position + Vector3.UP)
		await frames(180)
		expect(disguise.bodies_found and disguise.local_alarm, "line of sight to the dropped body triggers an alarm")
		return
	await press("interact")
	var snapshot: Dictionary = disguise.get_checkpoint_state()
	disguise.restore_checkpoint_state({})
	disguise._restore_poses(null)
	expect(not disguise.is_down(actor) and not disguise.uniforms and actor.can_process(), "clean checkpoint restores the active soldier and clothes")
	disguise.restore_checkpoint_state(snapshot)
	disguise._restore_poses(null)
	expect(disguise.is_down(actor) and disguise.uniforms and disguise.knocks == 1, "later checkpoint restores uniform and fallen soldier")

func recover_after_exposure() -> void:
	# Isolate the recovery stage at a different guard's post.
	var donor := level.get_node("Guards/Guard2") as Guard
	donor.set_physics_process(false)
	donor.global_position = Vector3(-36,0,10.5)
	donor.rotation.y = 0
	place(Vector3(-36,.05,11.7), donor.global_position + Vector3.UP)
	await frames(8)
	await press("interact")
	await aim_at(donor.global_position + Vector3.UP * .35)
	await press("interact")
	expect(disguise.uniforms and disguise.local_alarm, "taking the uniform after exposure keeps the alarm")
	await press("interact")
	var latch := level.get_node("Gameplay/Security/PreparedLatch") as Interactable
	place(Vector3(41.2,0,5), latch.global_position)
	await aim_at(latch.global_position)
	await press("interact", 156)
	expect(level.get_node("Gameplay/Mission").backdoor_prepared, "An prepares B to open it quickly during the alarm")
	for id in [M.PASS,M.CODE,M.ARCHIVE,M.VAULT]:
		objectives.complete(id)
	place(Vector3(-11.75,-4,-50.05), Vector3(-8.8,-3,-50.05))
	await frames(8)
	for _i in range(2400):
		if post.check_left > 8.8:
			break
		await frames(1)
	expect(post.check_left > 8.8 and post.global_position.distance_to(G.Config.POST) < .55,
		"alerted post looks at its terminal without leaving the anchor")
	await walk_to(Vector3(-8.8,-4,-50.05))
	await walk_to(Vector3(-8.8,-4,-46.18))
	await walk_to(Vector3(-25.4,-4,-46.18))
	await aim_at(post.global_position + Vector3.UP * 1.1)
	await press("interact")
	expect(disguise.is_down(post), "An can reach and knock out the alarmed stationary post")
	await walk_to(Vector3(-15,-4,-47))
	var lock := level.get_node("Gameplay/ArchiveLock") as Interactable
	await aim_at(lock.global_position)
	await press("interact", 365)
	expect(lock.is_open, "alarm recovery can open the archive")
	if not lock.is_open:
		return
	await walk_to(Vector3(-14.2,-4,-47))
	await walk_to(Vector3(-14.2,-4,-42))
	await walk_to(Vector3(-19,-4,-42.6))
	await aim_at(level.get_node("Gameplay/IntelligenceFile").global_position)
	await press("interact", 220)
	expect(level.get_node("Gameplay/Mission").has_file and disguise.local_alarm, "alarm recovery reaches the genuine file pickup with the penalty active")
	if not level.get_node("Gameplay/Mission").has_file:
		return
	for point in [
		Vector3(-14.2,-4,-42), Vector3(-14.2,-4,-47), Vector3(-14,-4,-47.9),
		Vector3(1.4,-4,-47.9), Vector3(4,-4,-47), Vector3(4,-4,-35.5),
		Vector3(30,-4,-35.5), Vector3(30,0,-23),
		Vector3(41,0,-23), Vector3(41,0,-9), Vector3(36,0,-4),
		Vector3(36,0,1), Vector3(42,0,1), Vector3(42,0,8),
		Vector3(32.2,0,9), Vector3(32.2,0,15), Vector3(36,0,18),
		Vector3(26,0,21), Vector3(26,0,28), Vector3(36,0,42), Vector3(36,0,44.35)
	]:
		await walk_to(point)
		if flow.state != GameStateMachine.State.PLAYING:
			break
	var gate := level.get_node("Gameplay/Security/MaintenanceGate") as Interactable
	await aim_at(gate.global_position)
	await press("interact")
	Input.action_press("sprint")
	await walk_to(Vector3(36,0,51), true)
	Input.action_release("sprint")
	expect(flow.state == GameStateMachine.State.WIN and objectives.escape_route == &"maintenance",
		"recovery with the alarm active reaches WIN through B")

func throw_at(target: Vector3) -> void:
	await aim_at(target)
	print("[K17 test] intended impact=",target," actual=",inventory.find_landing()," post=",post.global_position)
	var selected := inventory.selected
	for i in range(3):
		inventory.select(i)
		if inventory.selected_item() == ItemCatalog.BOTTLE:
			selected = i
			break
	inventory.select(selected)
	await press("use_item")
	await frames(40)

func walk_to(target: Vector3, allow_win := false) -> void:
	for _i in 620:
		var d := Vector2(target.x - player.global_position.x, target.z - player.global_position.z)
		if d.length() < .31 or flow.state != GameStateMachine.State.PLAYING:
			break
		player.rotation.y = atan2(-d.x,-d.y)
		player.head.rotation = Vector3.ZERO
		player.camera.rotation = Vector3.ZERO
		Input.action_press("move_forward")
		await frames(1)
	Input.action_release("move_forward")
	await frames(4)
	var distance := Vector2(target.x-player.global_position.x,target.z-player.global_position.z).length()
	expect(distance < .65 or (allow_win and flow.state == GameStateMachine.State.WIN),
		"walk to " + str(target) + " actual " + str(player.global_position))

func place(position: Vector3, aim: Vector3) -> void:
	player.global_position = position
	player.velocity = Vector3.ZERO
	player.camera.look_at(aim)

func aim_at(target: Vector3) -> void:
	player.camera.look_at(target)
	await frames(4)

func press(action: StringName, hold := 2) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	root.push_input(event)
	await frames(hold)
	event = InputEventAction.new()
	event.action = action
	root.push_input(event)
	await frames(3)

func frames(count: int) -> void:
	for _i in count:
		if is_instance_valid(flow) and flow.state == GameStateMachine.State.PAUSED:
			flow.resume()
		await physics_frame

func expect(condition: bool, message: String) -> void:
	print("PASS " if condition else "FAIL ", message)
	if not condition:
		failed += 1
