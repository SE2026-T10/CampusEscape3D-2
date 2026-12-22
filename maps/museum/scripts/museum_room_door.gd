class_name MuseumRoomDoor
extends Interactable

@export var door_name := "Gallery doors"
@export var open_angle_degrees := 102.0

const ANIMATION_TIME := 0.65

var is_open := false
var is_animating := false
var _heist_locked := false
var _tween: Tween
var _panels: Array[StaticBody3D] = []

@onready var _left_hinge: Node3D = get_node("LeftHinge")
@onready var _right_hinge: Node3D = get_node("RightHinge")


func _ready() -> void:
	super()
	add_to_group("museum_room_doors")
	add_to_group("checkpoint_state")
	prompt = "Open the %s" % door_name.to_lower()
	_panels = [
		get_node("LeftHinge/LeafBody") as StaticBody3D,
		get_node("RightHinge/LeafBody") as StaticBody3D,
	]
	for guard in get_tree().get_nodes_in_group("guards"):
		_allow_guard_through(guard)
	get_tree().node_added.connect(_on_node_added)
	_connect_objectives.call_deferred()


func _connect_objectives() -> void:
	var objectives := ObjectiveManager.find(self)
	if objectives and not objectives.objective_completed.is_connected(_on_objective_completed):
		objectives.objective_completed.connect(_on_objective_completed)


func can_interact(by: Node) -> bool:
	var flow := GameFlow.find(self)
	return super(by) and not _heist_locked and not is_animating and flow != null \
		and flow.state == GameStateMachine.State.PLAYING


func get_prompt(_by: Node) -> String:
	return "Close the %s" % door_name.to_lower() if is_open \
		else "Open the %s" % door_name.to_lower()


func _on_interact(_by: Node) -> bool:
	set_open(not is_open)
	return true


func set_open(open: bool, animate := true) -> void:
	if is_open == open and not is_animating:
		return
	if _tween and _tween.is_running():
		_tween.kill()
	_tween = null
	is_open = open
	is_animating = animate
	for panel in _panels:
		panel.get_node("CollisionShape3D").set_deferred("disabled", true)
	var left_target := deg_to_rad(open_angle_degrees) if open else 0.0
	var right_target := -left_target
	if animate and is_inside_tree():
		_tween = create_tween().set_parallel(true)
		_tween.tween_property(_left_hinge, "rotation:y", left_target, ANIMATION_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tween.tween_property(_right_hinge, "rotation:y", right_target, ANIMATION_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tween.finished.connect(_finish_transition)
	else:
		_left_hinge.rotation.y = left_target
		_right_hinge.rotation.y = right_target
		_finish_transition()


func reset_closed() -> void:
	_heist_locked = false
	enabled = true
	set_open(false, false)


func _on_objective_completed(id: StringName) -> void:
	if id != ObjectiveManager.TAKE_CARD:
		return
	_heist_locked = true
	enabled = false
	set_open(false, false)


func get_checkpoint_state() -> Dictionary:
	return {"open": is_open}


func restore_checkpoint_state(state: Dictionary) -> void:
	set_open(bool(state.get("open", false)), false)


func _finish_transition() -> void:
	_tween = null
	is_animating = false
	for panel in _panels:
		panel.get_node("CollisionShape3D").set_deferred("disabled", is_open)


func _on_node_added(node: Node) -> void:
	if node is Guard:
		_allow_guard_through.call_deferred(node)


func _allow_guard_through(node: Node) -> void:
	if not is_instance_valid(node) or not node is PhysicsBody3D:
		return
	var guard := node as PhysicsBody3D
	for panel in _panels:
		if is_instance_valid(panel):
			guard.add_collision_exception_with(panel)

