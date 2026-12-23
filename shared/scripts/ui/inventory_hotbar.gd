extends Control

const SLOT_WIDTH := 184.0
const SLOT_HEIGHT := 44.0
const GAP := 8.0

var slots: Array[Label] = []
var selected := 0
var inline_preview := false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	if not inline_preview:
		set_anchors_preset(PRESET_CENTER_BOTTOM)
	if inline_preview:
		resized.connect(_layout)
	else:
		get_viewport().size_changed.connect(_layout)
	_layout()


func show_items(items: Array[String], active: int) -> void:
	while slots.size() < items.size():
		var label := Label.new()
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		add_child(label)
		slots.append(label)
	for i in items.size():
		slots[i].text = items[i]
	selected = active
	_layout()


func _layout() -> void:
	if slots.is_empty():
		return
	var gaps := GAP * (slots.size() - 1)
	var available := size.x - gaps if inline_preview else get_viewport_rect().size.x - gaps - 480.0
	var width := maxf(60.0, available / slots.size()) if inline_preview else clampf(available / slots.size(), 60.0, SLOT_WIDTH)
	var total_width := width * slots.size() + gaps
	if not inline_preview:
		offset_left = -total_width / 2.0
		offset_right = total_width / 2.0
		offset_top = -20.0 - SLOT_HEIGHT
		offset_bottom = -20.0
	var font := ThemeDB.fallback_font
	for i in slots.size():
		var label := slots[i]
		label.position = Vector2(i * (width + GAP) + 16.0, 17.0)
		var font_size := 15
		while font_size > 11 and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width - 22.0:
			font_size -= 1
		label.add_theme_font_size_override("font_size", font_size)
		label.size = Vector2(width - 22.0, 22.0)
		label.modulate = Color(1, 1, 1, 0.5) if label.text == "—" else Color.WHITE
	queue_redraw()


func _draw() -> void:
	if slots.is_empty():
		return
	var width := (size.x - GAP * (slots.size() - 1)) / slots.size()
	for i in slots.size():
		var rect := Rect2(i * (width + GAP), 0, width, SLOT_HEIGHT)
		var active := selected == i
		draw_rect(rect, Color(0.03, 0.04, 0.06, 0.72 if active else 0.55))
		draw_rect(rect, Color(1, 0.82, 0.3) if active else Color(1, 1, 1, 0.25), false, 2.0 if active else 1.0)
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(5, 12), str(i + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.65))
