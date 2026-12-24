extends RefCounted

## Museum Heist navigation and exit regressions. Called from tests/test_scene.gd.

const LEVEL_SCENE := "res://maps/museum/scenes/museum_heist.tscn"
const GUARD_SCENE := "res://maps/museum/scenes/npc/museum_guard.tscn"
const TestUtils := preload("res://tests/test_utils.gd")

var failures: Array[String] = []
var _host: Node


func run(host: Node) -> Array[String]:
	_host = host
	await _check_preparation_and_starting_door()
	await _check_guard_skeletal_animations()
	_check_exhibition_artwork()
	await _check_capture_resets_mission()
	await _check_hiding_system()
	await _check_full_playthrough()
	await _check_navigation_and_guards()
	await _check_starting_door_escape()
	await _check_exit_interaction()
	return failures


func _check_exhibition_artwork() -> void:
	var level := (load(LEVEL_SCENE) as PackedScene).instantiate()
	var wings := level.get_node("MuseumDecor/MuseumWings")
	var painting_names := [
		"HistoricalDiptychLeft",
		"HistoricalDiptychRight",
		"AncientGalleryArtworkLeft",
		"AncientGalleryArtworkRight",
		"AncientGalleryArtworkFeature",
	]
	for painting_name: String in painting_names:
		var painting := wings.get_node_or_null(painting_name) as Node3D
		_expect(painting != null, "%s should be integrated into MuseumWings." % painting_name)
		if painting == null:
			continue
		_expect(is_equal_approx(painting.position.y, 1.9),
			"%s should hang at a consistent gallery viewing height." % painting_name)
		_expect(painting.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"%s must remain visual-only and not obstruct player or guard movement." % painting_name)

	var sculpture := wings.get_node_or_null("CanovaSculpture")
	var label: Label3D = null
	if sculpture != null:
		label = sculpture.get_node_or_null("ExhibitionLabel") as Label3D
	_expect(label != null and label.text == "TERPSICHORE, LYRA PLAYER\nAFTER ANTONIO CANOVA",
		"The Ancient Gallery should include the reused Canova sculpture with its exhibit label.")
	if sculpture != null:
		_expect(sculpture.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"The Canova sculpture must remain visual-only to preserve navigation clearance.")
	var pocket_watch := wings.get_node_or_null("AncientDisplayCase/AncientPocketWatch")
	_expect(pocket_watch != null
		and not pocket_watch.find_children("*", "MeshInstance3D", true, false).is_empty(),
		"The Ancient Gallery display case should show the reused pocket watch model.")
	level.free()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append("[museum-heist] " + message)


func _check_guard_skeletal_animations() -> void:
	var level := (load(LEVEL_SCENE) as PackedScene).instantiate()
	await TestUtils.add_level_and_wait_for_navigation(_host, level, Vector3(-15, 0.05, 0))

	var guards: Array[Node] = level.find_children("*", "Guard", true, false)
	_expect(guards.size() == 5, "Museum Heist should contain five MuseumGuard actors.")
	for guard_node: Node in guards:
		var guard := guard_node as Guard
		_expect(is_instance_valid(guard) and guard.has_node("Model/VisualPivot/GuardRig/Skeleton3D"),
			"%s should use the Museum skeletal guard visual." % guard_node.name)
		if not is_instance_valid(guard) or not guard.has_node("Model/VisualPivot/GuardRig/Skeleton3D"):
			continue

		var skeleton := guard.get_node("Model/VisualPivot/GuardRig/Skeleton3D") as Skeleton3D
		var player := guard.get_node("Model/AnimationPlayer") as AnimationPlayer
		_expect(skeleton != null and skeleton.get_bone_count() == 65,
			"%s should contain a 65-bone guard skeleton." % guard_node.name)
		_expect(player != null,
			"%s should contain an AnimationPlayer." % guard_node.name)
		if player == null:
			continue

		var has_idle := player.has_animation("idle")
		var has_walk := player.has_animation("walk")
		var has_run := player.has_animation("run")
		_expect(has_idle and has_walk and has_run,
			"%s should expose idle, walk, and run clips." % guard_node.name)
		if not (has_idle and has_walk and has_run):
			continue

		var skins_valid := true
		var mesh_count := 0
		for child: Node in skeleton.get_children():
			if child is MeshInstance3D:
				mesh_count += 1
				var mesh_instance := child as MeshInstance3D
				skins_valid = skins_valid and mesh_instance.skin != null
		_expect(mesh_count >= 9 and skins_valid,
			"%s should contain nine skinned guard meshes." % guard_node.name)

		player.play("walk")
		player.seek(0.10, true)
		skeleton.force_update_all_bone_transforms()
		var left_leg := skeleton.find_bone("mixamorig_LeftLeg")
		var pose_a := skeleton.get_bone_pose(left_leg)
		player.seek(0.65, true)
		skeleton.force_update_all_bone_transforms()
		var pose_b := skeleton.get_bone_pose(left_leg)
		_expect(left_leg >= 0 and not pose_a.is_equal_approx(pose_b),
			"%s walk playback should rotate the left leg bone." % guard_node.name)

		player.play("run")
		player.seek(0.10, true)
		_expect(player.current_animation == "run",
			"%s should expose and play the chase run clip." % guard_node.name)

		player.play("idle")
		player.advance(0.1)
		_expect(player.current_animation == "idle",
			"%s should return to the idle clip when stationary." % guard_node.name)

	level.queue_free()
	await _physics_frames(3)


