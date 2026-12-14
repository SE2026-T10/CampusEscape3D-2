class_name GroceryListPanel
extends PanelContainer

## The mission as a shopping list on till paper: the step and how many are done, what to do now,
## the things to steal with a tick box each, the safe's three steps (in rounds that use it) and
## whether the store is watching. Drawn by hand; show_list() gives it what to show.

const WIDTH := 300.0
const PAD := 16.0
const PAPER := Color(0.985, 0.97, 0.925)
const INK := Color(0.16, 0.18, 0.2)
const SOFT := Color(0.43, 0.45, 0.46)
const LINE := Color(0.16, 0.18, 0.2, 0.22)
const GREEN := Color(0.12, 0.45, 0.29)
const RED := Color(0.78, 0.17, 0.14)
const AMBER := Color(0.86, 0.58, 0.08)
const HEADER := 34.0
const FOOTER := 30.0

var _data := {}


func _ready() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, HEADER)


## `data`: step, steps (ints), title, hint (Strings), targets ([{name, colour, taken, safe}]),
## safe ([[label, done]], empty without the safe), watched (bool). Redraws only on a change.
func show_list(data: Dictionary) -> void:
	if data == _data:
		return
	_data = data.duplicate(true)
	var height := _layout(false)
	custom_minimum_size = Vector2(WIDTH, height)
	size = custom_minimum_size
	queue_redraw()


func _draw() -> void:
	if _data.is_empty():
		return
	# The paper: a shadow, then the sheet with its torn (zigzag) lower edge.
	var sheet := PackedVector2Array([Vector2(0, 0), Vector2(WIDTH, 0), Vector2(WIDTH, size.y)])
	var teeth := 30
	for i in range(1, teeth):
		sheet.append(Vector2(WIDTH * (1.0 - float(i) / teeth), size.y + (6.0 if i % 2 else 0.0)))
	sheet.append(Vector2(0, size.y))
	draw_set_transform(Vector2(3, 5))
	draw_colored_polygon(sheet, Color(0, 0, 0, 0.28))
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(sheet, PAPER)
	_layout(true)


## Lays the list out from the top; draws it when `paint`. Returns its height.
func _layout(paint: bool) -> float:
	var font := get_theme_default_font()
	var inner := WIDTH - PAD * 2.0
	if paint:
		draw_rect(Rect2(0, 0, WIDTH, HEADER), GREEN)
		_write(font, Vector2(PAD, 23), "SHOPPING LIST", 15, Color.WHITE)
		for i in int(_data.steps):   # one dot per step
			var at := Vector2(WIDTH - PAD - 5.0 - (_data.steps - 1 - i) * 17.0, HEADER / 2.0)
			if i < _data.step:
				draw_circle(at, 5.0, Color.WHITE)
			elif i == _data.step:
				draw_circle(at, 5.5, Color(1.0, 0.84, 0.3))
			else:
				draw_arc(at, 4.5, 0.0, TAU, 16, Color(1, 1, 1, 0.55), 1.5, true)
	var y := HEADER + 12.0
	y = _paragraph(font, y, _data.title, 20, INK, inner, paint)
	if _data.hint != "":
		y = _paragraph(font, y + 2.0, _data.hint, 13, SOFT, inner, paint)
	if not _data.targets.is_empty():
		y += 10.0
		if paint:
			_dashes(y)
		y += 8.0
		for t in _data.targets:
			if paint:
				_target(font, y, t, inner)
			y += 27.0
	if not _data.safe.is_empty():
		y += 4.0
		if paint:
			_safe(font, y, inner)
		y += 27.0
	y += 8.0
	if paint:
		_dashes(y)
		var colour: Color = RED if _data.watched else GREEN
		draw_circle(Vector2(PAD + 6, y + 16), 5.0, colour)
		_write(font, Vector2(PAD + 18, y + 21), "Staff and cameras are watching" if _data.watched else "Nobody suspects you yet", 13, colour)
	return y + FOOTER


func _target(font: Font, y: float, t: Dictionary, inner: float) -> void:
	var box := Rect2(PAD, y + 3, 17, 17)
	draw_rect(box, GREEN if t.taken else Color.WHITE)
	draw_rect(box, GREEN if t.taken else INK, false, 1.5)
	if t.taken:
		draw_polyline(PackedVector2Array([box.position + Vector2(3.5, 8.5), box.position + Vector2(7, 12.5), box.position + Vector2(13.5, 4.5)]), Color.WHITE, 2.5, true)
	draw_rect(Rect2(PAD + 25, y + 5, 7, 13), t.colour)
	draw_rect(Rect2(PAD + 25, y + 5, 7, 13), Color(INK, 0.5), false, 1.0)
	var room := inner - 39.0 - (46.0 if t.safe else 0.0)
	var font_size := 15
	while font_size > 11 and font.get_string_size(t.name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 1
	_write(font, Vector2(PAD + 39, y + 17), t.name, font_size, SOFT if t.taken else INK)
	if t.taken:
		var w := font.get_string_size(t.name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_line(Vector2(PAD + 37, y + 12), Vector2(PAD + 41 + w, y + 12), SOFT, 1.5)
	elif t.safe:
		var tag := Rect2(WIDTH - PAD - 40, y + 3, 40, 17)
		draw_rect(tag, AMBER)
		draw_string(font, tag.position + Vector2(0, 13), "SAFE", HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 11, Color.WHITE)


## The safe's steps in a row of chips, filled once done.
func _safe(font: Font, y: float, inner: float) -> void:
	var w := (inner - 12.0) / 3.0
	for i in _data.safe.size():
		var chip := Rect2(PAD + i * (w + 6.0), y, w, 21)
		var done: bool = _data.safe[i][1]
		draw_rect(chip, Color(GREEN, 0.16) if done else Color(AMBER, 0.12))
		draw_rect(chip, GREEN if done else AMBER, false, 1.0)
		draw_string(font, chip.position + Vector2(0, 15), _data.safe[i][0], HORIZONTAL_ALIGNMENT_CENTER, w, 12, GREEN if done else INK)


func _paragraph(font: Font, y: float, text: String, font_size: int, colour: Color, width: float, paint: bool) -> float:
	if paint:
		draw_multiline_string(font, Vector2(PAD, y + font.get_ascent(font_size)), text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, -1, colour)
	return y + font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size).y


func _write(font: Font, at: Vector2, text: String, font_size: int, colour: Color) -> void:
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)


func _dashes(y: float) -> void:
	draw_dashed_line(Vector2(PAD, y), Vector2(WIDTH - PAD, y), LINE, 1.5, 5.0)
