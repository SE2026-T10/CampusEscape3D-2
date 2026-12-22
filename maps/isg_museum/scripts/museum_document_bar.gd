extends CanvasLayer

const LABELS := ["Vé", "Kế hoạch", "Nhiệm vụ", "Bản đồ"]
const KEYS := [KEY_V, KEY_J, KEY_K, KEY_M]
const KEYCAPS := ["V", "J", "K", "M"]

var sheets: CanvasLayer
var row: HBoxContainer
var buttons: Array[Button] = []


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	row = HBoxContainer.new()
	add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	row.offset_left = -312
	row.offset_right = -16
	row.offset_top = 12
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index in LABELS.size():
		var button := Button.new()
		button.custom_minimum_size = Vector2(68, 76)
		button.add_theme_font_size_override("font_size", 13)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_toggle.bind(index))
		button.draw.connect(_draw_symbol.bind(button, index))
		row.add_child(button)
		buttons.append(button)
	_process(0)


func _draw_symbol(button: Button, index: int) -> void:
	var x := button.size.x / 2.0
	var ink := Color("#634732")
	var outline := Rect2(x - 12, 7, 24, 14)
	if index == 2:
		outline = Rect2(x - 8, 5, 16, 18)
	button.draw_rect(outline, ink, false, 1.5)
	match index:
		0:
			button.draw_line(Vector2(x + 4, 8), Vector2(x + 4, 20), ink, 1.5)
		1, 2:
			for y in [11, 16]:
				button.draw_line(Vector2(x - 5, y), Vector2(x + 5, y), ink, 1.5)
		3:
			for offset in [-4, 4]:
				button.draw_line(Vector2(x + offset, 7), Vector2(x + offset, 21), ink, 1.5)
	if button.get_meta("paper_state", -1) == 0:
		var corner := Vector2(button.size.x - 17, 7)
		button.draw_arc(corner + Vector2(5, 4), 4.0, PI, TAU, 8, ink, 1.5, true)
		button.draw_rect(Rect2(corner + Vector2(0, 4), Vector2(10, 8)), ink)
	var cap := Rect2(x - 10, button.size.y - 20, 20, 17)
	button.draw_rect(cap, Color("#292725"))
	button.draw_string(button.get_theme_default_font(), cap.position + Vector2(0, 13),
		KEYCAPS[index], HORIZONTAL_ALIGNMENT_CENTER, cap.size.x, 12, Color("#fff7e2"))
	if button.get_meta("complete", false):
		var mark := Vector2(button.size.x - 17, 10)
		var green := Color("#42613b")
		button.draw_line(mark, mark + Vector2(4, 4), green, 2)
		button.draw_line(mark + Vector2(4, 4), mark + Vector2(10, -3), green, 2)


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
	var flow := GameFlow.find(self)
	var player = _player()
	if not flow or not player or flow.state != GameStateMachine.State.PLAYING or flow.is_leaving():
		return false
	return not player.keypad_active and (not player.modal_active or _active(service) >= 0)


func _process(_delta: float) -> void:
	var service = _service()
	row.visible = _can_use(service)
	if not row.visible:
		return
	var active := _active(service)
	var contract = sheets._contract()
	var report: Dictionary = contract.report()
	for index in buttons.size():
		var button := buttons[index]
		var available := _available(index, service)
		var status := ""
		if index == 2 and available:
			status = "%d/%d" % [report.required.size() - report.missing.size(), report.required.size()]
		var complete: bool = (index == 0 and contract.has_ticket) or (index == 2 and available and report.missing.is_empty())
		var caption := "\n%s\n%s\n " % [tr(LABELS[index]), status]
		if button.text != caption:
			if not button.text.is_empty() and not status.is_empty():
				button.pivot_offset = button.size / 2.0
				button.scale = Vector2(1.08, 1.08)
				create_tween().tween_property(button, "scale", Vector2.ONE, 0.3)
			button.text = caption
		if button.get_meta("complete", false) != complete:
			button.set_meta("complete", complete)
			button.queue_redraw()
		button.tooltip_text = tr(LABELS[index]) if available else tr(_unlock_hint(index))
		button.mouse_filter = Control.MOUSE_FILTER_STOP if active >= 0 else Control.MOUSE_FILTER_IGNORE
		var state := 2 if active == index else int(available)
		if button.get_meta("paper_state", -1) != state:
			button.set_meta("paper_state", state)
			button.queue_redraw()
			var paper := StyleBoxFlat.new()
			paper.bg_color = Color("#f1e6c8") if available else Color("#acaa9e")
			paper.border_color = Color("#be863f") if active == index else Color("#79664e")
			paper.set_border_width_all(2)
			paper.set_corner_radius_all(4)
			paper.shadow_size = 3
			paper.shadow_offset = Vector2(1, 2)
			for style in ["normal", "hover", "pressed"]:
				button.add_theme_stylebox_override(style, paper)
			for color in ["font_color", "font_hover_color", "font_pressed_color"]:
				button.add_theme_color_override(color, Color("#33281e"))


func _unlock_hint(index: int) -> String:
	return "Đọc bản đồ trên tường để mở khóa." if index == 3 else "Gặp đồng đội để nhận nhiệm vụ."


func _toggle(index: int) -> void:
	var service = _service()
	if not _can_use(service):
		return
	if not _available(index, service):
		sheets.get_parent().get_node("ObjectiveHud").show_message(tr(_unlock_hint(index)), Color("#ffdc99"))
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
