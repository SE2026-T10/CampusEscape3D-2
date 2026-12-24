extends SceneTree

## Reproducible HUD fixtures. Positions and perception levels are controlled, not playthroughs.
## --script res://tools/qa_stealth_hud.gd [-- --images=res://.local/phase-2-4/images]
const CASES := {
	&"expanded_library": [Vector3(0, 0.05, 15.5), Vector3(-5, 0.05, 15.5)],
	&"intelligence_k17": [Vector3(-36, 0.05, 41.2), Vector3(-30, 0.05, 41.2)],
	&"isg_museum": [Vector3(18, 0.05, 22), Vector3(18, 0.05, 17.5)],
	&"museum": [Vector3(-11, 0.05, 8), Vector3(-5, 0.05, 8)],
	&"grocery_morning": [Vector3(-4, 0.05, 1.9), Vector3(2, 0.05, 1.9)],
}
const STATES := [StealthDirector.Status.NONE, StealthDirector.Status.INVESTIGATING, StealthDirector.Status.CHASE]
const NAMES := ["patrol", "investigate", "chase"]
var failures := 0
var checked := 0
var images := ""
var benchmark := false


func _initialize() -> void:
	root.unfocusable = true
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--images="):
			images = ProjectSettings.globalize_path(arg.trim_prefix("--images="))
			DirAccess.make_dir_recursive_absolute(images)
		benchmark = benchmark or arg == "--benchmark"
	for id in CASES:
		if await _check_map(id) != true:
			failures += 1
		paused = false
		var level := current_scene
		current_scene = null
		level.queue_free()
		await _frames(10)
	print("HUD QA: ", checked, " checks, ", failures, " failures")
	quit(1 if failures else 0)


func _check_map(id: StringName) -> bool:
	var level: Node = load(LevelCatalog.scene_of(id)).instantiate()
	if id == LevelCatalog.GROCERY:
		level.get_node("Gameplay/GroceryHeist").seed_value = 5
		level.get_node("Gameplay/GroceryHeist").forced_vault = 0
	root.add_child(level)
	current_scene = level
	await _frames(18)
	var flow := GameFlow.find(level)
	# A focus change while the render window opens can pause the first fixture.
	if flow.state == GameStateMachine.State.PAUSED:
		flow.resume()
		await _frames(3)
	var player := level.get_node("Player") as FirstPersonPlayer
	var hud := level.get_node("StealthHud") as StealthHud
	var director := StealthDirector.find(level)
	var guards := get_nodes_in_group("guards")
	var guard := guards[0] as Guard
	print("MAP ", id, " / ", guard.name)
	if id == LevelCatalog.INTELLIGENCE:
		# Isolate the staged patrol from K17’s independent civilian-clothing alarm.
		level.get_node("Disguise").set_physics_process(false)
	if id == LevelCatalog.MUSEUM_HEIST:
		_check(not hud.visible, "Preparation hides HUD")
		level.get_node("StartingDoor").interact(player)
		for i in 120:
			if flow.state == GameStateMachine.State.PLAYING:
				break
			await physics_frame
	if id == LevelCatalog.GROCERY:
		_check(not guard.vision.can_process(), "Staff waits for theft")
		ObjectiveManager.find(level).try_complete(GroceryHeist.ENTER)
		var heist := GroceryHeist.find(level)
		heist.loots[0].set_available(true)
		heist.loots[0].interact(player)
		await _frames(5)
		_check(heist.has_loot() and guard.vision.can_process(), "Staff observes after first pickup")
		for shopper in get_nodes_in_group("shoppers"):
			_check(not shopper.has_node("GuardIndicator"), "No guard fan for civilian")
	for visual in get_nodes_in_group("debug_visuals"):
		_check(not visual.visible, "Debug overlay hidden: " + str(visual.name))
	_check(hud.visible and hud.get_stamina() == player.stamina and player.stamina.enabled, "Real stamina")
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	director.set_physics_process(false)
	for actor in guards:
		actor.set_physics_process(false)
		actor.agent.avoidance_enabled = false
		actor.vision.reset()
		if actor != guard:
			actor.vision.set_physics_process(false)
		_check(actor.has_node("GuardIndicator") and not actor.alert_icon.visible, "One fan without an icon")
	var from: Vector3 = CASES[id][0]
	var to: Vector3 = CASES[id][1]
	player.global_position = from
	guard.global_position = to
	player.look_at(to)
	player.camera.look_at(to + Vector3.UP * 1.1)
	guard.look_at(from)
	guard.vision.max_rise_rate = 0
	guard.vision.min_rise_rate = 0
	guard.vision.decay_rate = 0
	var projection := guard.get_node("GuardIndicator")
	await _frames(8)
	for i in 3:
		if i > 0:
			guard.machine.request_transition(i, "HUD QA", from)
		guard.vision.detection = [0.0, 48.0, 100.0][i]
		director.status = STATES[i]
		await _frames(9)
		_check(not guard.alert_icon.visible and projection.fan.is_visible_in_tree() and projection.fan_mesh.get_surface_count() > 0, "Visible fan " + NAMES[i])
		var colour: Color = projection.fill_material.albedo_color
		_check(colour.to_html(false) == ["4dff66", "ffcf49", "ff5146"][i], "Fan colour " + NAMES[i])
		_check(hud._alert.visible == (i > 0) and hud._card.visible, "Banner " + NAMES[i])
		if i > 0:
			_check(hud._meter.visible, "Meter is visible")
			_check(is_equal_approx(hud._meter.value, [0.0, 0.48, 1.0][i]), "Aggregate meter")
			_check(hud._alert.size.y < 110, "No tall panel on first reveal")
		print("  ", NAMES[i], " ", hud._banner.text, " ", hud._meter.value, " ", hud._noise.text)
		if not images.is_empty():
			await RenderingServer.frame_post_draw
			var path := images.path_join("%s-%s.png" % [id, NAMES[i]])
			var frame := root.get_texture().get_image()
			_check(frame.get_size() == Vector2i(1280, 720), "Screenshot resolution")
			_check(frame.save_png(path) == OK, "Save " + path)
		await _check_layout(hud, level.get_node("ObjectiveHud"))
	player.stamina.update(true, true, 5.0)
	await process_frame
	await process_frame
	_check(hud._stamina_bar.value == 0.0 and hud._stamina_text.text == tr("hud.exhausted"), "Exhaustion feedback")
	player.stamina.update(false, false, 8.0)
	await process_frame
	await process_frame
	_check(hud._stamina_bar.value == 1.0 and hud._stamina_text.text == tr("hud.stamina"), "Stamina recovered")
	if benchmark:
		await _measure(guards, from, to)
	return true


