extends CanvasLayer

const LABELS := ["Vé", "Kế hoạch", "Nhiệm vụ", "Bản đồ"]
const KEYS := [KEY_V, KEY_J, KEY_K, KEY_M]
const KEYCAPS := ["V", "J", "K", "M"]

var sheets: CanvasLayer
var row: HBoxContainer
var buttons: Array[Button] = []
@onready var _hint := Label.new()
var _hint_left := 0.0
var _progress := ""
var _complete := false
var _active_index := -1
var _map_saved := false
var _dirty := true


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	var strip := PanelContainer.new()
	add_child(strip)
	strip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	strip.offset_left = -256
	strip.offset_right = -16
	strip.offset_top = 14
	strip.offset_bottom = 54
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#161f29ed")
	style.set_corner_radius_all(8)
	style.set_border_width_all(1)
	style.border_color = Color("#ded1ac45")
	strip.add_theme_stylebox_override("panel", style)
	row = HBoxContainer.new()
	strip.add_child(row)
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index in LABELS.size():
		var button := Button.new()
		button.custom_minimum_size.x = 78 if index == 2 else 53
		button.focus_mode = Control.FOCUS_NONE
		button.flat = true
		button.pressed.connect(_toggle.bind(index))
		button.draw.connect(_draw_symbol.bind(button, index))
		row.add_child(button)
		buttons.append(button)
	_hint.name = "UnlockHint"
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_stylebox_override("normal", style)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.hide()
	add_child(_hint)
	_hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_hint.offset_left = -322
	_hint.offset_right = -16
	_hint.offset_top = 58
	_hint.offset_bottom = 94
	sheets._contract().changed.connect(_refresh_progress)
	_refresh_progress()
	_process(0)


func _draw_symbol(button: Button, index: int) -> void:
	var state := int(button.get_meta("paper_state", 0))
	var ink := Color("#f0ca81") if state == 2 else Color("#f4e8d1")
	if state == 0:
		ink.a = 0.46
	if index:
		button.draw_line(Vector2(0, 11), Vector2(0, 27), Color("#ffffff30"))
	if state == 2:
		button.draw_rect(Rect2(5, 35, button.size.x - 10, 2), ink)
	var font := button.get_theme_default_font()
	var x := button.size.x - 21
	button.draw_rect(Rect2(x, 10, 16, 18), Color("#ffffff19"))
	button.draw_string(font, Vector2(x, 24), KEYCAPS[index], HORIZONTAL_ALIGNMENT_CENTER, 16, 12, ink)
	var paths := [
		[7,12,26,12,26,17,24,19,26,21,26,26,7,26,7,21,9,19,7,17,7,12],
		[10,25,23,25,26,22,23,19,11,19,8,16,11,13,21,13],
		[12,11,9,11,9,28,24,28,24,11,21,11,21,14,12,14,12,10,21,10],
		[7,13,14,10,20,13,27,10,27,25,20,28,14,25,7,28,7,13]
	]
	var points := PackedVector2Array()
	for i in range(0, paths[index].size(), 2):
		points.append(Vector2(paths[index][i], paths[index][i+1]))
	button.draw_polyline(points, ink, 1.5, true)
	match index:
		0: button.draw_dashed_line(Vector2(19,12), Vector2(19,26), ink, 1.5, 3)
		1:
			button.draw_circle(Vector2(10,25), 2.5, ink)
			button.draw_polyline(PackedVector2Array([Vector2(19,10), Vector2(23,13), Vector2(19,16)]), ink, 1.6, true)
		2:
			button.draw_polyline(PackedVector2Array([Vector2(13,20), Vector2(16,23), Vector2(21,17)]), ink, 1.5, true)
			var color := Color("#94e3bb") if button.get_meta("complete", false) else Color("#f0ca81")
			button.draw_string(font, Vector2(28,24), button.get_meta("progress", ""), HORIZONTAL_ALIGNMENT_CENTER, 26, 13, color)
		3:
			button.draw_line(Vector2(14,10), Vector2(14,25), ink, 1.5)
			button.draw_line(Vector2(20,13), Vector2(20,28), ink, 1.5)
	if state == 0:
		button.draw_arc(Vector2(8,9), 3, PI, TAU, 10, Color.WHITE, 1.5)
		button.draw_rect(Rect2(4,9,8,6), Color.WHITE)
	elif button.get_meta("complete", false):
		button.draw_circle(Vector2(8,8), 6, Color("#94e3bb"))
		button.draw_polyline(PackedVector2Array([Vector2(5,8), Vector2(7,10), Vector2(11,6)]), Color("#173324"), 1.5, true)


