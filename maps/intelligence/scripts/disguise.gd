extends Node3D
## K17 disguise, body discovery and the uniform security rule.
signal body_discovered(body: Guard, witness: Guard)

const REACH := 1.55
const GREEN := Color("#99ecd2")
const GOLD := Color("#ffd68f")
const CLOSED_HIDE := Vector3(8.75, 0.07, -16.55)
const OPEN_HIDE := Vector3(7.25, 0.07, -20.62)

var level: Node3D
var player: FirstPersonPlayer
var mission: K17MissionController
var uniforms := false
var local_alarm := false
var bodies_found := false
var knocks := 0
var exposed_uniform := false
var bodies := {}
var baseline := {}
var carried: Guard
var _body_check := 0.0

func _ready() -> void:
	add_to_group("k17_disguise")
	add_to_group("checkpoint_state")
	process_physics_priority = 10
	install.call_deferred()

func install() -> void:
	level = get_parent() as Node3D
	player = level.get_node("Player")
	mission = level.get_node("Gameplay/Mission")
	if mission.is_test_mode():
		return
	for guard in level.get_node("Guards").get_children():
		register_guard(guard)
	add_tag("SAU VÁCH", CLOSED_HIDE + Vector3.UP * 1.10, GREEN)
	add_tag("LỐI TUẦN TRA", OPEN_HIDE + Vector3.UP * 0.15, GOLD)
	CheckpointManager.find(self).respawned.connect(_restore_poses)

func register_guard(guard: Guard) -> void:
	if guard.vision == null or baseline.has(guard):
		return
	baseline[guard] = Vector3(guard.vision.max_rise_rate, guard.vision.min_rise_rate, guard.vision.suspicious_threshold)
	_apply_uniform(guard)

func unregister_guard(guard: Guard) -> void:
	baseline.erase(guard)

func set_uniform(value: bool) -> void:
	uniforms = value
	for guard in baseline:
		_apply_uniform(guard)

func _apply_uniform(guard: Guard) -> void:
	var rates: Vector3 = baseline[guard]
	var factor := 0.40 if uniforms else 1.0
	guard.vision.max_rise_rate = rates.x * factor
	guard.vision.min_rise_rate = rates.y * factor
	guard.vision.suspicious_threshold = 55.0 if uniforms else rates.z

func _playing() -> bool:
	return mission != null and not mission.is_test_mode() and GameFlow.find(self).state == GameStateMachine.State.PLAYING

func _physics_process(delta: float) -> void:
	if not _playing():
		return
	if not uniforms and ObjectiveManager.find(self).is_completed(K17MissionController.ENTER):
		for guard: Guard in baseline:
			if guard.can_process() and not is_down(guard) and guard.vision.can_see_target:
				_report_exposure(guard)
	if is_instance_valid(carried):
		var offset := player.global_basis.z * 0.83
		var start := player.global_position + Vector3.UP * .36
		var hit := player.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(start, start + offset, 1))
		if not hit.is_empty():
			offset = Vector3(hit.position.x - start.x, 0, hit.position.z - start.z) * .8
		carried.global_position = player.global_position + offset
	_body_check += delta
	if not bodies.is_empty() and _body_check >= .12:
		_body_check = 0.0
		_check_bodies()

func _report_exposure(guard: Guard) -> void:
	guard.vision.detection = GuardVision.DETECTION_MAX
	guard.vision._update_awareness()
	if not exposed_uniform:
		exposed_uniform = true
		raise_local_alarm("Phát hiện thường phục. Đội phản ứng được điều động.", guard.global_position, "UNIFORM_EXPOSED")
		level.get_node("Gameplay/Reinforcements").report_uniform_exposure()
	if not guard.get("posted") and guard.machine.current != GuardStateMachine.CHASE and guard.machine.current != GuardStateMachine.NONE:
		guard.machine.request_transition(GuardStateMachine.CHASE, "phát hiện thường phục", player.global_position)

func _check_bodies() -> void:
	for id in bodies:
		var record: Dictionary = bodies[id]
		if record.found:
			continue
		var body := level.get_node_or_null("Guards/" + String(id)) as Guard
		if body == null:
			continue
		var target := body.global_position + Vector3.UP * .36
		for witness: Guard in baseline:
			if not witness.can_process() or is_down(witness) or witness.vision.global_position.distance_squared_to(target) > 42.25:
				continue
			if witness.vision.is_in_view(target) and visible_ray(witness.vision.global_position, target):
				record.found = true
				bodies_found = true
				body_discovered.emit(body, witness)
				raise_local_alarm("Tuần tra phát hiện lính bất tỉnh.", target, "BODY_FOUND_" + String(id))
				break

