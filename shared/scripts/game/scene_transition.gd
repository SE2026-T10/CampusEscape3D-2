extends Node

enum Mode { START_MISSION, RESTART, RETURN_MENU, RESPAWN }
const SCREEN := preload("res://shared/scenes/ui/loading_screen.tscn")
const MENU := "res://shared/scenes/ui/main_menu.tscn"
const POINTER_LOCK_TIMEOUT_MS := 2000
const TIPS := {
	&"expanded_library": ["Review clues in your journal.", "The library has several exits.", "Thrown objects can distract guards."],
	&"intelligence_k17": ["Watch where the guards are facing.", "Disguises can help you reach restricted areas.", "Plan your escape before taking the documents."],
	&"isg_museum": ["Meet your teammate outside the main entrance.", "Crouch behind low walls to stay out of sight.", "Press J to review the plan."],
	&"museum": ["Watch patrols before entering restricted areas.", "Large exhibits can provide cover.", "Remember the route back to the entrance."],
	&"grocery_morning": ["Shelves can block the staff's view.", "Watch out for staff and security cameras.", "Check the shopping list before leaving."],
}

var busy := false
var last_mission: StringName
var _last_tip := {}
var _view
var _path: String
var _mode: Mode
var _waiting_for_click := false
var _capture_deadline := 0
var _capture_error: JavaScriptObject
var _loading := false
var _started_at: int
var _resource_ms: int
var _first_paint_ms: int
var _active_mission: PackedScene


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func request(path: String, mode: Mode) -> bool:
	if busy or path.is_empty():
		return false
	busy = true
	_path = path
	_mode = mode
	_started_at = Time.get_ticks_msec()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_run.call_deferred()
	return true


func _input(event: InputEvent) -> void:
	if _waiting_for_click and _view.menu_button.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_return_after_error()
		return
	if busy and (not is_instance_valid(_view) or not _view.actions.visible
			or event.is_action_pressed("pause") or event.is_action_pressed("show_controls")):
		get_viewport().set_input_as_handled()


func _ensure_view() -> void:
	if is_instance_valid(_view):
		return
	_view = SCREEN.instantiate()
	add_child(_view)
	_view.confirm.connect(_confirm)
	_view.retry.connect(_run)
	_view.menu.connect(_return_after_error)


func fade_reset(reset: Callable) -> bool:
	if busy:
		return false
	busy = true
	_fade_reset.call_deferred(reset)
	return true


func _fade_reset(reset: Callable) -> void:
	_ensure_view()
	_view.configure("", "", "", null)
	get_tree().paused = true
	await _fade_in(0.15)
	if reset.is_valid():
		reset.call()
	get_tree().paused = true
	_mode = Mode.RESPAWN
	await _reveal()


func _fade_in(seconds: float) -> void:
	_view.surface.modulate.a = 0.0
	if DisplayServer.get_name() != "headless":
		await create_tween().tween_property(_view.surface, "modulate:a", 1.0, seconds).finished
	_view.surface.modulate.a = 1.0


