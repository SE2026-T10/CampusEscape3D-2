class_name StartingDoor
extends Interactable

@export var hinge_path: NodePath
@export_range(0.1, 5.0, 0.1) var open_duration := 1.4
@export_range(45.0, 150.0, 1.0) var open_angle_degrees := 105.0

var is_opening := false
var is_open := false
var _opening_tween: Tween
var _opening_generation := 0
var _closed_hinge_transform: Transform3D
var _closed_panel_layer := 1
var _closed_panel_mask := 1
var _closed_collision_disabled := false

@onready var _hinge: Node3D = get_node(hinge_path)
@onready var _panel: StaticBody3D = get_node("Hinge/DoorLeaf/DoorPanel")
@onready var _panel_collision: CollisionShape3D = get_node("Hinge/DoorLeaf/DoorPanel/CollisionShape3D")


func _ready() -> void:
	super()
	prompt = "Open Door"
	available_during_preparation = true
	_closed_hinge_transform = _hinge.transform
	_closed_panel_layer = _panel.collision_layer
	_closed_panel_mask = _panel.collision_mask
	_closed_collision_disabled = _panel_collision.disabled


func can_interact(by: Node) -> bool:
	var flow := GameFlow.find(self)
	return super(by) and not is_opening and not is_open \
		and flow != null and flow.state == GameStateMachine.State.PREPARATION


func _on_interact(_by: Node) -> bool:
	var flow := GameFlow.find(self)
	if flow == null or flow.state != GameStateMachine.State.PREPARATION:
		return false
	is_opening = true
	enabled = false
	var audio := AudioDirector.find(self)
	if audio:
		audio.play_sfx("door_open", -3.0)
	_opening_generation += 1
	_opening_tween = create_tween()
	_opening_tween.tween_property(
		_hinge,
		"rotation:y",
		_hinge.rotation.y + deg_to_rad(open_angle_degrees),
		open_duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_opening_tween.finished.connect(_finish_opening.bind(_opening_generation))
	return true


func reset_to_closed() -> void:
	_opening_generation += 1
	if _opening_tween and _opening_tween.is_running():
		_opening_tween.kill()
	_opening_tween = null
	_hinge.transform = _closed_hinge_transform
	_panel.collision_layer = _closed_panel_layer
	_panel.collision_mask = _closed_panel_mask
	_panel_collision.disabled = _closed_collision_disabled
	is_opening = false
	is_open = false
	enabled = true


func _finish_opening(generation: int) -> void:
	if generation != _opening_generation or not is_opening:
		return
	_opening_tween = null
	is_opening = false
	is_open = true
	var flow := GameFlow.find(self)
	if flow == null or not flow.start_mission():
		push_error("Museum StartingDoor finished opening without a valid preparation GameFlow.")
