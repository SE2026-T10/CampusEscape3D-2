extends Node3D
## K17-only disguise, discovery and B1 diversion.
const DUTY := Vector3(6.85, 0.06, -20.10)
const CLOSED_HIDE := Vector3(8.75, 0.07, -16.55)
const OPEN_HIDE := Vector3(7.25, 0.07, -20.62)
const CALL := Vector3(4.0, -4.0, -50.6)
const POST := Vector3(-26.5, -4.0, -47.0)
const CHECK := Vector3(-23.8, -4.0, -47.0)
const WITNESS_START := Vector3(10.65, 0.06, -15.15)
const WITNESS_CORNER := Vector3(10.65, 0.06, -20.65)
const WITNESS_END := Vector3(6.45, 0.06, -20.65)
const CALL_SECONDS := 44.0
const GREEN := Color("#99ecd2")
const GOLD := Color("#ffd68f")

var level: Node3D
var player: FirstPersonPlayer
var duty: Guard
var witness: Guard
var post: Guard
var mission: K17MissionController
var body_guard: Guard
var uniforms := false
var carrying := false
var stashed := ""
var bodies_found := false
var local_alarm := false
var elapsed := 0.0
var called_at := -1.0
var knocks := 0
var active := false
var call_refusals := 0
var reached_b1 := false
var post_downed := false
var baseline: Dictionary

func _ready() -> void:
	add_to_group("checkpoint_state")
	install.call_deferred()


func install() -> void:
	level = get_parent() as Node3D
	player = level.get_node("Player")
	mission = level.get_node("Gameplay/Mission")
	duty = level.get_node_or_null("Guards/Guard5") as Guard
	witness = level.get_node_or_null("Guards/Guard3") as Guard
	post = level.get_node_or_null("Guards/Guard6") as Guard
	add_child(make_intercom())
	if duty == null:
		return
	for guard in level.get_node("Guards").get_children():
		if guard is Guard and guard.vision:
			baseline[guard] = Vector3(guard.vision.max_rise_rate, guard.vision.min_rise_rate, guard.vision.suspicious_threshold)
	add_tag("SAU VÁCH", CLOSED_HIDE + Vector3.UP * 1.10, GREEN)
	add_tag("LỐI TUẦN TRA", OPEN_HIDE + Vector3.UP * 0.15, GOLD)
	fill_light(Vector3(8.8, 2.5, -20.2), 5.2, 0.58)
	fill_light(Vector3(9.75, 2.4, -16.3), 4.5, 0.45)
	CheckpointManager.find(self).respawned.connect(_restore_poses)


func _begin_watch() -> void:
	active = true
	_restore_poses(null)
	show_comms("Lam · Dùng F gần lính để cải trang, hoặc đi thẳng xuống B1.")


func _restore_poses(_checkpoint: Checkpoint) -> void:
	if duty == null:
		return
	set_uniform(uniforms)
	for guard in [duty, witness, post]:
		guard.stop_moving()
		guard.set_physics_process(not active)
		guard.get_node("Model").rotation.z = 0.0
		guard.get_node("Model").position.y = 0.0
		guard.vision.reset()
		guard.vision.set_physics_process(true)
		guard.collision_layer = 4
	if active:
		set_pose(duty, DUTY, Vector3.LEFT)
		set_pose(witness, WITNESS_START, Vector3.FORWARD)
		set_pose(post, POST, Vector3.RIGHT)
		if body_guard == duty:
			fall_guard(duty)
			if stashed in ["closed", "open"]:
				duty.global_position = CLOSED_HIDE if stashed == "closed" else OPEN_HIDE
		if post_downed:
			fall_guard(post)


func get_checkpoint_state() -> Dictionary:
	return {"active": active, "uniform": uniforms, "stash": stashed, "alarm": local_alarm,
		"found": bodies_found, "knocks": knocks, "post_downed": post_downed}


func restore_checkpoint_state(saved: Dictionary) -> void:
	active = saved.get("active", false)
	uniforms = saved.get("uniform", false)
	stashed = saved.get("stash", "")
	local_alarm = saved.get("alarm", false)
	bodies_found = saved.get("found", false)
	knocks = saved.get("knocks", 0)
	post_downed = saved.get("post_downed", false)
	body_guard = duty if not stashed.is_empty() else null
	carrying = false
	called_at = -1.0
	elapsed = 0.0
	reached_b1 = false
	call_refusals = 0


func _physics_process(delta: float) -> void:
	if duty == null or GameFlow.find(self).state != GameStateMachine.State.PLAYING:
		return
	if not active:
		if ObjectiveManager.find(self).is_completed(K17MissionController.VAULT):
			_begin_watch()
		else:
			return
	elapsed += delta
	if not reached_b1 and player.global_position.y < -3.35:
		reached_b1 = true
		mark("B1_" + ("UNIFORM" if uniforms else "DIRECT"))
	update_duty()
	update_witness()
	update_post()
	if carrying and is_instance_valid(body_guard):
		body_guard.global_position = player.global_position + player.global_basis.z * 0.83


