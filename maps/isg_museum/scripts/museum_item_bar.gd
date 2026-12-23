extends Control

var player
var slots: Array[Label] = []
var _styles: Array[StyleBoxFlat] = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_CENTER_BOTTOM)
	offset_left = -188
	offset_right = 188
	offset_top = -64
	offset_bottom = -18
	for i in 2:
		var box := Panel.new()
		box.mouse_filter = MOUSE_FILTER_IGNORE
		box.position.x = i * 191
		box.size = Vector2(185, 46)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#101820aa")
		style.set_border_width_all(2)
		style.border_color = Color("#ffffff33")
		box.add_theme_stylebox_override("panel", style)
		_styles.append(style)
		add_child(box)
		var number := Label.new()
		number.text = str(i + 1)
		number.position = Vector2(6, 2)
		number.add_theme_font_size_override("font_size", 12)
		box.add_child(number)
		var item := Label.new()
		item.position = Vector2(28, 0)
		item.size = Vector2(155, 46)
		item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		item.add_theme_font_size_override("font_size", 16)
		box.add_child(item)
		slots.append(item)
	player.tools_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	for i in slots.size():
		var item := slots[i]
		var tool: int = player.tool_slots[i] if i < player.tool_slots.size() else player.Tool.NONE
		var used: bool = tool != player.Tool.NONE and player.tool_used(tool)
		var active: bool = tool != player.Tool.NONE and player.selected_tool == tool
		_styles[i].border_color = Color("#ffdc72") if active else Color("#ffffff33")
		if tool == player.Tool.NONE:
			item.text = "—"
		elif tool == player.Tool.KEY:
			item.text = "Đã mở khóa" if used else "Chìa khóa B"
		else:
			item.text = "Đã buộc dây" if used else "Dây thoát hiểm"
		item.modulate = Color("#a6dfb7") if used else Color.WHITE
