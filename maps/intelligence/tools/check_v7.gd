extends SceneTree
## Checks B1 sensor cues and extraction signs in both modes. Live guard tests use check_b1.gd.
const M := preload("res://maps/intelligence/scripts/mission_controller.gd")
const Layout := preload("res://maps/intelligence/resources/layout/k17_layout.gd")
const B1 := preload("res://maps/intelligence/resources/layout/k17_projection.gd")
const Cleanup := preload("res://tests/test_utils.gd")
const MAP := "res://maps/intelligence/scenes/intelligence_k17%s.tscn"
var _checks := 0
var _failures: Array[String] = []
var _flow: GameFlow
var _out := ""


func _init() -> void:
	root.unfocusable = true
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0,true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): _out=arg.trim_prefix("--out=")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	for test_mode in [false,true]:
		change_scene_to_file(MAP % ("_test" if test_mode else ""))
		await _frames(40)
		_flow=GameFlow.find(current_scene)
		if _flow.state==GameStateMachine.State.PAUSED:
			_flow.resume()
		var level := current_scene
		for guard in level.get_node("Guards").get_children():
			guard.process_mode=Node.PROCESS_MODE_DISABLED
		level.get_node("Gameplay/Reinforcements").set_physics_process(false)
		var hud := level.get_node("ObjectiveHud")
		var mission := level.get_node("Gameplay/Mission") as K17MissionController
		var player := level.get_node("Player") as FirstPersonPlayer
		var objectives := ObjectiveManager.find(level)
		var suffix := "test" if test_mode else "normal"
		player.set_physics_process(false)
		_expect(hud._panel.position.x == hud._status_panel.position.x and
			not hud._panel.get_global_rect().intersects(hud._status_panel.get_global_rect()) and
			hud._panel.get_global_rect().end.x < root.get_visible_rect().size.x * .5,
			"Objective and status share one left column / " + suffix)
		_expect(hud._status_text.text.contains("KHÔNG LÍNH GÁC") == test_mode and
			hud._status_text.text.contains("Thường phục") != test_mode, "Disguise and guardless HUD / " + suffix)
		await _shot("entry_" + suffix)
		for id in [M.ENTER,M.PASS,M.CODE,M.ARCHIVE,M.VAULT]:
			objectives.complete(id)
		if not test_mode:
			level.get_node("Disguise").set_uniform(true)
			objectives.complete(M.UNIFORM)
		await _check_b1(level, player, mission, hud, suffix)

		player.position=Vector3(-18.82,-4,-42.53)
		player.camera.look_at(B1.FILE)
		await _frames(55)
		var audio := AudioDirector.find(level)
		_expect(audio._ambience.volume_db < -23.0,"Archive room tone fades down before pickup / "+suffix)
		await _shot("archive_"+suffix)
		_expect(_boards_show_service(level,"Cửa hậu chưa chuẩn bị"),"All signs show unprepared B before pickup / "+suffix)
		mission.backdoor_prepared=true
		await _frames(3)
		_expect(_boards_show_service(level,"Cửa hậu đã chuẩn bị"),"All signs update B preparation before pickup / "+suffix)
		mission.backdoor_prepared=false
		objectives.complete(M.FILE)
		_expect(mission.has_file and is_equal_approx(mission.time_left,120.0),"Pickup starts 120 seconds without a cutscene")
		await _frames(25)
		_expect(audio._ambience.volume_db > -22.0 and audio.played.has("alarm"),"Alarm cues pickup and the ambient mix returns")
		_expect(hud._header.text.contains("02:00") and not hud._status_text.text.contains("02:00")
			and not level.get_node("StealthHud")._alert.visible, "Lockdown uses one countdown and no duplicate alert")

		await _check_routes(level,player,mission,hud,suffix)
		current_scene=null
		level.queue_free()
		_flow=null
		await _frames(20)

	await Cleanup.settle_async_audio(self)
	for failure in _failures: printerr(failure)
	print("K17 V7: %d checks; %d failures" % [_checks,_failures.size()])
	quit(0 if _failures.is_empty() else 1)


func _check_b1(level: Node, player: FirstPersonPlayer, mission: K17MissionController, hud: ObjectiveHud, suffix: String) -> void:
	var s1 := mission.get_security_node("Sensor0") as K17SensorLane
	var s2 := mission.get_security_node("Sensor1") as K17SensorLane
	s1.set_physics_process(false)
	s2.set_physics_process(false)
	s1.restore_checkpoint_state({"phase": 1.0 - s1.phase_offset})
	s2.restore_checkpoint_state({"phase": 4.5 - s2.phase_offset})
	_expect(s1.status_text().begins_with("S1   ✓ QUA") and s2.status_text().begins_with("S2   △ CHỜ"),
		"B1 signs distinguish the safe and warning phases / " + suffix)

	var menus := level.get_node("GameMenus") as GameMenus
	_expect(menus.get_controls_text().contains("F Ném chai") and not menus.get_controls_text().contains("V Đổi hoặc ẩn camera B1"),
		"The pause menu lists the current B1 control / " + suffix)
	for lane: K17SensorLane in [s1, s2]:
		player.global_position = lane.global_position + Vector3(0, -1.15, 1.0)
		player.camera.look_at(lane.get_node("Status").global_position)
		await _frames(5)
		var status := hud._status_text.text
		_expect(status.contains(s1.status_text()) == (lane == s1)
			and status.contains(s2.status_text()) == (lane == s2),
			"One HUD column tracks the nearby lane " + lane.lane_name + " / " + suffix)
		if lane == s1:
			await _shot("b1_" + suffix)
	s1.set_physics_process(true)
	s2.set_physics_process(true)