func _check_preparation_and_starting_door() -> void:
	var level := (load(LEVEL_SCENE) as PackedScene).instantiate()
	var ready: bool = await TestUtils.add_level_and_wait_for_navigation(_host, level, Vector3(-15, 0.05, 0))
	_expect(ready, "Navigation map did not sync for the preparation test.")
	await _physics_frames(3)

	var player := level.get_node("Player") as FirstPersonPlayer
	var door := level.get_node("StartingDoor") as StartingDoor
	var flow := level.get_node("GameFlow") as GameFlow
	var objectives := level.get_node("Gameplay/ObjectiveManager") as ObjectiveManager
	var guards := level.get_node("Guards") as Node3D
	var stealth := level.get_node("StealthDirector") as StealthDirector
	var hud := level.get_node("ObjectiveHud") as ObjectiveHud
	var interactor := player.get_node("Interactor") as PlayerInteractor

	_expect(flow.state == GameStateMachine.State.PREPARATION and flow.play_time > 0.0,
		"Museum Heist counts time in PREPARATION before the entrance opens.")
	_expect(not door.is_opening and not door.is_open and is_zero_approx(door._hinge.rotation.y),
		"The StartingDoor must be visibly closed when the scene loads.")
	_expect(not objectives.active and objectives.get_ids().is_empty(),
		"Mission objectives must remain uninitialized during preparation.")
	_expect(guards.process_mode == Node.PROCESS_MODE_DISABLED and not stealth.can_process(),
		"Guards and StealthDirector must be inactive during preparation.")
	_expect(not hud.mission_visible and not hud._panel.visible and not level.get_node("StealthHud").visible,
		"Mission and stealth HUDs must be hidden during preparation (mission=%s, panel=%s, stealth=%s)." % [
			hud.mission_visible, hud._panel.visible, level.get_node("StealthHud").visible])
	for guard_node in guards.find_children("*", "Guard", true, false):
		var guard := guard_node as Guard
		_expect(is_instance_valid(guard) and guard.is_inside_tree() and not guard.can_process()
			and guard.vision != null
			and not guard.vision.can_process() and guard.vision.detection == 0.0,
			"Every guard must remain in the scene tree while its processing and detection are inactive during preparation.")

	_check_welcome_sign(level, player)
	await _check_preparation_area(player, level)

	var closed_panel := door.get_node("Hinge/DoorLeaf/DoorPanel") as StaticBody3D
	var door_ray := PhysicsRayQueryParameters3D.create(Vector3(-19, 1.4, 0), Vector3(-21, 1.4, 0), 1)
	var closed_hit: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(door_ray)
	_expect(not closed_hit.is_empty() and closed_hit.collider == closed_panel,
		"The closed entrance panel must physically block the doorway.")

	_aim_at_starting_door(player, door)
	await _physics_frames(3)
	_expect(interactor.focused == door and interactor.get_prompt_text() == "[E] Open Door",
		"Looking at the nearby entrance must show the existing E interaction prompt.")
	var prompt_parts := ObjectiveHud.split_prompt(interactor.get_prompt_text())
	_expect(prompt_parts == PackedStringArray(["E", "Open Door"])
		and hud._prompt_box.visible and hud._prompt_key.text == "E" and hud._prompt.text == "Mở cửa",
		"The visible HUD prompt should identify E and the Open Door action.")

	player.global_position = player.get_spawn_transform().origin + Vector3(0, 0, 4)
	player.velocity = Vector3.ZERO
	_aim_at_starting_door(player, door)
	await _physics_frames(3)
	await _physics_frames(10)
	_expect(interactor.focused == null and interactor.get_prompt_text() == "",
		"The prompt must disappear when the player leaves interaction range.")
	_expect(is_zero_approx(hud._prompt_box.modulate.a),
		"The interaction prompt should fade away after leaving interaction range.")
	await _press_physical_e()
	_expect(not door.is_opening and not door.is_open,
		"Pressing E outside interaction range must not open the entrance.")

	player.global_position = player.get_spawn_transform().origin
	player.velocity = Vector3.ZERO
	_aim_at_starting_door(player, door)
	await _physics_frames(3)
	_expect(flow.toggle_pause(), "Preparation should be pausable with the pause action.")
	await _physics_frames(2)
	_expect(flow.state == GameStateMachine.State.PAUSED, "Pausing preparation should show the paused state.")
	_expect(flow.toggle_pause(), "Preparation should resume from the pause action/menu.")
	await _physics_frames(2)
	_expect(flow.state == GameStateMachine.State.PREPARATION and not _host.get_tree().paused,
		"Resume must return to PREPARATION, not start the mission.")

	_aim_at_starting_door(player, door)
	await _physics_frames(3)
	_expect(interactor.find_target() == door, "The player must focus the entrance before opening it.")
	await _press_physical_e()
	_expect(door.is_opening and not door.is_open and flow.state == GameStateMachine.State.PREPARATION,
		"Pressing E should animate the door without starting the mission early.")
	await _press_physical_e()
	_expect(not door.interact(player), "Repeated interaction must be refused while the door is opening.")
	await _physics_frames(12)
	_expect(flow.state == GameStateMachine.State.PREPARATION and not objectives.active
		and guards.process_mode == Node.PROCESS_MODE_DISABLED and not stealth.can_process(),
		"Guards, detection, objectives, and gameplay must remain inactive during the opening animation.")
	_expect(await _wait_until(func(): return door.is_open, 3.0),
		"The door-opening animation did not finish.")
	await _physics_frames(4)
	_expect(door.is_open and not door.is_opening
		and is_equal_approx(door._hinge.rotation.y, deg_to_rad(door.open_angle_degrees)),
		"The StartingDoor must finish its rotation before mission start.")
	_expect(flow.state == GameStateMachine.State.PLAYING and objectives.active
		and objectives.current() == ObjectiveManager.ENTER_LIBRARY,
		"The mission should start and activate its first objective only after the door opens.")
	_expect(guards.process_mode == Node.PROCESS_MODE_INHERIT and stealth.can_process(),
		"Guards and StealthDirector must activate when the mission starts.")
	_expect(hud.mission_visible and level.get_node("StealthHud").visible,
		"The mission HUDs must appear when the mission starts.")
	_expect(flow.machine.history.count(GameStateMachine.State.PLAYING) == 1
		and not flow.start_mission(),
		"Repeated inputs must not trigger mission start more than once.")
	for guard_node in guards.find_children("*", "Guard", true, false):
		var guard := guard_node as Guard
		_expect(guard.can_process() and guard.vision.can_process(),
			"Guard movement and vision processing must be enabled after mission start.")

	player.global_position = player.get_spawn_transform().origin
	player.velocity = Vector3.ZERO
	player.rotation.y = -PI / 2.0
	Input.action_press("move_forward")
	for _frame in 180:
		if player.global_position.x > -19.0:
			break
		await _host.get_tree().physics_frame
	Input.action_release("move_forward")
	var blocking_collider = player.get_last_slide_collision().get_collider() \
		if player.get_slide_collision_count() > 0 else null
	var blocker_name := str(blocking_collider.name) if blocking_collider else "none"
	_expect(player.global_position.x > -19.0,
		"The player must be able to walk through the opened StartingDoor into the museum (x=%.2f, blocker=%s)." % [
			player.global_position.x, blocker_name])
	await _check_wayfinding_alerts(level)

	var restart_requests: Array[String] = []
	flow.change_scene = func(path: String): restart_requests.append(path)
	_expect(flow.restart() and restart_requests == [LEVEL_SCENE],
		"Restart must request the Museum Heist scene.")
	level.queue_free()
	await _physics_frames(2)

	var restarted := (load(LEVEL_SCENE) as PackedScene).instantiate()
	ready = await TestUtils.add_level_and_wait_for_navigation(_host, restarted, Vector3(-15, 0.05, 0))
	_expect(ready, "Navigation map did not sync after restarting Museum Heist.")
	await _physics_frames(3)
	var restarted_door := restarted.get_node("StartingDoor") as StartingDoor
	var restarted_flow := restarted.get_node("GameFlow") as GameFlow
	var restarted_objectives := restarted.get_node("Gameplay/ObjectiveManager") as ObjectiveManager
	_expect(restarted_flow.state == GameStateMachine.State.PREPARATION
		and not restarted_door.is_open and is_zero_approx(restarted_door._hinge.rotation.y)
		and not restarted_objectives.active and restarted_objectives.get_ids().is_empty(),
		"Reloading the map must reset the entrance to closed and return to preparation.")
	_check_welcome_sign(restarted, restarted.get_node("Player"))
	restarted.queue_free()
	await _physics_frames(2)