func visible_ray(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return level.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func is_down(guard: Guard) -> bool:
	return bodies.has(guard.name)

func target_guard() -> Guard:
	if not _playing():
		return null
	var best: Guard
	var nearest := INF
	var eye := player.camera.global_position
	var forward := -player.camera.global_basis.z
	for guard: Guard in baseline:
		var down := is_down(guard)
		var origin := guard.global_position
		if player.global_position.distance_squared_to(origin) > REACH * REACH:
			continue
		var point := origin + Vector3.UP * (.35 if down else 1.10)
		var direction := point - eye
		if forward.dot(direction.normalized()) < .82 or not visible_ray(eye, point):
			continue
		var score := direction.length_squared()
		if score < nearest:
			nearest = score
			best = guard
	return best

func can_knock(guard: Guard) -> bool:
	return guard.machine != null and guard.machine.current != GuardStateMachine.CHASE and not guard.vision.can_see_target and (
		(-guard.global_basis.z).dot((player.global_position - guard.global_position).normalized()) <= -.15)

func try_interact_body() -> bool:
	if not _playing():
		return false
	if is_instance_valid(carried):
		carried = null
		return true
	var guard := target_guard()
	if guard == null:
		return false
	if not is_down(guard):
		if not can_knock(guard):
			raise_local_alarm("Ra tay hụt nhịp.", guard.global_position, "KNOCK_MISSED")
			return true
		bodies[guard.name] = {"found": false}
		knocks += 1
		_fall(guard)
		mark("DOWN_" + String(guard.name))
		return true
	if not uniforms:
		set_uniform(true)
		ObjectiveManager.find(self).try_complete(K17MissionController.UNIFORM)
		mission.queue_radio("Lam: Đã mặc đồng phục. Giấu lính sau vật che.", 5, "uniform")
		mark("UNIFORM_" + String(guard.name))
	carried = guard
	return true

func interaction_prompt() -> String:
	if is_instance_valid(carried):
		return "[E] Đặt lính xuống"
	var guard := target_guard()
	if guard == null:
		return ""
	if is_down(guard):
		return "[E] Kéo lính" if uniforms else "[E] Lấy đồng phục và kéo lính"
	return "[E] Hạ gục · Lính quay lưng" if can_knock(guard) else "Chờ lính quay lưng"

func _fall(guard: Guard) -> void:
	guard.stop_moving()
	guard.velocity = Vector3.ZERO
	guard.collision_layer = 0
	guard.set_physics_process(false)
	guard.agent.avoidance_enabled = false
	guard.vision.reset()
	guard.vision.set_physics_process(false)
	guard.hearing.remove_from_group("noise_listeners")
	guard.hearing.set_physics_process(false)
	guard.alert_icon.hide()
	guard.get_node("Model").rotation.z = PI / 2.0
	guard.get_node("Model").position.y = .30

func _restore_poses(_checkpoint: Checkpoint) -> void:
	for guard: Guard in baseline:
		if is_down(guard):
			guard.global_position = bodies[guard.name].position
			_fall(guard)
			continue
		guard.collision_layer = 4
		guard.set_physics_process(true)
		guard.agent.avoidance_enabled = true
		guard.vision.set_physics_process(true)
		if not guard.hearing.is_in_group("noise_listeners"):
			guard.hearing.add_to_group("noise_listeners")
		guard.hearing.set_physics_process(true)
		guard.get_node("Model").rotation.z = 0.0
		guard.get_node("Model").position.y = 0.0
	set_uniform(uniforms)

func get_checkpoint_state() -> Dictionary:
	var saved := {}
	for id in bodies:
		var guard := level.get_node_or_null("Guards/" + String(id)) as Guard
		if guard != null:
			saved[id] = {"found": bodies[id].found, "position": guard.global_position}
	return {"uniform": uniforms, "bodies": saved, "alarm": local_alarm,
		"found": bodies_found, "knocks": knocks, "exposed": exposed_uniform}

func restore_checkpoint_state(saved: Dictionary) -> void:
	uniforms = saved.get("uniform", false)
	bodies = saved.get("bodies", {}).duplicate(true)
	local_alarm = saved.get("alarm", false)
	bodies_found = saved.get("found", false)
	knocks = saved.get("knocks", 0)
	exposed_uniform = saved.get("exposed", false)
	carried = null

func raise_local_alarm(message: String, at: Vector3, event: String) -> void:
	mark(event)
	if local_alarm:
		return
	local_alarm = true
	mission.queue_radio(message + " Chốt B1 giữ cửa.", 9, "")
	var alarm := SecurityAlarm.find(self)
	if alarm:
		alarm.raise_alarm(at, message, 18.0)

func archive_clear() -> bool:
	if mission == null or mission.is_test_mode():
		return true
	var post := level.get_node_or_null("Guards/Guard6") as Guard
	return post != null and (is_down(post) or (not local_alarm and post.call("is_away_from_post")))

func add_tag(words: String, point: Vector3, color: Color) -> void:
	var tag := Label3D.new()
	tag.text = words
	tag.modulate = color
	tag.font_size = 52
	tag.outline_size = 10
	tag.pixel_size = .0018
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = point
	add_child(tag)

func status_lines() -> Array[String]:
	if not _playing() or mission.has_file:
		return []
	if local_alarm:
		return ["Đồng phục · B1 giữ chốt" if uniforms else "Đã lộ thường phục · B1 giữ chốt"]
	if uniforms:
		return ["Đã mặc đồng phục"]
	return ["Thường phục · Tránh mọi tầm nhìn"]

func mark(event: String) -> void:
	if OS.is_debug_build():
		print("[K17 disguise] ", event)