func _run() -> void:
	if _loading:
		return
	_loading = true
	_ensure_view()
	var id := LevelCatalog.id_of_scene(_path)
	var entry := LevelCatalog.get_level(id)
	if _mode == Mode.START_MISSION and not entry.is_empty():
		if id != LevelCatalog.TUTORIAL:
			last_mission = id
		var image_path := "res://shared/assets/textures/mission_previews/%s.webp" % id
		var preview := load(image_path) as Texture2D if ResourceLoader.exists(image_path) else null
		var tips: Array = TIPS.get(id, [])
		var hint := ""
		if not tips.is_empty():
			var previous := int(_last_tip.get(id, -1))
			var chosen := (previous + randi_range(1, tips.size() - 1)) % tips.size() if previous >= 0 else randi_range(0, tips.size() - 1)
			_last_tip[id] = chosen
			hint = tr(tips[chosen])
		var title: String = tr(entry.test_title) if _path == entry.get("test_scene", "") else tr(entry.title)
		_view.configure(title, tr(entry.get("subtitle", "")), hint, preview)
	else:
		_view.configure("", "", "", null)
	if _mode == Mode.START_MISSION:
		_view.show_progress(tr("Loading mission"))
	_view.surface.modulate.a = 0.22
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_first_paint_ms = Time.get_ticks_msec() - _started_at
		await create_tween().tween_property(_view.surface, "modulate:a", 1.0, 0.15).finished
	else:
		_view.surface.modulate.a = 1.0
		await get_tree().process_frame
		_first_paint_ms = Time.get_ticks_msec() - _started_at
	var packed: PackedScene
	if _mode in [Mode.RESTART, Mode.RESPAWN] and _active_mission != null and _active_mission.resource_path == _path:
		packed = _active_mission
	# Headless runs have no loading animation to keep responsive. Loading on
	# the main thread avoids leftover RefCounted objects on Godot 4.7.2.
	elif OS.has_feature("web") or DisplayServer.get_name() == "headless":
		packed = load(_path) as PackedScene
	else:
		var error := ResourceLoader.load_threaded_request(_path, "PackedScene")
		if error != OK:
			_failed(error)
			return
		var samples: Array = []
		var amount := -1.0
		var state := ResourceLoader.load_threaded_get_status(_path, samples)
		while state == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			amount = maxf(amount, float(samples[0]) * 85.0) if not samples.is_empty() else amount
			if _mode == Mode.START_MISSION:
				_view.show_progress(tr("Loading mission"), amount)
			await get_tree().process_frame
			state = ResourceLoader.load_threaded_get_status(_path, samples)
		if state == ResourceLoader.THREAD_LOAD_LOADED:
			packed = ResourceLoader.load_threaded_get(_path) as PackedScene
	if packed == null:
		_failed(ERR_CANT_OPEN)
		return
	_resource_ms = Time.get_ticks_msec() - _started_at
	if _mode == Mode.START_MISSION:
		_view.show_progress(tr("Preparing mission"))
	var swap_error := get_tree().change_scene_to_packed(packed)
	if swap_error != OK:
		_failed(swap_error)
		return
	await get_tree().scene_changed
	_active_mission = null if _mode == Mode.RETURN_MENU else packed
	# New scenes initialize their normal state and input mode in _ready().
	get_tree().paused = true
	for i in 2:
		await get_tree().physics_frame
	await get_tree().process_frame
	if OS.has_feature("web") and _mode != Mode.RETURN_MENU and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_wait_for_click()
	else:
		if _mode == Mode.START_MISSION:
			_view.show_progress(tr("Mission ready"), 100.0 if not OS.has_feature("web") else -1.0)
		await _finish()


func _wait_for_click() -> void:
	_loading = false
	_waiting_for_click = true
	_view.show_action(true)


func _confirm() -> void:
	if not _waiting_for_click or _capture_deadline != 0:
		return
	_view.show_action(true)
	_view.start_button.disabled = true
	_capture_deadline = Time.get_ticks_msec() + POINTER_LOCK_TIMEOUT_MS
	# Godot 4.7's Web wrapper drops the promise returned by requestPointerLock.
	# Handle rejection here, and poll the actual lock for older browsers.
	var canvas = JavaScriptBridge.get_interface("document").getElementById("canvas")
	if canvas == null or canvas.requestPointerLock == null:
		_capture_failed()
		return
	var request = canvas.requestPointerLock()
	if request != null:
		_capture_error = JavaScriptBridge.create_callback(func(_args): _capture_failed())
		request.catch(_capture_error)


func _process(_delta: float) -> void:
	if not _waiting_for_click:
		return
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_waiting_for_click = false
		_capture_deadline = 0
		_capture_error = null
		_finish()
	elif _capture_deadline != 0 and Time.get_ticks_msec() >= _capture_deadline:
		_capture_failed()


func _capture_failed() -> void:
	_capture_deadline = 0
	_capture_error = null
	_view.show_capture_error()


func _finish() -> void:
	await _reveal()
	if OS.is_debug_build():
		print("[transition] %s paint=%d ms resource=%d ms total=%d ms" % [_path, _first_paint_ms, _resource_ms, Time.get_ticks_msec() - _started_at])


func _reveal() -> void:
	_view.actions.hide()
	var scene := get_tree().current_scene
	if DisplayServer.get_name() != "headless":
		var duration := 0.25 if _mode == Mode.START_MISSION else 0.15
		await create_tween().tween_property(_view.surface, "modulate:a", 0.0, duration).finished
	if scene != null:
		var flow := GameFlow.find(scene)
		if flow != null:
			if not OS.has_feature("web"):
				Input.mouse_mode = flow.applied_mouse_mode
			if DisplayServer.get_name() != "headless" and not DisplayServer.window_is_focused():
				flow.pause()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			if scene is MainMenu:
				scene.play_button.grab_focus()
	get_tree().paused = is_instance_valid(scene) and GameFlow.find(scene) != null and GameFlow.find(scene).state == GameStateMachine.State.PAUSED
	_view.queue_free()
	_view = null
	busy = false
	_loading = false


func _failed(error: Error) -> void:
	_loading = false
	push_warning("Scene transition failed for %s (%s)" % [_path, error_string(error)])
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_view.show_action(false)


func _return_after_error() -> void:
	_waiting_for_click = false
	get_tree().remove_meta(&"isg_catch_recovery")
	_path = MENU
	_mode = Mode.RETURN_MENU
	_started_at = Time.get_ticks_msec()
	_run()
