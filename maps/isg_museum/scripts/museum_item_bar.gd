extends Control

var player
var slots: Array[Label] = []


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


func _process(_delta: float) -> void:
	var flow := GameFlow.find(self)
	visible = is_instance_valid(player) and flow != null and flow.state == GameStateMachine.State.PLAYING \
		and not player.modal_active and not player.keypad_active and not flow.is_leaving()
	if not visible:
		return
	for i in slots.size():
		var item := slots[i]
		var tool: int = player.tool_slots[i] if i < player.tool_slots.size() else player.Tool.NONE
		var used: bool = tool != player.Tool.NONE and player.tool_used(tool)
		var active: bool = player.selected_tool == tool if tool != player.Tool.NONE else i == 0
		var style := item.get_parent().get_theme_stylebox("panel") as StyleBoxFlat
		var border := Color("#ffdc72") if active else Color("#ffffff33")
		if style.border_color != border:
			style.border_color = border
		if tool == player.Tool.NONE:
			item.text = "—"
		elif tool == player.Tool.KEY:
			item.text = "Đã mở khóa" if used else "Chìa khóa B"
		else:
			item.text = "Đã buộc dây" if used else "Dây thoát hiểm"
		item.modulate = Color("#a6dfb7") if used else Color.WHITE
