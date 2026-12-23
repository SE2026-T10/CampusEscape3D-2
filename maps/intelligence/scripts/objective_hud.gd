extends ObjectiveHud

const Minimap := preload("res://maps/intelligence/scripts/minimap.gd")
const INSET := 18.0
const MAP_WIDTH := 224.0
const COLUMN_WIDTH := 348.0

var minimap: Minimap
var _column: VBoxContainer
var _mission: K17MissionController


func _ready() -> void:
	super()
	_mission = get_parent().get_node("Gameplay/Mission")
	_column = VBoxContainer.new()
	_column.name = "MissionColumn"
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_theme_constant_override("separation", 0)
	add_child(_column)
	_column.position = Vector2(INSET, INSET)
	for panel: PanelContainer in [_panel, _status_panel]:
		panel.custom_minimum_size = Vector2.ZERO
		panel.reparent(_column, false)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(MenuStyle.PANEL, .9)
		style.set_content_margin_all(12)
		style.content_margin_top = 8
		style.content_margin_bottom = 8
		style.border_color = MenuStyle.ACCENT if panel == _panel else Color("435564")
		style.border_width_top = 2 if panel == _panel else 1
		panel.add_theme_stylebox_override("panel", style)
	_status_text.custom_minimum_size = Vector2.ZERO
	_status_text.add_theme_constant_override("outline_size", 0)
	_list.hide()
	for child in _list.get_parent().get_children():
		if child is HSeparator: child.hide()
	_current.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_current.add_theme_font_size_override("font_size", 19)
	for label in [_header, _current, _hint]:
		label.add_theme_constant_override("outline_size", 0)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_message.add_theme_font_size_override("font_size", 18)
	minimap = Minimap.new()
	minimap.name = "Minimap"
	add_child(minimap)
	get_viewport().size_changed.connect(_layout_mission)
	_layout_mission()


func _layout_mission() -> void:
	var view := get_viewport().get_visible_rect().size
	# Keep a gap beside the shared detection meter even at 125% HUD scale.
	var available := (view.x - 210.0) * .5 - INSET - 12.0
	_column.size = Vector2(minf(COLUMN_WIDTH, available), 0)
	minimap.position = Vector2(view.x - MAP_WIDTH - INSET, INSET)
	minimap.size = Vector2(MAP_WIDTH, minf(244, view.y * .5 - INSET))
	var width := minf(560, view.x - 2 * INSET)
	var top := maxf(view.y - 200, view.y * .5 + 85)
	_message.position = Vector2((view.x - width) * .5, top)
	_message.size = Vector2(width, minf(68, view.y - 104 - top))


func _fit_journal() -> void:
	super()
	# The journal replaces the minimap. Keep the objective and timer in view.
	_journal.position.x = _journal_view_size().x - _journal.size.x - INSET


func _update_panel(objectives: ObjectiveManager) -> void:
	super(objectives)
	var extracting := _mission.has_file
	_hint.visible = not extracting
	var size := 22 if extracting else 14
	var colour := Color("ff927c") if extracting and _mission.time_left <= 30.0 else MenuStyle.ACCENT
	if _header.get_theme_font_size("font_size") != size:
		_header.add_theme_font_size_override("font_size", size)
	if _header.get_theme_color("font_color") != colour:
		_header.add_theme_color_override("font_color", colour)


func get_header_text() -> String:
	if _mission and _mission.has_file:
		var seconds := ceili(_mission.time_left)
		return "RÚT LUI  ·  %02d:%02d" % [seconds / 60, seconds % 60]
	return "K17  ·  " + super()


func _status_bbcode() -> String:
	# Checkpoints already announce themselves on activation and on recovery.
	var lines := _mission.get_status_lines()
	for i in lines.size():
		if lines[i].begins_with("A ·") or lines[i].begins_with("B ·"):
			var route := 0 if lines[i].begins_with("A ·") else 1
			lines[i] = "[color=#%s]%s[/color]" % [_mission.route_colour(route).to_html(false), lines[i]]
		elif lines[i] == _mission.get_active_radio_message():
			lines[i] = "[color=#bfd3e4]%s[/color]" % lines[i]
	return "\n".join(lines)


func get_layout_controls() -> Dictionary:
	var controls := super()
	controls["minimap"] = minimap
	return controls


func get_slot_texts() -> Array[String]:
	var texts := super()
	var inventory := get_inventory()
	for i in texts.size():
		match inventory.get_item(i):
			ItemCatalog.STAFF_CARD: texts[i] = "%d Giấy thông hành" % (i + 1)
			ItemCatalog.BOTTLE: texts[i] = "%d Chai rỗng" % (i + 1)
	return texts