func _check_welcome_sign(level: Node3D, player: FirstPersonPlayer) -> void:
	var sign := level.get_node("WelcomeSign") as Node3D
	var title := sign.get_node("Title") as Label3D
	var subtitle := sign.get_node("Subtitle") as Label3D
	_expect(title.text == "WELCOME TO THE MUSEUM MAP"
		and subtitle.text == "Good luck with completing the task.",
		"The entrance welcome sign must display both requested lines exactly.")
	_expect(sign.global_position == Vector3(-20.37, 2.95, 0)
		and sign.global_basis.z.normalized().dot(Vector3.LEFT) > 0.99,
		"The welcome sign must sit above the entrance and face the exterior player spawn.")
	# Leave the whole frame inside the viewport and above the Web pointer hint.
	var view := player.camera.get_viewport().get_visible_rect()
	var safe_area := view.grow(-view.size.y * 0.015)
	safe_area.end.y = view.size.y * 0.28
	for part in sign.get_children():
		if not (part is MeshInstance3D or part is Label3D):
			continue
		var bounds: AABB = part.get_aabb()
		for i in 8:
			var point: Vector3 = part.to_global(bounds.get_endpoint(i))
			_expect(not player.camera.is_position_behind(point)
				and safe_area.has_point(player.camera.unproject_position(point)),
				"WelcomeSign/%s must fit entirely above the mouse prompt." % part.name)
	var interactor := player.get_node("Interactor") as PlayerInteractor
	_expect(interactor.focused == level.get_node("StartingDoor")
		and interactor.get_prompt_text() == "[E] Open Door",
		"The entrance should accept E from the saved spawn without aiming or walking.")
	_expect(sign.find_children("*", "CollisionObject3D", true, false).is_empty(),
		"The welcome sign must not add collision or obstruct the entrance path.")


func _check_wayfinding_alerts(level: Node3D) -> void:
	var objectives := ObjectiveManager.find(level)
	var director := StealthDirector.find(level)
	var guard := level.get_node("Guards/LobbyGuard") as Guard
	var hud := level.get_node("StealthHud") as StealthHud
	var mission := level.get_node("ObjectiveHud") as ObjectiveHud
	var window := level.get_window()
	var previous_scale := window.content_scale_factor
	# Hold the detection meter steady while exercising both live waypoint panels.
	director.set_physics_process(false)
	guard.set_physics_process(false)
	guard.vision.max_rise_rate = 0
	guard.vision.min_rise_rate = 0
	guard.vision.decay_rate = 0
	objectives.complete(ObjectiveManager.ENTER_LIBRARY)
	for name in ["RestrictedAreaIndicator", "MainExitIndicator"]:
		var panel := mission.get_node(name + "/Panel") as Control
		for status in [StealthDirector.Status.INVESTIGATING, StealthDirector.Status.CHASE]:
			director.status = status
			guard.vision.detection = 100.0 if status == StealthDirector.Status.CHASE else 48.0
			for scale in GameSettings.HUD_SCALES:
				window.content_scale_factor = scale
				await _physics_frames(3)
				var area := panel.get_global_rect()
				_expect(panel.is_visible_in_tree() and hud._alert.is_visible_in_tree()
					and hud._meter.is_visible_in_tree() and mission._panel.is_visible_in_tree()
					and window.get_visible_rect().encloses(area)
					and not area.intersects(hud._alert.get_global_rect())
					and not area.intersects(mission._panel.get_global_rect()),
					"%s must fit alongside the alert and objectives at scale %s, status %s." % [name, scale, status])
		if objectives.current() == ObjectiveManager.REACH_RESTRICTED:
			objectives.complete(ObjectiveManager.REACH_RESTRICTED)
			objectives.complete(ObjectiveManager.TAKE_CARD)
			objectives.complete(ObjectiveManager.REACH_EXIT)
	window.content_scale_factor = previous_scale


func _check_capture_resets_mission() -> void:
	var level := (load(LEVEL_SCENE) as PackedScene).instantiate()
	var ready: bool = await TestUtils.add_level_and_wait_for_navigation(_host, level, Vector3(-15, 0.05, 0))
	_expect(ready, "Navigation map did not sync for the capture-reset test.")
	await _physics_frames(3)

	var player := level.get_node("Player") as FirstPersonPlayer
	var flow := level.get_node("GameFlow") as GameFlow
	var door := level.get_node("StartingDoor") as StartingDoor
	var objectives := level.get_node("Gameplay/ObjectiveManager") as ObjectiveManager
	var director := level.get_node("StealthDirector") as StealthDirector
	var card := level.get_node("MuseumAccessCard") as AccessCard
	var staff_door := level.get_node("StaffDoor") as AccessDoor
	var exit_door := level.get_node("ExitDoor") as ExitDoor
	var hud := level.get_node("ObjectiveHud") as ObjectiveHud
	var noise := level.get_node("NoiseSystem") as NoiseSystem
	var hide_spot := level.get_node("MuseumDecor/HidingBehindLobbyDisplay") as HidingSpot
	var guards: Array[Guard] = []
	var start_positions: Dictionary = {}
	var closed_hinge_transform := door._hinge.transform
	for guard_node in level.get_node("Guards").find_children("*", "Guard", true, false):
		var guard := guard_node as Guard
		guards.append(guard)
		start_positions[guard.name] = guard.global_position

	var spawn := player.get_spawn_transform()
	var card_spawn := card.global_transform
	await _start_museum_mission(level)
	_disable_guards(level)
	var target_guard := guards[0]
	var first_objectives := [
		ObjectiveManager.ENTER_LIBRARY,
		ObjectiveManager.REACH_RESTRICTED,
		ObjectiveManager.TAKE_CARD,
		ObjectiveManager.REACH_EXIT,
	]
	for id in first_objectives:
		_expect(objectives.complete(id), "The capture test should complete objective %s." % id)
	_expect(not card.visible and objectives.is_completed(ObjectiveManager.TAKE_CARD)
		and objectives.current() == ObjectiveManager.ESCAPE and not exit_door.is_unlocked(),
		"The test setup must collect the card, reach Objective 5, and preserve the separately locked ExitDoor.")
	staff_door.open()
	exit_door.unlocked = true
	exit_door.hand_opened = true

	player.global_position = hide_spot.global_position
	player.set_crouching(true)
	_expect(hide_spot.interact(player) and player.is_hiding,
		"Capture reset should be exercised while the player is crouching and hiding.")
	noise.emit_noise(player.global_position, NoiseEvent.Type.INTERACTION)
	director.reset_delay = 0.1
	var catches_before := director.catches
	var time_before_catch := flow.play_time
	director._catch(target_guard)
	_expect(flow.state == GameStateMachine.State.CAUGHT,
		"Guard capture should enter the caught state before the reset delay.")
	director._catch(target_guard)
	await _physics_frames(2)
	_expect(flow.play_time == time_before_catch, "Caught countdown does not advance the clock.")
	_expect(director.catches == catches_before + 1,
		"Multiple capture notifications must not start overlapping resets.")
	_expect(await _wait_until(
		func(): return flow.state == GameStateMachine.State.PREPARATION, 2.0),
		"Capture should return Museum Heist to PREPARATION.")
	await _physics_frames(3)
	_expect(flow.play_time >= time_before_catch and director.catches == catches_before + 1,
		"Recovery preserves time and the first capture.")
	_assert_museum_preparation_reset(level, spawn, card_spawn, closed_hinge_transform, start_positions)
	_expect(noise.get_active_events().is_empty(),
		"Noise from the previous attempt must not remain active after capture.")

	await _press_physical_e()
	_expect(door.is_opening and flow.state == GameStateMachine.State.PREPARATION,
		"The reset StartingDoor should animate before restarting the mission.")
	await _physics_frames(10)
	_expect(flow.state == GameStateMachine.State.PREPARATION and not objectives.active,
		"Mission systems must remain inactive during the second opening animation.")
	_expect(await _wait_until(func(): return flow.state == GameStateMachine.State.PLAYING, 3.0),
		"The mission should restart after the reset door finishes opening.")

	time_before_catch = flow.play_time
	player.set_crouching(true)
	director._catch(target_guard)
	_expect(await _wait_until(
		func(): return flow.state == GameStateMachine.State.PREPARATION, 2.0),
		"A second capture should complete another full reset cycle.")
	await _physics_frames(3)
	_expect(flow.play_time >= time_before_catch and director.catches == catches_before + 2,
		"The second capture also preserves cumulative time and captures.")
	_assert_museum_preparation_reset(level, spawn, card_spawn, closed_hinge_transform, start_positions)

	await _press_physical_e()
	_expect(await _wait_until(func(): return flow.state == GameStateMachine.State.PLAYING, 3.0)
		and objectives.current() == ObjectiveManager.ENTER_LIBRARY,
		"The second reset must allow a fresh mission start from the first objective.")
	level.queue_free()
	await _physics_frames(2)