func _check_routes(level: Node,player: FirstPersonPlayer,mission: K17MissionController,hud: ObjectiveHud,suffix: String) -> void:
	var board := level.get_node("Gameplay/V7Presentation/B1Fork")
	var yard := mission.get_security_node("CourtyardGate") as K17LockdownGate
	var service := mission.get_security_node("MaintenanceGate") as K17LockdownGate
	for name_ in ["B1Fork","GroundFork"]:
		var stand := level.get_node("Gameplay/V7Presentation/"+name_) as Node3D
		for foot in [stand.get_node("WestFoot"),stand.get_node("EastFoot")]:
			var floor_check := PhysicsRayQueryParameters3D.create(foot.global_position+Vector3.UP*.1,foot.global_position-Vector3.UP*.2,17)
			_expect(not player.get_world_3d().direct_space_state.intersect_ray(floor_check).is_empty(),"Sign foot meets collision floor / "+name_)
	mission.set_physics_process(false)
	mission.time_left=50.0
	mission._physics_process(0.0)
	player.position=Vector3(4,-4,-39.5)
	player.camera.look_at(Vector3(4,-1.52,-36.3))
	await _frames(5)
	_expect(mission.route_state(0)==M.RouteState.WARNING and board.get_node("Yard").text.contains("20 giây"),"Board shows the actual scheduled warning")
	_expect(hud.get("minimap").get("_route_marks").x==M.RouteState.WARNING,"Minimap consumes the same warning")
	_expect(hud._header.text.contains("00:50") and hud._status_text.text.contains("Đóng sau 20 giây"),
		"The extraction deadline stays distinct from the gate warning")
	_expect(ObjectiveManager.find(level).get_hint(M.ESCAPE).contains("Theo biển A hoặc B"),"The shipped objective directs players to the new signs")
	await _shot("b1_fork_"+suffix)
	await _check_fork_service(level,player,mission,service,"t70_"+suffix)
	var yard_split := level.get_node("Gameplay/V7Presentation/YardSplit") as Node3D
	player.position=Vector3(16,0,17)
	player.camera.look_at(yard_split.global_position)
	await _frames(5)
	_expect(yard_split.get_node("Yard").text.contains("VÒNG MÉP NAM") and yard_split.get_node("Yard").text.contains("20 giây"),"The signed yard bypass shows its real closing time")
	_expect(yard_split.get_node("Service").text.begins_with("←") and hud._status_text.text.contains("B · Bảo trì phía đông"),"The sign and HUD point to eastern maintenance")
	await _shot("yard_split_"+suffix)
	player.position=Layout.GATES[0]-Vector3.UP*1.1
	await _frames(3)
	mission.time_left=30.0
	mission._physics_process(0.0)
	await _frames(5)
	_expect(hud._header.text.contains("00:30") and hud._header.get_theme_color("font_color") != MenuStyle.ACCENT,
		"The final 30 seconds keep the countdown visible in the warning colour")
	_expect(yard.closing_pending and not yard.is_closed and board.get_node("Yard").text.contains("Đang đóng"),"Occupied gate has a pending state distinct from locked")
	player.position=Vector3(4,0,5.7)
	player.camera.look_at(Vector3(4,2.48,8.9))
	await _frames(5)
	_expect(yard.is_closed and board.get_node("Yard").text.contains("Đã khóa"),"Cleared yard gate closes and updates signs")
	await _check_fork_service(level,player,mission,service,"t90_"+suffix)
	var old_duration := service.release_duration
	service.release_duration=6.5
	await _frames(3)
	_expect(_boards_show_service(level,"Khóa cơ · giữ E 6.5 giây"),"The fork reads the gate's configured hold / "+suffix)
	service.release_duration=old_duration
	service.restore_checkpoint_state({"closed":false})
	await _frames(3)
	_expect(_boards_show_service(level,"Cửa hậu đã mở"),"All signs report B open after the gate opens / "+suffix)


func _check_fork_service(level: Node,player: FirstPersonPlayer,mission: K17MissionController,service: K17LockdownGate,suffix: String) -> void:
	player.position=Vector3(4,0,5.7)
	player.camera.look_at(Vector3(4,2.48,8.9))
	await _frames(3)
	_expect(service.is_closed and service.get_hold_duration(player)==8.0 and _boards_show_service(level,"Khóa cơ · giữ E 8 giây"),"Unprepared B reports its hold at the forks / "+suffix)
	await _shot("ground_fork_"+suffix+"_locked")
	mission.backdoor_prepared=true
	await _frames(3)
	_expect(service.get_hold_duration(player)==0.0 and _boards_show_service(level,"Đã chuẩn bị · nhấn E"),"Prepared B reports the instant action at the forks / "+suffix)
	await _shot("ground_fork_"+suffix+"_prepared")
	mission.backdoor_prepared=false


func _boards_show_service(level: Node,status: String) -> bool:
	for name_ in ["B1Fork","GroundFork","YardSplit"]:
		var label := level.get_node("Gameplay/V7Presentation/"+name_+"/Service") as Label3D
		if not label.text.ends_with("\n"+status):
			return false
	return true


func _frames(count: int) -> void:
	for i in count:
		if is_instance_valid(_flow) and _flow.state==GameStateMachine.State.PAUSED:
			_flow.resume()
		await physics_frame
	# Several physics ticks can run before the signs and HUD get a process tick.
	await process_frame
	await process_frame


func _shot(name_: String) -> void:
	if _out.is_empty() or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(name_+".png"))


func _expect(condition: bool,message: String) -> void:
	_checks+=1
	print("[V7 %s] %s" % ["OK" if condition else "FAIL",message])
	if not condition: _failures.append(message)
