extends Control

@export var objective_manager_path: NodePath
@export var player_path: NodePath
@export var waypoint_path: NodePath
@export var objective_id: StringName = ObjectiveManager.REACH_RESTRICTED
@export var target_label := "RESTRICTED ARCHIVE"

@onready var _objectives: ObjectiveManager = get_node(objective_manager_path)
@onready var _player: FirstPersonPlayer = get_node(player_path)
@onready var _waypoint: Node3D = get_node(waypoint_path)

var _arrow: Label
var _distance: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_indicator()
	_objectives.objective_changed.connect(_on_objective_changed)
	_refresh_visibility()


func _process(_delta: float) -> void:
	if not visible:
		return
	var direction := _waypoint.global_position - _player.camera.global_position
	direction.y = 0.0
	var local_direction := _player.camera.global_basis.inverse() * direction
	local_direction.y = 0.0
	if local_direction.length_squared() > 0.001:
		_arrow.rotation = atan2(local_direction.x, -local_direction.z)
	_distance.text = "%d m" % roundi(Vector2(direction.x, direction.z).length())


func _on_objective_changed(_id: StringName, _state: ObjectiveManager.State) -> void:
	_refresh_visibility()


func _refresh_visibility() -> void:
	visible = _objectives.current() == objective_id


func _build_indicator() -> void:
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_left = -176.0
	panel.offset_right = 176.0
	panel.offset_top = 26.0
	panel.offset_bottom = 78.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.045, 0.055, 0.9)
	style.border_color = Color(0.68, 0.49, 0.23, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	_arrow = Label.new()
	_arrow.name = "Direction"
	_arrow.text = "↑"
	_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_arrow.custom_minimum_size = Vector2(34, 0)
	_arrow.add_theme_font_size_override("font_size", 25)
	_arrow.add_theme_color_override("font_color", Color(0.94, 0.78, 0.42))
	row.add_child(_arrow)

	var title := Label.new()
	title.name = "Title"
	title.text = target_label
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 14)
	row.add_child(title)

	_distance = Label.new()
	_distance.name = "Distance"
	_distance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_distance.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_distance.custom_minimum_size = Vector2(48, 0)
	_distance.add_theme_font_size_override("font_size", 14)
	_distance.add_theme_color_override("font_color", Color(0.82, 0.84, 0.86))
	row.add_child(_distance)