func _input(event: InputEvent) -> void:
	if not active or not event.is_action_pressed("use_item") or event.is_echo():
		return
	var hud := level.get_node("ObjectiveHud") as ObjectiveHud
	if GameFlow.find(self).state != GameStateMachine.State.PLAYING or hud.is_journal_open() or next_action().is_empty():
		return
	get_viewport().set_input_as_handled()
	interact()


func update_duty() -> void:
	if body_guard == duty:
		return
	var face := Vector3.LEFT if can_knock(false) else Vector3.FORWARD
	set_pose(duty, DUTY, face)

func update_witness() -> void:
	var t := fposmod(maxf(elapsed - 13.0, 0.0), 29.0)
	var point := WITNESS_START
	var face := Vector3.FORWARD
	if t < 3.6:
		point = WITNESS_START.lerp(WITNESS_CORNER, t / 3.6)
	elif t < 6.8:
		point = WITNESS_CORNER.lerp(WITNESS_END, (t - 3.6) / 3.2)
		face = Vector3.LEFT
	elif t < 8.8:
		point = WITNESS_END
		face = Vector3.LEFT
	elif t < 12.0:
		point = WITNESS_END.lerp(WITNESS_CORNER, (t - 8.8) / 3.2)
		face = Vector3.RIGHT
	elif t < 15.6:
		point = WITNESS_CORNER.lerp(WITNESS_START, (t - 12.0) / 3.6)
		face = Vector3.RIGHT
	set_pose(witness, point, face)
	if body_guard != duty or carrying or bodies_found:
		return
	var target := duty.global_position + Vector3.UP * 0.36
	if witness.vision.is_in_view(target) and witness.vision.global_position.distance_to(target) < 6.5 and visible_ray(witness.vision.global_position, target):
		bodies_found = true
		raise_local_alarm("Tuần tra thấy lính bất tỉnh ở tầng trên.", "BODY_FOUND_" + stashed.to_upper())

func update_post() -> void:
	if post_downed:
		return
	var since := elapsed - called_at
	var point := POST
	var face := Vector3.RIGHT
	if active_call():
		point = POST.lerp(CHECK, minf(1.0, since / 1.65))
		face = Vector3.LEFT
	elif called_at >= 0.0 and not local_alarm and since < CALL_SECONDS + 1.65:
		point = CHECK.lerp(POST, (since - CALL_SECONDS) / 1.65)
	if local_alarm and post.global_position.distance_to(POST) > 0.06:
		point = post.global_position.move_toward(POST, 2.0 / Engine.physics_ticks_per_second)
	set_pose(post, point, face)

func set_pose(guard: Guard, at: Vector3, face: Vector3) -> void:
	guard.velocity = (at - guard.global_position) * Engine.physics_ticks_per_second
	guard.global_position = at
	guard.rotation.y = atan2(-face.x, -face.z)

