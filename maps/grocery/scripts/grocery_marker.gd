class_name GroceryMarker
extends Node3D

## A "!" with a name and the distance over something the mission needs. It keeps its size on the
## screen and shows through the shelves, so it is found from anywhere in the store. It is hidden
## with its parent (an item once taken) and while `shown_while` says no.

const GOLD := Color(1.0, 0.82, 0.1)
const BLUE := Color(0.45, 0.82, 1.0)
const PIXEL := 0.0014
## Closer than this (metres) the distance is left out.
const NEAR := 3.0
## Further than this the name only shows while the player looks that way (cosine of the angle), so
## markers far off in the same direction do not cover each other.
const NAMED_WITHIN := 22.0
const LOOKED_AT := 0.985
const CHECK_EVERY := 0.2

var title := ""
var shown_while := Callable()
var _icon: Label3D
var _name: Label3D
var _check_left := 0.0
var _time := 0.0


func _init(text := "", colour := GOLD, at := Vector3(0, 0.5, 0), condition := Callable()) -> void:
	name = "GroceryMarker"
	title = text
	position = at
	shown_while = condition
	_icon = _label(72, colour, 0.0)
	_icon.text = "!"
	_name = _label(26, Color.WHITE.lerp(colour, 0.35), 84.0)
	visible = false


func _label(font_size: int, colour: Color, lift: float) -> Label3D:
	var label := Label3D.new()
	label.font_size = font_size
	label.outline_size = 14
	label.pixel_size = PIXEL
	label.fixed_size = true
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10
	label.outline_render_priority = 9
	label.modulate = colour
	label.outline_modulate = Color(0.08, 0.06, 0.02)
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.offset = Vector2(0, lift)
	add_child(label)
	return label


func _process(delta: float) -> void:
	_time += delta
	_icon.offset.y = 5.0 * sin(_time * 3.0)
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_EVERY
	visible = not shown_while.is_valid() or bool(shown_while.call())
	var camera := get_viewport().get_camera_3d()
	if not visible or camera == null:
		return
	var distance := global_position.distance_to(camera.global_position)
	var looked_at := (-camera.global_basis.z).dot(camera.global_position.direction_to(global_position)) > LOOKED_AT
	var text := "%d m" % roundi(distance)
	if distance < NEAR:
		text = tr(title)
	elif distance < NAMED_WITHIN or looked_at:
		text = "%s\n%s" % [tr(title), text]
	if _name.text != text:
		_name.text = text