func _check_layout(hud: StealthHud, objectives: ObjectiveHud) -> void:
	var original := root.size
	var scale := root.content_scale_factor
	for size in [Vector2i(1024, 576), Vector2i(1024, 768), Vector2i(1280, 720),
			Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
		root.size = size
		for factor in GameSettings.HUD_SCALES:
			root.content_scale_factor = factor
			await _frames(3)
			var view := root.get_visible_rect().grow(1)
			var alert := hud._alert.get_global_rect()
			var card := hud._card.get_global_rect()
			_check(root.size == size, "Actual viewport size %s" % size)
			if not hud._alert.visible:
				_check(view.encloses(card), "Patrol status fits %s at %s" % [size, factor])
				continue
			_check(alert.size.y < 110 and alert.encloses(hud._meter.get_global_rect()), "Compact alert and visible meter")
			_check(not hud._banner.get_global_rect().intersects(hud._meter.get_global_rect()), "Alert text clears the meter")
			_check(view.encloses(alert) and view.encloses(card), "Status fits %s at %s" % [size, factor])
			var museum_bar := objectives.get_node_or_null("../CarryHud/ItemBar") as Control
			for control in [objectives._panel, objectives._status_panel, objectives._slots, museum_bar]:
				if control and control.is_visible_in_tree():
					var area: Rect2 = control.get_global_rect()
					_check(not alert.intersects(area) and not card.intersects(area), "Collision with %s %s @%s" % [control.name, size, factor])
	root.content_scale_factor = scale
	root.size = original
	await _frames(4)


func _measure(guards: Array[Node], from: Vector3, to: Vector3) -> void:
	var side := (to - from).normalized().cross(Vector3.UP)
	for i in mini(guards.size(), 3):
		var actor := guards[i] as Guard
		actor.global_position = to + side * (i if i < 2 else -1)
		actor.show()
		actor.look_at(from)
		actor.vision.set_physics_process(true)
		actor.vision.max_rise_rate = 0
		actor.vision.min_rise_rate = 0
	await _frames(30)
	var samples: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in 90:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append((now - last) / 1000.0)
		last = now
	samples.sort()
	var visible := 0
	for actor in guards:
		if actor.get_node("GuardIndicator").fan.is_visible_in_tree():
			visible += 1
	_check(visible == 3, "Three simultaneous fans")
	print("  Render ", visible, " fans, median %.2f ms, p95 %.2f ms" % [samples[45], samples[85]])


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, description: String) -> void:
	checked += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", description)