func visible_ray(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func can_reach_guard(guard: Guard) -> bool:
	return close_to(guard.global_position, 1.45) and visible_ray(
		player.camera.global_position, guard.global_position + Vector3.UP * 0.45)


func close_to(point: Vector3, radius: float) -> bool:
	return player.global_position.distance_to(point) <= radius

func can_knock(b1: bool) -> bool:
	var beat := fposmod(elapsed + (1.1 if b1 else 0.0), 3.2)
	return beat >= 1.40 and beat <= 2.36

func active_call() -> bool:
	return called_at >= 0.0 and elapsed - called_at < CALL_SECONDS and not local_alarm

func next_action() -> String:
	if not active or mission.has_file: return ""
	if carrying:
		if close_to(CLOSED_HIDE, 1.0): return "closed"
		if close_to(OPEN_HIDE, 1.0): return "open"
		return ""
	if close_to(CALL, 1.2): return "call"
	if body_guard == null and can_reach_guard(duty): return "knock"
	if body_guard == duty and stashed != "closed" and not bodies_found and can_reach_guard(duty): return "take"
	if not post_downed and can_reach_guard(post): return "knock_b1"
	return ""

func interact() -> void:
	var action := next_action()
	match action:
		"knock", "knock_b1":
			var at_post := action == "knock_b1"
			if not can_knock(at_post):
				raise_local_alarm("Ra tay hụt nhịp.", "KNOCK_MISSED")
				return
			var target := post if at_post else duty
			knocks += 1
			fall_guard(target)
			if not at_post:
				body_guard = duty
				stashed = "floor"
				show_comms("Đã hạ lính. Bấm F lần nữa để lấy đồng phục và kéo lính.")
			else:
				show_comms("Lính giữ hồ sơ đã bất tỉnh.")
			mark("DOWN_B1" if at_post else "DOWN_SURFACE")
		"take":
			carrying = true
			set_uniform(true)
			show_comms("Đã mặc đồng phục. Kéo lính tới sau vách để tuần tra không nhìn thấy.")
			mark("UNIFORM")
		"closed", "open":
			stashed = action
			carrying = false
			duty.global_position = CLOSED_HIDE if stashed == "closed" else OPEN_HIDE
			duty.rotation.y = 0.0
			show_comms("Vách chắn tầm nhìn từ lối tuần tra." if stashed == "closed" else "Lính đang nằm ở chỗ hở, tuần tra có thể trông thấy.")
			mark("HIDE_" + stashed.to_upper())
		"call":
			if local_alarm:
				show_comms("Lính nghe báo động nên bỏ qua nút gọi và giữ chốt.")
				call_refusals += 1
				mark("CALL_REFUSED")
			elif not active_call() and not post_downed:
				called_at = elapsed
				show_comms("Lính rời chốt đi kiểm tra cuối hành lang. Tiến tới cửa hồ sơ.")
				play_cue("reader_beep")
				mark("CALL_ACCEPTED")

func fall_guard(target: Guard) -> void:
	target.velocity = Vector3.ZERO
	target.collision_layer = 0
	target.vision.reset()
	target.vision.set_physics_process(false)
	target.get_node("AlertIcon").hide()
	target.get_node("Model").rotation.z = PI / 2.0
	target.get_node("Model").position.y = 0.30
	if target == post:
		post_downed = true

func set_uniform(value: bool) -> void:
	uniforms = value
	for guard in baseline:
		var rates: Vector3 = baseline[guard]
		var factor := 0.40 if value else 1.0
		guard.vision.max_rise_rate = rates.x * factor
		guard.vision.min_rise_rate = rates.y * factor
		guard.vision.suspicious_threshold = 55.0 if value else rates.z

func raise_local_alarm(text: String, event: String) -> void:
	if local_alarm:
		return
	local_alarm = true
	show_comms(text + " B1 giữ chốt.")
	play_cue("alarm")
	mark(event + ("_B1" if reached_b1 else ""))

func show_comms(text: String) -> void:
	mission.queue_radio(text, 9, "")

func play_cue(name: String) -> void:
	var audio := AudioDirector.find(self)
	if audio:
		audio.play_sfx(name, -12.0)

func mark(name: String) -> void:
	if OS.is_debug_build(): print("[K17 disguise] ", name)


func archive_clear() -> bool:
	return post == null or post_downed or (active_call() and post.global_position.distance_to(POST) > 1.2)

func box(parent: Node3D, point: Vector3, size: Vector3, color: Color, lit := false) -> void:
	var piece := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	piece.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if lit:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	piece.material_override = material
	piece.position = point
	parent.add_child(piece)

func make_intercom() -> Node3D:
	var device := Node3D.new()
	device.position = CALL + Vector3(0.0, 0.0, -1.08)
	box(device, Vector3(0, 0.65, 0), Vector3(0.11, 1.3, 0.11), Color("#344e56"))
	box(device, Vector3(0, 1.18, 0), Vector3(0.42, 0.35, 0.18), Color("#2a3b44"))
	box(device, Vector3(0, 1.19, 0.101), Vector3(0.14, 0.105, 0.022), GREEN, true)
	return device

func fill_light(point: Vector3, distance: float, energy: float) -> void:
	var light := OmniLight3D.new()
	light.position = point
	light.omni_range = distance
	light.light_energy = energy
	light.light_color = Color("#e4efe7")
	add_child(light)

func add_tag(words: String, point: Vector3, color: Color) -> void:
	var tag := Label3D.new()
	tag.text = words
	tag.position = point
	tag.modulate = color
	tag.font_size = 52
	tag.outline_size = 10
	tag.pixel_size = 0.0028
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(tag)

func status_lines() -> Array[String]:
	var lines: Array[String] = []
	if not active or mission.has_file or player.global_position.distance_to(DUTY) > 55.0:
		return lines
	var peak := 0.0
	for guard in baseline:
		peak = maxf(peak, guard.vision.detection)
	var outfit := "Đồng phục" if uniforms else "Trang phục gốc"
	lines.append("%s · %s" % [outfit, "B1 giữ chốt" if local_alarm else
		("Nghi ngờ %d%%" if uniforms and peak >= 55.0 else "Phát hiện %d%%") % int(peak)])
	var action := next_action()
	match action:
		"knock", "knock_b1":
			lines.append("F · Ra tay đúng nhịp" if can_knock(action == "knock_b1") else "Chờ nhịp · Ra tay sớm sẽ báo động")
		"take": lines.append("F · Lấy đồng phục và kéo lính")
		"closed": lines.append("F · Giấu lính sau vách")
		"open": lines.append("F · Đặt lính ở chỗ hở")
		"call": lines.append("F · Gọi kiểm tra")
		_:
			if carrying: lines.append("Đang kéo lính · Tìm chỗ khuất")
			elif active_call(): lines.append("Lính rời chốt · Còn %d giây" % ceili(CALL_SECONDS - elapsed + called_at))
	return lines