func _assert_museum_preparation_reset(
	level: Node3D,
	spawn: Transform3D,
	card_spawn: Transform3D,
	closed_hinge_transform: Transform3D,
	start_positions: Dictionary
) -> void:
	var player := level.get_node("Player") as FirstPersonPlayer
	var flow := level.get_node("GameFlow") as GameFlow
	var door := level.get_node("StartingDoor") as StartingDoor
	var objectives := level.get_node("Gameplay/ObjectiveManager") as ObjectiveManager
	var card := level.get_node("MuseumAccessCard") as AccessCard
	var staff_door := level.get_node("StaffDoor") as AccessDoor
	var exit_door := level.get_node("ExitDoor") as ExitDoor
	var hud := level.get_node("ObjectiveHud") as ObjectiveHud
	var panel := door.get_node("Hinge/DoorLeaf/DoorPanel") as StaticBody3D
	var collision := panel.get_node("CollisionShape3D") as CollisionShape3D
	_expect(flow.state == GameStateMachine.State.PREPARATION,
		"Recovery returns to preparation.")
	_expect(player.get_spawn_transform().is_equal_approx(spawn)
		and Vector2(player.global_position.x, player.global_position.z).is_equal_approx(
			Vector2(spawn.origin.x, spawn.origin.z))
		and player.is_on_floor() and not player.is_crouching and not player.is_hiding,
		"Capture should restore the saved exterior spawn, ground the player, and clear crouch/hiding.")
	_check_welcome_sign(level, player)
	_expect(door.enabled and not door.is_opening and not door.is_open
		and door._hinge.transform.is_equal_approx(closed_hinge_transform)
		and not collision.disabled and panel.collision_layer == 1,
		"StartingDoor reset must restore its closed transform and physical collision.")
	_expect(not objectives.active and objectives.get_ids().is_empty()
		and objectives.current() == &"",
		"Objectives must be cleared and inactive during preparation.")
	_expect(card.visible and card.enabled and card.global_transform.is_equal_approx(card_spawn),
		"AccessCard must return to its original pickup state and location.")
	_expect(not staff_door.is_open and not exit_door.unlocked and not exit_door.hand_opened
		and not exit_door.is_unlocked(),
		"AccessDoor and ExitDoor must restore their initial locked states.")
	_expect(not hud.mission_visible and not hud._panel.visible
		and hud._message.text.is_empty() and not level.get_node("StealthHud").visible,
		"Mission HUD must be hidden and clear during preparation.")
	for guard_node in level.get_node("Guards").find_children("*", "Guard", true, false):
		var guard := guard_node as Guard
		_expect(not guard.can_process() and guard.global_position.is_equal_approx(start_positions[guard.name])
			and guard.machine.current == GuardStateMachine.PATROL
			and guard.vision.detection == 0.0 and not guard.vision.has_last_known_position,
			"Guard %s must return to its start on patrol with cleared detection." % guard.name)


func _check_navigation_and_guards() -> void:
	var level := (load(LEVEL_SCENE) as PackedScene).instantiate()
	var ready: bool = await TestUtils.add_level_and_wait_for_navigation(_host, level, Vector3(0, 0.05, 0))
	_expect(ready, "Navigation map did not sync.")
	var region := level.get_node("NavigationRegion3D") as NavigationRegion3D
	var nav_mesh := region.navigation_mesh
	var map := region.get_navigation_map()
	_expect(nav_mesh.get_polygon_count() > 1, "The saved navmesh must be baked around static obstacles.")
	_expect(nav_mesh.geometry_parsed_geometry_type == NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS,
		"Museum navigation must be baked from static colliders.")
	_expect(nav_mesh.geometry_source_geometry_mode == NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
		and nav_mesh.geometry_source_group_name == &"museum_navmesh_sources",
		"Navmesh bake must include both NavigationRegion3D and MuseumDecor source groups.")
	_expect(nav_mesh.geometry_collision_mask == 1, "Navmesh bake must use the static obstacle collision layer.")
	_check_expanded_layout(level, map, nav_mesh)
	_check_fresh_bake(level, nav_mesh)
	_check_display_case_path(map)
	await _check_guard_states_and_movement(level, map)
	level.queue_free()
	await _physics_frames(2)


func _check_fresh_bake(level: Node3D, saved: NavigationMesh) -> void:
	var fresh := saved.duplicate(true) as NavigationMesh
	fresh.clear_polygons()
	fresh.vertices = PackedVector3Array()
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(fresh, source, level)
	NavigationServer3D.bake_from_source_geometry_data(fresh, source)
	var saved_area := _navmesh_area(saved)
	var fresh_area := _navmesh_area(fresh)
	_expect(fresh.get_polygon_count() > 1, "A fresh collision bake must produce obstacle-aware polygons.")
	_expect(absf(saved_area - fresh_area) <= 0.01 * maxf(fresh_area, 1.0),
		"Saved Museum navmesh is stale (%.2f m² saved, %.2f m² fresh)." % [saved_area, fresh_area])
	for vertex in saved.get_vertices():
		_expect(vertex.y < 1.0, "Navmesh must remain at floor height (found vertex at y=%.2f)." % vertex.y)


func _check_expanded_layout(level: Node3D, map: RID, nav_mesh: NavigationMesh) -> void:
	var ground := level.get_node("NavigationRegion3D/Ground") as StaticBody3D
	var floor_mesh := ground.get_node("MeshInstance3D").mesh as BoxMesh
	var floor_shape := ground.get_node("CollisionShape3D").shape as BoxShape3D
	_expect(floor_mesh.size == Vector3(60, 0.25, 44)
		and floor_shape.size == floor_mesh.size
		and ground.position == Vector3(10, 0, 0),
		"Museum expansion must enlarge the visible ground and matching collider without moving the west entrance.")
	_expect(nav_mesh.filter_baking_aabb == AABB(Vector3(-20, -0.25, -22), Vector3(60, 3.25, 44)),
		"Saved navmesh bake bounds must cover the walkable elevation range and footprint of all Museum wings.")

	for point in [
		Vector3(-15, 0.225, 0),
		Vector3(0, 0.225, -18.5),
		Vector3(0, 0.225, 18.5),
		Vector3(35, 0.225, -10),
		Vector3(31, 0.225, 10),
	]:
		var closest := NavigationServer3D.map_get_closest_point(map, point)
		var path := NavigationServer3D.map_get_path(map,
			NavigationServer3D.map_get_closest_point(map, Vector3(-15, 0.225, 0)),
			closest, true)
		_expect(path.size() >= 2,
			"Every added gallery and staff wing must remain reachable from the lobby (target %s)." % point)


