extends Guard

signal notice(message: String)
signal phase_changed(phase: StringName)

const SEATED_EYE_HEIGHT := 1.36
const RestState = preload("res://maps/isg_museum/scripts/staff_rest_state.gd")
const SearchState = preload("res://maps/isg_museum/scripts/staff_search_state.gd")

@export var room_search_duration := 24.0
@export var settle_duration := 3.0

var phase: StringName = &"seated_watch"
var scan_yaw := 0.0
var _scan_time := 1.25
var _rest_left := 0.0
var _seat := Vector3.ZERO
var _seat_yaw := 0.0


func _ready() -> void:
	_seat = global_position
	_seat.y = 0.0
	_seat_yaw = rotation.y
	super()


func _create_machine() -> void:
	machine = GuardStateMachine.new(self,RestState.new(),SearchState.new(), preload("res://maps/isg_museum/scripts/museum_courtyard_chase.gd").new())
	machine.transitioned.connect(func(from: int,to: int,reason: String):
		if to == GuardStateMachine.CHASE:
			stand_up()
			set_phase(&"chasing")
			notice.emit("G3 đã nhìn rõ bạn — đang truy đuổi!")
		ai_state_changed.emit(from,to,reason))


func is_seated() -> bool:
	return phase in [&"seated_watch",&"settling"]


func set_phase(value: StringName) -> void:
	phase = value
	phase_changed.emit(phase)


func sit_and_watch() -> void:
	stop_moving()
	velocity = Vector3.ZERO
	rotation.y = _seat_yaw
	vision.reset()
	vision.set_physics_process(true)
	vision.rotation.y = 0.0
	face_yaw(_seat_yaw)
	_scan_time = 1.25
	scan_yaw = 0.0
	vision.position.y = SEATED_EYE_HEIGHT
	hearing.position.y = 1.25
	_pending_noise = {}
	hearing.reset()
	set_phase(&"seated_watch")


func stand_up() -> void:
	vision.position.y = 1.6
	vision.rotation.y = 0.0
	scan_yaw = 0.0
	hearing.position.y = 1.6
	vision.set_physics_process(true)


func _update_seated_scan(delta: float) -> void:
	const ANGLES := [0.0, -50.0, 0.0, 50.0]
	const STEP_SECONDS := 3.75
	_scan_time = fmod(_scan_time + delta, STEP_SECONDS * ANGLES.size())
	var step := int(_scan_time / STEP_SECONDS)
	var weight := smoothstep(0.0, 1.25, fmod(_scan_time, STEP_SECONDS))
	scan_yaw = deg_to_rad(lerpf(ANGLES[posmod(step - 1, ANGLES.size())], ANGLES[step], weight))
	vision.rotation.y = scan_yaw


func return_to_seat() -> void:
	stand_up()
	set_phase(&"returning")
	navigate_to(_seat,patrol_speed)


func update_rest(delta: float) -> void:
	match phase:
		&"seated_watch":
			stop_moving()
			_update_seated_scan(delta)
		&"settling":
			_rest_left -= delta
			if _rest_left <= 0.0:
				_scan_time = 1.25
				set_phase(&"seated_watch")
		&"returning":
			# A closed door must not leave G3 stranded outside forever after a chase.
			var door := get_parent().get_node_or_null("NavigationRegion3D/Doors/Staff")
			if door != null and not door.is_open and global_position.x < 27 \
					and absf(global_position.y) < 0.7 and global_position.distance_to(door.global_position) < 2.2:
				if door.interact(self):
					navigate_to(_seat,patrol_speed)
			if Vector2(global_position.x-_seat.x,global_position.z-_seat.z).length() < 0.6:
				if _seat_is_free():
					stop_moving()
					global_position = _seat
					velocity = Vector3.ZERO
					rotation.y = _seat_yaw
					face_yaw(_seat_yaw)
					vision.position.y = SEATED_EYE_HEIGHT
					hearing.position.y = 1.25
					_rest_left = settle_duration
					set_phase(&"settling")
			elif is_stuck() or has_arrived():
				navigate_to(_seat,patrol_speed)


func _seat_is_free() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.8
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY,_seat+Vector3(0,0.93,0))
	query.collision_mask = 6
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()


func room_point(at: Vector3) -> Vector3:
	var point := Vector3(clampf(at.x,28,35),0.0,clampf(at.z,7,17))
	var projected := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map,point)
	if projected.y <= 0.6:
		return projected
	var best := patrol_route.get_point_position(0)
	for i in patrol_route.get_point_count():
		var candidate := patrol_route.get_point_position(i)
		if candidate.distance_to(point) < best.distance_to(point):
			best = candidate
	return best
