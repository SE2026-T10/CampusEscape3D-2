extends Control

var player
var _states := [-1, -1]


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_CENTER_BOTTOM)
	offset_left = -68
	offset_right = 68
	offset_top = -66
	offset_bottom = -18


func _process(_delta: float) -> void:
	var flow := GameFlow.find(self)
	visible = is_instance_valid(player) and flow != null and flow.state == GameStateMachine.State.PLAYING \
		and not player.modal_active and not player.keypad_active and not flow.is_leaving()
	if not visible:
		return
	for i in 2:
		var tool := i + 1
		var state := 0
		if player.has_tool(tool):
			state = 3 if player.tool_used(tool) else (2 if player.selected_tool == tool else 1)
		if _states[i] == state:
			continue
		if _states[i] == 0 and state > 0:
			pivot_offset = Vector2(32 + i * 72, 24)
			scale = Vector2(1.09, 1.09)
			create_tween().tween_property(self, "scale", Vector2.ONE, 0.25)
		_states[i] = state
		queue_redraw()


func _draw() -> void:
	for i in 2:
		var state: int = _states[i]
		var x := i * 72
		var gold := Color("#f0ca81")
		var ink := gold if state == 2 else Color("#f8efda")
		var box := StyleBoxFlat.new()
		box.bg_color = Color("#352f26f2") if state == 2 else Color("#161f29ed")
		box.set_corner_radius_all(6)
		box.set_border_width_all(2 if state == 2 else 1)
		box.border_color = gold if state == 2 else Color("#ffffff55")
		draw_style_box(box, Rect2(x, 0, 64, 48))
		draw_string(get_theme_default_font(), Vector2(x+6, 16), str(i+1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)
		if state == 3:
			draw_polyline(PackedVector2Array([Vector2(x+48,10),Vector2(x+51,13),Vector2(x+58,6)]), Color("#94e3bb"), 2, true)
		if state <= 0 or state == 3:
			ink.a = 0.28
		if i == 0:
			draw_arc(Vector2(41,17), 6, 0, TAU, 24, ink, 2, true)
			draw_polyline(PackedVector2Array([Vector2(37,21),Vector2(23,35),Vector2(27,39)]), ink, 2, true)
			draw_line(Vector2(28,30), Vector2(32,34), ink, 2, true)
		else:
			for radius in [4, 8, 12]:
				draw_arc(Vector2(x+31,24), radius, 0, TAU, 32, ink, 1.6, true)
			draw_polyline(PackedVector2Array([Vector2(x+31,12),Vector2(x+42,12),Vector2(x+47,19),Vector2(x+47,32),Vector2(x+51,36)]), ink, 2, true)