func _check_display_case_path(map: RID) -> void:
	var center := Vector3(-9, 0.225, -1)
	var start := NavigationServer3D.map_get_closest_point(map, Vector3(-13, 0.225, -1))
	var finish := NavigationServer3D.map_get_closest_point(map, Vector3(-5, 0.225, -1))
	var path := NavigationServer3D.map_get_path(map, start, finish, true)
	_expect(path.size() >= 3, "The path across LobbyDisplayCase must route around the obstacle.")
	if path.size() < 2:
		return
	var minimum_clearance := INF
	for index in path.size() - 1:
		minimum_clearance = minf(minimum_clearance, _distance_to_segment_2d(
			Vector2(center.x, center.z),
			Vector2(path[index].x, path[index].z),
			Vector2(path[index + 1].x, path[index + 1].z)))
	_expect(minimum_clearance > 1.5,
		"Navigation path crosses LobbyDisplayCase (closest path clearance %.2f m)." % minimum_clearance)
	_expect(_path_length(path) > start.distance_to(finish) + 0.3,
		"Path across LobbyDisplayCase should detour rather than cut through it.")


func _check_guard_states_and_movement(level: Node3D, map: RID) -> void:
	var start := NavigationServer3D.map_get_closest_point(map, Vector3(-13, 0.225, -1))
	var finish := NavigationServer3D.map_get_closest_point(map, Vector3(-5, 0.225, -1))
	var route := PatrolRoute.new()
	route.loop = false
	for point_position in [start, finish]:
		var point := PatrolPoint.new()
		point.position = point_position
		point.wait_time = 0.1
		route.add_child(point)
	level.add_child(route)

	var guard := (load(GUARD_SCENE) as PackedScene).instantiate() as Guard
	guard.name = "MuseumNavigationTestGuard"
	guard.patrol_route = route
	guard.patrol_speed = 3.5
	guard.investigate_speed = 3.5
	guard.stuck_timeout = 8.0
	guard.chase_lose_sight_time = 60.0
	var reached_finish := [false]
	var stuck := [false]
	guard.patrol_point_reached.connect(func(index: int) -> void:
		if index == 1:
			reached_finish[0] = true)
	guard.got_stuck.connect(func(_index: int) -> void: stuck[0] = true)
	level.add_child(guard)
	guard.global_position = start + Vector3(0, 0.05, 0)

	_expect(await _wait_until(func(): return guard.machine.current == GuardStateMachine.PATROL, 4.0),
		"Test guard did not enter PATROL.")
	_expect(await _wait_until(func(): return reached_finish[0], 12.0),
		"Patrolling guard could not route around LobbyDisplayCase.")
	_expect(not stuck[0], "Patrolling guard reported stuck at LobbyDisplayCase.")

	guard.hear_noise(start, 2.0)
	_expect(await _wait_until(func(): return guard.machine.current == GuardStateMachine.INVESTIGATE, 2.0),
		"Guard did not enter INVESTIGATE after hearing a noise.")
	var investigate := guard.machine.get_state(GuardStateMachine.INVESTIGATE) as InvestigateState
	_expect(await _wait_until(func(): return investigate.searching, 12.0),
		"Investigating guard could not reach the noise around LobbyDisplayCase.")
	_expect(not stuck[0], "Investigating guard reported stuck at LobbyDisplayCase.")

	var sighting := GuardPerception.new()
	sighting.confirmed_sighting = true
	sighting.has_sighting_position = true
	sighting.sighting_position = finish
	guard.machine.tick(sighting, 1.0 / Engine.physics_ticks_per_second)
	_expect(guard.machine.current == GuardStateMachine.CHASE,
		"A confirmed sighting should transition INVESTIGATE to CHASE.")
	var chase := guard.machine.get_state(GuardStateMachine.CHASE) as ChaseState
	var chase_start_distance := guard.global_position.distance_to(finish)
	await _physics_frames(30)
	var chase_end_distance := guard.global_position.distance_to(finish)
	_expect(chase.target.distance_to(finish) < 0.1 and chase_end_distance < chase_start_distance - 0.5,
		"Chasing guard should make progress around LobbyDisplayCase (%.2f m → %.2f m)." % [
			chase_start_distance, chase_end_distance])
	_expect(not stuck[0], "Chasing guard reported stuck at LobbyDisplayCase.")


func _check_preparation_area(player: FirstPersonPlayer, level: Node3D) -> void:
	var landing := level.get_node("ExteriorLanding") as StaticBody3D
	var floor_mesh := landing.get_node("MeshInstance3D").mesh as BoxMesh
	var floor_shape := landing.get_node("CollisionShape3D").shape as BoxShape3D
	_expect(floor_mesh.size == floor_shape.size and floor_shape.size.z >= 18.0,
		"The preparation floor mesh and collision must match and span the whole lateral play area.")

	var left_wall := level.get_node("ExteriorBoundaryLeft") as StaticBody3D
	var right_wall := level.get_node("ExteriorBoundaryRight") as StaticBody3D
	var rear_wall := level.get_node("ExteriorBoundaryRear") as StaticBody3D
	for wall in [left_wall, right_wall, rear_wall]:
		var wall_mesh := wall.get_node("MeshInstance3D").mesh as BoxMesh
		var wall_shape := wall.get_node("CollisionShape3D").shape as BoxShape3D
		_expect(wall_mesh.size == wall_shape.size,
			"Every visible preparation boundary must have a matching physical collider.")

	var spawn := player.get_spawn_transform().origin
	_expect(is_equal_approx(spawn.y, landing.global_position.y + floor_shape.size.y * 0.5)
		and player.is_on_floor(), "The saved spawn must start on top of the exterior landing.")

	var remained_grounded := true
	Input.action_press("move_right")
	for _frame in 240:
		await _host.get_tree().physics_frame
		remained_grounded = remained_grounded and player.is_on_floor()
	Input.action_release("move_right")
	_expect(remained_grounded and player.global_position.z > 7.5
		and player.global_position.z < 8.5,
		"Moving right must keep the player grounded and stop at the right boundary (z=%.2f)." % player.global_position.z)

	remained_grounded = true
	Input.action_press("move_left")
	for _frame in 300:
		await _host.get_tree().physics_frame
		remained_grounded = remained_grounded and player.is_on_floor()
	Input.action_release("move_left")
	_expect(remained_grounded and player.global_position.z < -7.5
		and player.global_position.z > -8.5,
		"Moving left must keep the player grounded and stop at the left boundary (z=%.2f)." % player.global_position.z)

	player.global_position = spawn
	player.velocity = Vector3.ZERO
	await _physics_frames(4)
	remained_grounded = true
	Input.action_press("move_backward")
	for _frame in 240:
		await _host.get_tree().physics_frame
		remained_grounded = remained_grounded and player.is_on_floor()
	Input.action_release("move_backward")
	_expect(remained_grounded and player.global_position.x > -26.5
		and player.global_position.x < -25.5,
		"Moving away from the door must remain grounded and stop at the visible rear boundary (x=%.2f)." % player.global_position.x)

	player.global_position = spawn
	player.velocity = Vector3.ZERO
	await _physics_frames(4)


