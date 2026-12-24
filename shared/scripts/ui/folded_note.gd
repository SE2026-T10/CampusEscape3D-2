class_name FoldedNote
extends Control

## The compact side of the mission note. K unfolds the complete checklist.

const SIZE := Vector2(322, 86)

var progress := ""
var title := ""


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pivot_offset = SIZE * 0.5


func show_mission(count: String, current: String) -> void:
	if progress == count and title == current:
		return
	progress = count
	title = current
	queue_redraw()


func _draw() -> void:
	var r := Rect2(0, 7, SIZE.x, SIZE.y - 7)
	draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.4))
	var ear := 14.0
	var outline := PackedVector2Array([r.position, r.position + Vector2(r.size.x - ear, 0), r.position + Vector2(r.size.x, ear), r.end, r.position + Vector2(0, r.size.y)])
	draw_colored_polygon(outline, PaperNote.PAPER)
	draw_line(Vector2(0, 43), Vector2(SIZE.x, 43), PaperNote.RULE, 1.0)
	draw_line(Vector2(12, 7), Vector2(12, SIZE.y), PaperNote.INK_RED.lightened(0.5), 1.0)
	# The dog-ear: the corner folded down.
	draw_colored_polygon(PackedVector2Array([r.position + Vector2(r.size.x - ear, 0), r.position + Vector2(r.size.x - ear, ear), r.position + Vector2(r.size.x, ear)]), Color(0.84, 0.79, 0.64))
	# Tape, and the writing.
	draw_rect(Rect2(126, 0, 70, 14), PaperNote.TAPE)
	draw_string(PaperNote.FONT_BOLD, Vector2(24, 33), "NHIỆM VỤ  " + progress, HORIZONTAL_ALIGNMENT_LEFT, 176, 16, PaperNote.INK_RED)
	var width := SIZE.x - 36.0
	var font_size := 20
	while font_size > 14 and PaperNote.FONT_BOLD.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		font_size -= 1
	draw_string(PaperNote.FONT_BOLD, Vector2(24, 71), title, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, PaperNote.INK)
	# The key cap.
	var cap := Rect2(216, 15, 22, 22)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.12, 0.92)
	style.border_color = Color(1, 1, 1, 0.7)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	draw_style_box(style, cap)
	draw_string(get_theme_default_font(), cap.position + Vector2(0, 16), "K", HORIZONTAL_ALIGNMENT_CENTER, cap.size.x, 14, Color.WHITE)
	draw_string(get_theme_default_font(), Vector2(245, 31), "Chi tiết", HORIZONTAL_ALIGNMENT_LEFT, 65, 14, PaperNote.INK)
