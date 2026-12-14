class_name StartingDoor
extends Interactable

signal escaped

@export var hinge_path: NodePath
@export_range(0.1, 5.0, 0.1) var open_duration := 1.4
@export_range(45.0, 150.0, 1.0) var open_angle_degrees := 105.0
@export var escape_objective_id: StringName = ObjectiveManager.ESCAPE
@export var escape_prompt := "Escape"
@export var exterior_min_x := -0.4
@export var exterior_max_distance := 7.2
@export var exterior_half_width := 9.2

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
	_connect_objectives.call_deferred()


func _physics_process(_delta: float) -> void:
	_sync_escape_availability()


func _connect_objectives() -> void:
	var objectives := ObjectiveManager.find(self)
	if objectives != null and not objectives.objective_changed.is_connected(_on_objective_changed):
		objectives.objective_changed.connect(_on_objective_changed)
	_sync_escape_availability()


func _on_objective_changed(_id: StringName, _state: ObjectiveManager.State) -> void:
	_sync_escape_availability()


func _sync_escape_availability(by: Node = null) -> void:
	if is_opening:
		enabled = false
		return
	if not is_open:
		enabled = true
		return
	var flow := GameFlow.find(self)
	var actor := by if by != null else (get_tree().get_first_node_in_group("player") if is_inside_tree() else null)
	enabled = flow != null and flow.state == GameStateMachine.State.PLAYING \
		and _is_escape_active() and is_player_outside(actor)


func _is_escape_active() -> bool:
	var objectives := ObjectiveManager.find(self)
	return objectives != null and objectives.get_state(escape_objective_id) == ObjectiveManager.State.ACTIVE


## True when `by` stands outside the museum on the exterior landing side of StartingDoor.
func is_player_outside(by: Node) -> bool:
	var actor := by as Node3D
	if actor == null or not is_inside_tree():
		return false
	var local_pos := global_transform.affine_inverse() * actor.global_position
	return local_pos.x <= exterior_min_x \
		and local_pos.x >= -exterior_max_distance \
		and absf(local_pos.z) <= exterior_half_width \
		and local_pos.y >= -1.0 \
		and local_pos.y <= 3.5


func get_prompt(by: Node) -> String:
	if not is_open:
		return prompt
	if _is_escape_active() and is_player_outside(by):
		return escape_prompt
	return ""


func can_interact(by: Node) -> bool:
	_sync_escape_availability(by)
	var flow := GameFlow.find(self)
	if not super(by) or is_opening or flow == null:
		return false
	if not is_open:
		return flow.state == GameStateMachine.State.PREPARATION
	return flow.state == GameStateMachine.State.PLAYING \
		and _is_escape_active() \
		and is_player_outside(by)


func _on_interact(by: Node) -> bool:
	var flow := GameFlow.find(self)
	if flow == null:
		return false
	if not is_open:
		if flow.state != GameStateMachine.State.PREPARATION or is_opening:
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
	if flow.state != GameStateMachine.State.PLAYING or not _is_escape_active() or not is_player_outside(by):
		return false
	var objectives := ObjectiveManager.find(self)
	if objectives == null or not objectives.complete(escape_objective_id):
		return false
	enabled = false
	var director := StealthDirector.find(self)
	if director:
		director.finish_level()
	escaped.emit()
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
	_sync_escape_availability()