func _check_hiding_system() -> void:
	var level := (load(LEVEL_SCENE) as PackedScene).instantiate()
	var ready: bool = await TestUtils.add_level_and_wait_for_navigation(_host, level, Vector3(0, 0.05, 0))
	_expect(ready, "Navigation map did not sync for the hiding test.")
	await _physics_frames(3)

	var player := level.get_node("Player") as FirstPersonPlayer
	await _start_museum_mission(level)
	var spot := level.get_node("MuseumDecor/HidingBehindLobbyDisplay") as HidingSpot
	var interactor := player.get_node("Interactor") as PlayerInteractor
	var guards := level.get_node("Guards") as Node3D

	var hiding_spots := level.get_tree().get_nodes_in_group("hiding_spots")
	_expect(hiding_spots.size() == 9,
		"Museum should expose the four existing and five additional dedicated hiding locations.")
	for spot_name in [
		"HidingBehindHistoryCase",
		"HidingBehindHistoryBust",
		"HidingBehindAncientCase",
		"HidingBehindAncientBust",
		"HidingBehindArchiveCabinet",
	]:
		var target := level.get_node("MuseumDecor/MuseumWings/" + spot_name) as HidingSpot
		var ray := PhysicsRayQueryParameters3D.create(
			target.global_position + Vector3(3, 1.5, 0),
			target.global_position + Vector3(0, 1.5, 0),
			1)
		var cover: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(ray)
		_expect(not cover.is_empty() and cover.collider.is_in_group("museum_hiding_cover"),
			"Hiding location '%s' must have physical exhibit cover between it and the guard approach." % target.name)
	_expect(guards.get_children().filter(func(g): return g is Guard).all(func(g): return g.expanded_security),
		"Museum guards should use hiding-aware expanded security rules.")

	player.global_position = Vector3(spot.global_position.x - 4.0, 0.05, spot.global_position.z)
	player.velocity = Vector3.ZERO
	player.camera.look_at(spot.global_position + Vector3(0, 1.0, 0))
	await _physics_frames(3)
	_expect(interactor.focused == null,
		"Outside hiding interaction range, the hiding prompt must not appear.")
	await _press_physical_e()
	_expect(not player.is_hiding,
		"Pressing E outside hiding range must not enter hiding.")

	player.global_position = Vector3(spot.global_position.x - 0.7, 0.05, spot.global_position.z)
	player.velocity = Vector3.ZERO
	player.camera.look_at(spot.global_position + Vector3(0, 1.0, 0))
	await _physics_frames(3)
	_expect(interactor.find_target() == spot,
		"The player raycast should focus a valid Museum hiding location.")
	_expect(interactor.get_prompt_text() == "[E] Hide",
		"A valid hiding location should show the shared Hide prompt.")
	await _press_physical_e()
	await _physics_frames(3)
	_expect(player.is_hiding and player.is_crouching and spot.is_concealing(),
		"Pressing E in range should enter hiding and reduce the player stance.")
	_expect(interactor.get_prompt_text() == "[E] Exit Hiding",
		"While hidden, the same location should offer Exit Hiding.")

	var hiding_guard := guards.get_node("LobbyGuard") as Guard
	hiding_guard.global_position = spot.get_hide_position() + Vector3(3.0, 0.0, 0.0)
	hiding_guard.rotation.y = PI
	await _physics_frames(5)
	_expect(not hiding_guard.vision.can_see_target,
		"Solid cover should prevent a properly hidden player from being seen.")
	await _press_physical_e()
	await _physics_frames(3)
	_expect(not player.is_hiding and not player.is_crouching,
		"Exiting hiding should restore normal crouch/movement state.")

	level.queue_free()
	await _physics_frames(2)


func _check_exit_interaction() -> void:
	var level := (load(LEVEL_SCENE) as PackedScene).instantiate()
	_disable_guards(level)
	var ready: bool = await TestUtils.add_level_and_wait_for_navigation(_host, level, Vector3(0, 0.05, 0))
	_expect(ready, "Navigation map did not sync for the exit test.")
	await _physics_frames(3)

	var player := level.get_node("Player") as FirstPersonPlayer
	await _start_museum_mission(level)
	var door := level.get_node("ExitDoor") as ExitDoor
	var staff_door := level.get_node("StaffDoor") as AccessDoor
	var objectives := level.get_node("Gameplay/ObjectiveManager") as ObjectiveManager
	var flow := level.get_node("GameFlow") as GameFlow
	var interactor := player.get_node("Interactor") as PlayerInteractor
	player.global_position = Vector3(-15, 0.05, 13)
	player.velocity = Vector3.ZERO
	player.camera.look_at(door.global_position)
	await _physics_frames(3)

	_expect(not door.is_unlocked(), "Exit must remain locked before required objectives are completed.")
	_expect(interactor.find_target() == door, "Player raycast must focus the exit from the interior.")
	_expect(interactor.focused == door, "Exit must become the focused interactable.")
	await _press_physical_e()
	_expect(door.rejections == 1 and flow.state == GameStateMachine.State.PLAYING,
		"Pressing E while locked must reject the exit without winning.")

	player.global_position = Vector3(-15, 0.05, 8)
	player.velocity = Vector3.ZERO
	await _physics_frames(3)
	for objective_id in [ObjectiveManager.ENTER_LIBRARY, ObjectiveManager.REACH_RESTRICTED, ObjectiveManager.TAKE_CARD]:
		_expect(objectives.complete(objective_id), "Could not complete prerequisite objective '%s'." % objective_id)
	_expect(objectives.current() == ObjectiveManager.REACH_EXIT,
		"Objective 4 must remain active until the player reaches the interior exit area.")
	_expect(not door.interact(player) and flow.state == GameStateMachine.State.PLAYING,
		"The main ExitDoor must reject interaction before Objective 4 is complete.")
	player.global_position = Vector3(34, 0.05, -3)
	player.velocity = Vector3.ZERO
	player.camera.look_at(staff_door.global_position)
	await _physics_frames(3)
	_expect(interactor.find_target() == staff_door,
		"The staff door should be focusable as an unrelated door during Objective 4.")
	await _press_physical_e()
	_expect(flow.state == GameStateMachine.State.PLAYING and objectives.current() == ObjectiveManager.REACH_EXIT,
		"Pressing E at the staff door must not complete the escape or trigger victory.")
	player.global_position = Vector3(-15, 0.05, 13)
	player.velocity = Vector3.ZERO
	player.camera.look_at(door.global_position)
	await _physics_frames(3)
	_expect(objectives.is_completed(ObjectiveManager.REACH_EXIT)
		and objectives.current() == ObjectiveManager.ESCAPE,
		"Being inside the exit trigger should complete Objective 4 and activate Objective 5.")
	_expect(not door.is_unlocked(),
		"Interior ExitDoor must remain locked and not act as the Objective 5 escape.")
	_expect(not interactor.get_prompt_text().to_lower().contains("escape"),
		"Objective 4 location and ExitDoor must not display an Escape prompt.")
	_expect(flow.state == GameStateMachine.State.PLAYING and not objectives.is_finished(),
		"Reaching or entering the exit trigger must not win.")
	_expect(interactor.find_target() == door, "ExitDoor must still be focusable with unchanged locked behavior.")
	var rejections_before_final_press := door.rejections
	await _press_physical_e()
	await _physics_frames(5)
	_expect(door.rejections == rejections_before_final_press + 1 and not objectives.is_finished()
		and flow.state == GameStateMachine.State.PLAYING,
		"Pressing E at ExitDoor must continue its locked rejection behavior without winning.")
	level.queue_free()
	await _physics_frames(2)


