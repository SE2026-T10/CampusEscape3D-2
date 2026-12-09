class_name StartingDoor
extends Interactable

@export var hinge_path: NodePath
@export_range(0.1, 5.0, 0.1) var open_duration := 1.4
@export_range(45.0, 150.0, 1.0) var open_angle_degrees := 105.0

var is_opening := false
var is_open := false

@onready var _hinge: Node3D = get_node(hinge_path)


func _ready() -> void:
	super()
	prompt = "Open Door"
	available_during_preparation = true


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
	var tween := create_tween()
	tween.tween_property(
		_hinge,
		"rotation:y",
		_hinge.rotation.y + deg_to_rad(open_angle_degrees),
		open_duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.finished.connect(_finish_opening)
	return true


func _finish_opening() -> void:
	is_opening = false
	is_open = true
	var flow := GameFlow.find(self)
	if flow == null or not flow.start_mission():
		push_error("Museum StartingDoor finished opening without a valid preparation GameFlow.")