func _service():
	return get_tree().get_first_node_in_group("museum_service_ui")


func _player():
	return get_tree().get_first_node_in_group("player")


func _active(service) -> int:
	if sheets.visible and sheets.panel.visible and not sheets._is_result:
		return 2 if sheets.page == 0 else 1
	if service and service.visible:
		if service.mode == "ticket":
			return 0
		if service.mode == "map":
			return 3
	return -1


func _available(index: int, service) -> bool:
	return bool(service and service.saved_map) if index == 3 else bool(sheets._contract().accepted)


func _can_use(service) -> bool:
	if get_tree().paused or get_node("/root/SceneTransition").busy:
		return false
	if not is_instance_valid(sheets) or not sheets.is_inside_tree():
		return false
	var flow := GameFlow.find(self)
	var player = _player()
	if not flow or not player or flow.state != GameStateMachine.State.PLAYING or flow.is_leaving():
		return false
	return not player.keypad_active and (not player.modal_active or _active(service) >= 0)


func _refresh_progress() -> void:
	var report: Dictionary = sheets._contract().report()
	var total: int = report.required.size()
	_progress = "%d/%d" % [total - report.missing.size(), total] if total else ""
	_complete = total > 0 and report.missing.is_empty()
	_dirty = true


func _process(delta: float) -> void:
	var service = _service()
	visible = _can_use(service)
	if not visible:
		_hint.hide()
		return
	var active := _active(service)
	if _hint.visible:
		_hint_left -= delta
		if _hint_left <= 0.0 or active != _active_index:
			_hint.hide()
	var saved: bool = service != null and service.saved_map
	if not _dirty and active == _active_index and saved == _map_saved:
		return
	_active_index = active
	_map_saved = saved
	_dirty = false
	var contract = sheets._contract()
	for index in buttons.size():
		var button := buttons[index]
		var available := _available(index, service)
		var status := _progress if index == 2 else ""
		var complete: bool = (index == 0 and contract.has_ticket) or (index == 2 and _complete)
		var state := 2 if active == index else int(available)
		button.mouse_filter = Control.MOUSE_FILTER_STOP if active >= 0 else Control.MOUSE_FILTER_IGNORE
		if button.get_meta("paper_state", -1) == state and button.get_meta("progress", "") == status and button.get_meta("complete", false) == complete:
			continue
		button.tooltip_text = tr(LABELS[index]) if available else tr(_unlock_hint(index))
		button.set_meta("complete", complete)
		button.set_meta("progress", status)
		button.set_meta("paper_state", state)
		button.queue_redraw()


func _unlock_hint(index: int) -> String:
	return "Đọc bản đồ trên tường để mở khóa." if index == 3 else "Gặp đồng đội để nhận nhiệm vụ."


func _toggle(index: int) -> void:
	var service = _service()
	if not _can_use(service):
		return
	if not _available(index, service):
		_hint.text = tr(_unlock_hint(index))
		_hint_left = 2.5
		_hint.show()
		return
	var active := _active(service)
	if active in [1, 2]:
		sheets.close_sheet()
	elif active >= 0:
		service.close_panel()
	if active == index:
		return
	match index:
		0: service.open_ticket(_player())
		1: sheets.open_contract(1)
		2: sheets.open_contract()
		3: service.open_map(null, _player())


func _input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode else event.keycode
	var index := KEYS.find(key)
	if index >= 0 and _can_use(_service()):
		_toggle(index)
		get_viewport().set_input_as_handled()