func _check_starting_door_escape() -> void:
	var level := (load(LEVEL_SCENE) as PackedScene).instantiate()
	_disable_guards(level)
	var ready: bool = await TestUtils.add_level_and_wait_for_navigation(_host, level, Vector3(0, 0.05, 0))
	_expect(ready, "Navigation map did not sync for the StartingDoor escape test.")
	await _physics_frames(3)

	var player := level.get_node("Player") as FirstPersonPlayer
	await _start_museum_mission(level)
	var starting_door := level.get_node("StartingDoor") as StartingDoor
	var exit_door := level.get_node("ExitDoor") as ExitDoor
	var objectives := level.get_node("Gameplay/ObjectiveManager") as ObjectiveManager
	var flow := level.get_node("GameFlow") as GameFlow
	var interactor := player.get_node("Interactor") as PlayerInteractor
	var exit_indicator := level.get_node("ObjectiveHud/MainExitIndicator") as Control

	player.global_position = Vector3(-21.5, 0.05, 0)
	player.velocity = Vector3.ZERO
	player.camera.look_at(starting_door.global_position + Vector3(0, 1.4, 0))
	await _physics_frames(3)
	_expect(interactor.find_target() == null and interactor.get_prompt_text() == ""
		and not starting_door.can_interact(player) and not starting_door.interact(player),
		"StartingDoor must not expose escape interaction before Objective 5 is active.")
	await _press_physical_e()
	await _physics_frames(3)
	_expect(flow.state == GameStateMachine.State.PLAYING and not objectives.is_finished(),
		"Pressing E at StartingDoor before Objective 5 is active must not trigger victory.")

	for objective_id in [ObjectiveManager.ENTER_LIBRARY, ObjectiveManager.REACH_RESTRICTED, ObjectiveManager.TAKE_CARD]:
		_expect(objectives.complete(objective_id), "Could not complete prerequisite objective '%s'." % objective_id)
	player.global_position = Vector3(-15, 0.05, 13)
	player.velocity = Vector3.ZERO
	player.camera.look_at(exit_door.global_position)
	await _physics_frames(3)
	_expect(objectives.is_completed(ObjectiveManager.REACH_EXIT)
		and objectives.current() == ObjectiveManager.ESCAPE,
		"Completing objectives 1-4 must activate Objective 5.")
	_expect(exit_indicator.visible
		and exit_indicator.get_node(exit_indicator.waypoint_path) == starting_door,
		"Objective 5 wayfinding must target StartingDoor at the main entrance.")
	_expect(not interactor.get_prompt_text().to_lower().contains("escape"),
		"Remaining at the Objective 4 location must not display an Escape prompt.")
	await _press_physical_e()
	await _physics_frames(3)
	_expect(flow.state == GameStateMachine.State.PLAYING and not objectives.is_finished(),
		"Pressing E at the Objective 4 location must not trigger victory.")

	player.global_position = exit_door.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	await _physics_frames(5)
	_expect(flow.state == GameStateMachine.State.PLAYING and not objectives.is_finished(),
		"Reaching the old ExitDoor marker position must not win.")

	player.global_position = Vector3(-19.0, 0.05, 0)
	player.velocity = Vector3.ZERO
	player.camera.look_at(starting_door.global_position + Vector3(0, 1.4, 0))
	await _physics_frames(3)
	_expect(not starting_door.is_player_outside(player) and not starting_door.can_interact(player),
		"Standing inside the main entrance must not satisfy the exterior escape requirement.")
	_expect(interactor.find_target() == null and interactor.get_prompt_text() == "",
		"Standing inside the main entrance must not show an Escape prompt.")
	await _press_physical_e()
	await _physics_frames(3)
	_expect(flow.state == GameStateMachine.State.PLAYING and not objectives.is_finished(),
		"Pressing E at StartingDoor from the interior side must not trigger victory.")

	player.global_position = Vector3(-21.5, 0.05, 0)
	player.velocity = Vector3.ZERO
	player.camera.look_at(starting_door.global_position + Vector3(0, 1.4, 0))
	await _physics_frames(10)
	_expect(starting_door.is_player_outside(player) and starting_door.can_interact(player)
		and interactor.find_target() == starting_door
		and interactor.get_prompt_text() == "[E] Escape",
		"Standing outside StartingDoor during Objective 5 must display the Escape prompt.")
	_expect(flow.state == GameStateMachine.State.PLAYING and not objectives.is_finished(),
		"Standing outside StartingDoor without pressing E must not complete the mission.")

	await _press_physical_e()
	await _physics_frames(5)
	_expect(objectives.is_finished() and flow.state == GameStateMachine.State.WIN,
		"Pressing E at StartingDoor from outside while Objective 5 is active must win.")
	level.queue_free()
	await _physics_frames(2)


