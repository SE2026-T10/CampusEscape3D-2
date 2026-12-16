extends Interactable

var _mission_marker: Label3D
var _contract: Node
var _bob_time := 0.0

func _ready() -> void:
	super()
	_mission_marker = Label3D.new()
	_mission_marker.name = "MissionMarker"
	_mission_marker.text = "!"
	_mission_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mission_marker.modulate = Color("#ffd54a")
	_mission_marker.outline_modulate = Color("#291b10")
	_mission_marker.font_size = 72
	_mission_marker.outline_size = 12
	_mission_marker.pixel_size = 0.004
	_mission_marker.visibility_range_end = 12.0
	_mission_marker.position.y = 1.48
	add_child(_mission_marker)
	_contract = get_tree().get_first_node_in_group("museum_contract")
	if _contract:
		_contract.changed.connect(func():
			if _contract.accepted:
				_mission_marker.hide())
	_mission_marker.hide()

func _physics_process(delta: float) -> void:
	_bob_time += delta
	_mission_marker.position.y = 1.48 + sin(_bob_time * 3.0) * 0.04
	_refresh_mission_marker()

func _refresh_mission_marker() -> void:
	if not $Label.visible or not is_instance_valid(_contract) or _contract.accepted:
		_mission_marker.hide()
		return
	var camera := get_viewport().get_camera_3d()
	if not camera or not camera.is_position_in_frustum(_mission_marker.global_position):
		_mission_marker.hide()
		return
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, global_position + Vector3.UP * 0.65, 1)
	query.hit_from_inside = true
	_mission_marker.visible = get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _on_interact(_by: Node) -> bool:
	var ui := get_tree().get_first_node_in_group("museum_contract_ui")
	if ui:
		return ui.talk_to_teammate(self)
	return false

func set_conversation_active(active: bool) -> void:
	$Presentation.set_talking(active)
	if active:
		_mission_marker.hide()
