class_name MuseumStatue
extends Interactable

const OBJECTIVE_ID: StringName = &"take_terpsichore"

@export var staff_door_path: NodePath

@onready var _staff_door: AccessDoor = get_node(staff_door_path) as AccessDoor
@onready var _pickup_sign: Label3D = get_node("PickupSign") as Label3D
var _objectives: ObjectiveManager


func _ready() -> void:
	super()
	prompt = "Take the Terpsichore statue"
	_objectives = ObjectiveManager.find(self)
	if _objectives:
		_objectives.objective_changed.connect(_on_objective_changed)
	_staff_door.opened.connect(_refresh_state)
	_refresh_state()


func can_interact(by: Node) -> bool:
	return super(by) and _staff_door.is_open and _objectives != null \
		and _objectives.get_state(OBJECTIVE_ID) == ObjectiveManager.State.ACTIVE


func get_prompt(_by: Node) -> String:
	if not _staff_door.is_open:
		return "Staff Only / Archive is locked"
	if _objectives == null or _objectives.get_state(OBJECTIVE_ID) != ObjectiveManager.State.ACTIVE:
		return "Terpsichore statue"
	return prompt


func _on_interact(_by: Node) -> bool:
	if _objectives == null or not _objectives.complete(OBJECTIVE_ID):
		return false
	visible = false
	enabled = false
	return true


func _on_objective_changed(id: StringName, _state: ObjectiveManager.State) -> void:
	if id == OBJECTIVE_ID:
		_refresh_state()


func _refresh_state() -> void:
	var collected := _objectives != null and _objectives.is_completed(OBJECTIVE_ID)
	visible = not collected
	enabled = not collected
	_pickup_sign.visible = _staff_door.is_open \
		and _objectives != null \
		and _objectives.get_state(OBJECTIVE_ID) == ObjectiveManager.State.ACTIVE