func _check_full_playthrough() -> void:
	var level := (load(LEVEL_SCENE) as PackedScene).instantiate()
	_disable_guards(level)
	var ready: bool = await TestUtils.add_level_and_wait_for_navigation(_host, level, Vector3(0, 0.05, 0))
	_expect(ready, "Navigation map did not sync for the full playthrough.")
	await _physics_frames(3)

	var player := level.get_node("Player") as FirstPersonPlayer
	await _start_museum_mission(level)
	var map: RID = level.get_world_3d().navigation_map
	var objectives := level.get_node("Gameplay/ObjectiveManager") as ObjectiveManager
	var flow := level.get_node("GameFlow") as GameFlow
	var card := level.get_node("MuseumAccessCard") as Node3D
	var starting_door := level.get_node("StartingDoor") as StartingDoor
	var interactor := player.get_node("Interactor") as PlayerInteractor
	var exit_indicator := level.get_node("ObjectiveHud/MainExitIndicator") as Control
	var restricted_indicator := level.get_node("ObjectiveHud/RestrictedAreaIndicator") as Control

	player.global_position = Vector3(-15, 0.05, 0)
	player.velocity = Vector3.ZERO
	_expect(not restricted_indicator.visible,
		"Restricted-area wayfinding must stay hidden before the player reaches that objective.")
	for route_point in [
		Vector3(-15, 0.05, 4),
		Vector3(25, 0.05, -10),
		Vector3(33.5, 0.05, -10.5),
	]:
		var reached := await _walk_to(player, map, route_point)
		_expect(reached, "Player got stuck walking to %s (stopped at %s)." % [
			route_point, player.global_position])
		await _physics_frames(3)
		if objectives.current() == ObjectiveManager.REACH_RESTRICTED:
			_expect(restricted_indicator.visible,
				"Directional wayfinding should appear while the restricted-area objective is active.")
			var distance := restricted_indicator.find_child("Distance", true, false) as Label
			_expect(distance != null and distance.text.ends_with("m"),
				"Restricted-area wayfinding should show the live distance to its archive waypoint.")
		elif objectives.current() == ObjectiveManager.TAKE_CARD:
			_expect(not restricted_indicator.visible,
				"Directional wayfinding should hide after reaching the restricted area.")
	_expect(objectives.is_completed(ObjectiveManager.ENTER_LIBRARY),
		"Walking into the museum should complete the entrance objective.")
	_expect(objectives.is_completed(ObjectiveManager.REACH_RESTRICTED),
		"Walking into the restricted area should complete its objective.")

	player.camera.look_at(card.global_position)
	await _physics_frames(3)
	_expect(interactor.find_target() == card, "The access card should be reachable with the interaction raycast.")
	await _press_physical_e()
	_expect(objectives.is_completed(ObjectiveManager.TAKE_CARD),
		"Pressing E on the access card should complete the card objective.")
	_expect(objectives.current() == ObjectiveManager.REACH_EXIT,
		"Completing Objective 3 should activate Objective 4, Reach the main exit.")

	_expect(await _walk_to(player, map, Vector3(-15, 0.05, 13)),
		"Player got stuck returning to the main exit.")
	await _physics_frames(3)
	_expect(objectives.is_completed(ObjectiveManager.REACH_EXIT)
		and objectives.current() == ObjectiveManager.ESCAPE,
		"Walking into the exit area should activate the escape objective.")
	_expect(exit_indicator.visible,
		"Objective 5 should display a marker for the main entrance StartingDoor.")
	_expect(exit_indicator.get_node(exit_indicator.waypoint_path) == starting_door,
		"The Objective 5 marker must reference StartingDoor.")
	_expect(starting_door.global_position.is_equal_approx(Vector3(-20, 0.225, 0)),
		"StartingDoor must remain at the west main entrance world position.")
	_expect(flow.state == GameStateMachine.State.PLAYING and not objectives.is_finished(),
		"Entering the exit trigger must not declare victory without escaping through StartingDoor.")

	_expect(await _walk_to(player, map, Vector3(-19.0, 0.05, 0)),
		"Player got stuck returning to the main entrance.")
	player.camera.look_at(starting_door.global_position + Vector3(0, 1.4, 0))
	await _physics_frames(3)
	_expect(not starting_door.can_interact(player)
		and interactor.find_target() == null and interactor.get_prompt_text() == ""
		and flow.state == GameStateMachine.State.PLAYING and not objectives.is_finished(),
		"Reaching the interior side of StartingDoor must not show an Escape prompt or complete the mission.")

	player.velocity = Vector3.ZERO
	player.rotation.y = PI / 2.0
	Input.action_press("move_forward")
	for _frame in 180:
		if player.global_position.x <= -21.2:
			break
		await _host.get_tree().physics_frame
	Input.action_release("move_forward")
	await _physics_frames(3)
	_expect(player.global_position.x <= -21.2 and starting_door.is_player_outside(player),
		"The player must be able to walk outside through StartingDoor (x=%.2f)." % player.global_position.x)
	_expect(flow.state == GameStateMachine.State.PLAYING and not objectives.is_finished(),
		"Walking outside StartingDoor without pressing E must not complete the mission.")

	player.camera.look_at(starting_door.global_position + Vector3(0, 1.4, 0))
	await _physics_frames(3)
	_expect(interactor.find_target() == starting_door and starting_door.can_interact(player)
		and interactor.get_prompt_text() == "[E] Escape",
		"Outside StartingDoor during Objective 5 should display [E] Escape and allow interaction.")
	await _press_physical_e()
	await _physics_frames(5)
	_expect(objectives.is_finished() and flow.state == GameStateMachine.State.WIN,
		"Walking the Museum route, stepping outside StartingDoor, and pressing E should reach WIN.")
	var menus := level.get_node("GameMenus") as GameMenus
	_expect(menus.win_panel.visible and menus.get_objectives_text() == "Hoàn thành 5/5 mục tiêu",
		"The completed playthrough should show the 5/5 win screen.")
	level.queue_free()
	await _physics_frames(2)


func _walk_to(player: FirstPersonPlayer, map: RID, target: Vector3) -> bool:
	var path := NavigationServer3D.map_get_path(map, player.global_position, target, true)
	if path.is_empty():
		return false
	var index := 0
	var anchor := player.global_position
	var anchor_frame := 0
	var arrived := false
	Input.action_press("move_forward")
	for frame in 60 * 90:
		var here := player.global_position
		while index < path.size() - 1 and Vector2(path[index].x - here.x, path[index].z - here.z).length() < 0.45:
			index += 1
		var to := path[index] - here
		if Vector2(target.x - here.x, target.z - here.z).length() < 0.4:
			arrived = true
			break
		player.rotation.y = atan2(-to.x, -to.z)
		if frame - anchor_frame >= 90:
			if here.distance_to(anchor) < 0.3:
				break
			anchor = here
			anchor_frame = frame
		await _host.get_tree().physics_frame
	Input.action_release("move_forward")
	await _physics_frames(3)
	return arrived


func _start_museum_mission(level: Node3D) -> void:
	var player := level.get_node("Player") as FirstPersonPlayer
	var door := level.get_node("StartingDoor") as StartingDoor
	await _physics_frames(3)
	await _press_physical_e()
	await _wait_until(func(): return door.is_open, 3.0)
	player.global_position = Vector3(-19.0, 0.05, 0)
	player.velocity = Vector3.ZERO
	await _physics_frames(3)


func _aim_at_starting_door(player: FirstPersonPlayer, door: StartingDoor) -> void:
	player.camera.look_at(door.global_position + Vector3(-0.65, 1.4, 0))


func _disable_guards(level: Node3D) -> void:
	for guard_node in level.get_node("Guards").find_children("*", "Guard", true, false):
		(guard_node as Guard).process_mode = Node.PROCESS_MODE_DISABLED


func _press_physical_e() -> void:
	var press := InputEventKey.new()
	press.physical_keycode = KEY_E
	press.pressed = true
	_host.get_viewport().push_input(press)
	await _physics_frames(1)
	var release := InputEventKey.new()
	release.physical_keycode = KEY_E
	release.pressed = false
	_host.get_viewport().push_input(release)
	await _physics_frames(2)


func _wait_until(condition: Callable, timeout_seconds: float) -> bool:
	var frames := ceili(timeout_seconds * Engine.physics_ticks_per_second)
	for _frame in frames:
		if condition.call():
			return true
		await _host.get_tree().physics_frame
	return condition.call()


func _physics_frames(count: int) -> void:
	for _frame in count:
		await _host.get_tree().physics_frame


func _navmesh_area(nav_mesh: NavigationMesh) -> float:
	var area := 0.0
	var vertices := nav_mesh.get_vertices()
	for polygon_index in nav_mesh.get_polygon_count():
		var polygon := nav_mesh.get_polygon(polygon_index)
		for index in range(1, polygon.size() - 1):
			var a := Vector2(vertices[polygon[0]].x, vertices[polygon[0]].z)
			var b := Vector2(vertices[polygon[index]].x, vertices[polygon[index]].z)
			var c := Vector2(vertices[polygon[index + 1]].x, vertices[polygon[index + 1]].z)
			area += absf((b - a).cross(c - a)) / 2.0
	return area


func _distance_to_segment_2d(point: Vector2, start: Vector2, finish: Vector2) -> float:
	var segment := finish - start
	var length_squared := segment.length_squared()
	if is_zero_approx(length_squared):
		return point.distance_to(start)
	var t := clampf((point - start).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_to(start + segment * t)


func _path_length(path: PackedVector3Array) -> float:
	var length := 0.0
	for index in path.size() - 1:
		length += path[index].distance_to(path[index + 1])
	return length
