extends Node3D

## Ground projection of a guard’s real view. Reads vision, never mutates perception.

const WORLD := 1
const RAYS := 32
const IDLE := Color("#4dff66")
const YELLOW := Color("#ffcf49")
const RED := Color("#ff5146")

var guard: Guard
var fan := MeshInstance3D.new()
var fan_mesh := ImmediateMesh.new()
var fill_material: StandardMaterial3D
var edge_material := StandardMaterial3D.new()
var _query := PhysicsRayQueryParameters3D.new()
var _refresh_period := maxi(1, roundi(Engine.physics_ticks_per_second / 10.0))
var _refresh_slot := 0
var _staff_guard := false
var _last_height := 0.0

func _ready() -> void:
	guard = get_parent() as Guard
	_query.collision_mask = WORLD
	_query.hit_from_inside = true
	# Spread the 10 Hz floor samples across ticks, even when several guards turn together.
	_refresh_slot = get_tree().get_node_count_in_group("guard_vision_fans") % _refresh_period
	add_to_group("guard_vision_fans")
	_staff_guard = guard.vision.has_method("player_sample_heights")
	# Keep checking visibility when a guard is disabled on capture or in preparation.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	fan.top_level = true
	fan.mesh = fan_mesh
	fan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	fill_material = material
	add_child(fan)
	fan.global_transform = Transform3D.IDENTITY
	edge_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	edge_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fan.hide()

func _physics_process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var vision := guard.vision
	if not camera or not vision or not guard.machine or not guard.is_visible_in_tree() \
			or not vision.can_process() or not vision.is_physics_processing():
		fan.hide()
		return
	var player := get_tree().get_first_node_in_group("player") as FirstPersonPlayer
	var eyes := vision.global_position
	var chest := guard.global_position.lerp(eyes, 0.64)
	var space := get_world_3d().direct_space_state
	# The player can look down at the doorway while G3's head is above the screen.
	# Still require an unobstructed view of the guard, even for the floor overlay.
	if not _visible_sample(camera, space, eyes, _staff_guard) and not _visible_sample(camera, space, chest, _staff_guard):
		fan.hide()
		return
	var chasing := guard.machine.current == GuardStateMachine.CHASE
	var suspicious := guard.is_visually_suspicious()
	var tint := RED if chasing else (YELLOW if suspicious else IDLE)
	var opacity := 0.25 if chasing else (0.22 if suspicious else 0.20)
	fill_material.albedo_color = Color(tint, opacity)
	edge_material.albedo_color = Color(tint, opacity + 0.27)
	var refresh := Engine.get_physics_frames() % _refresh_period == _refresh_slot
	var height := player.get_body_height() if player else 1.7
	if refresh or not fan.visible or height != _last_height:
		_last_height = height
		var heights := PackedFloat32Array()
		if _staff_guard and player:
			heights = vision.player_sample_heights(player)
		else:
			heights.append(height * 0.85)
		_update_fan(space, vision, heights)
	fan.show()

func _visible_sample(camera: Camera3D, space: PhysicsDirectSpaceState3D, point: Vector3,
		allow_offscreen := false) -> bool:
	return (allow_offscreen or camera.is_position_in_frustum(point)) and _ray(space, camera.global_position, point).is_empty()

func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	_query.from = from
	_query.to = to
	return space.intersect_ray(_query)

func _update_fan(space: PhysicsDirectSpaceState3D, vision: GuardVision, heights: PackedFloat32Array) -> void:
	var origin := guard.global_position
	var eyes := vision.global_position
	var forward := -vision.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var half_angle := deg_to_rad(vision.fov_degrees * 0.5)
	var lanes: Array[PackedVector3Array] = []
	var stride := 0.3 if _staff_guard else 0.85
	for ray in RAYS + 1:
		var direction := forward.rotated(Vector3.UP, lerpf(-half_angle, half_angle, float(ray) / RAYS))
		var limit := vision.detection_distance
		var hit := _ray(space, eyes, eyes + direction * limit)
		if not hit.is_empty():
			limit = maxf(0.0, eyes.distance_to(hit.position) - 0.06)
		var lane := PackedVector3Array()
		for step in 1 + ceili(limit / stride):
			var distance := minf(float(step) * stride, limit)
			var base := origin + direction * distance
			var point := _floor_sample(space, vision, base, heights, distance)
			if point.is_finite():
				if _staff_guard and step > 1 and not lane[-1].is_finite():
					# Refine only the transition from cover to visible floor (within 2 cm).
					var hidden := (step - 1) * stride
					var exposed := distance
					for iteration in 4:
						var mid := (hidden + exposed) * 0.5
						var edge := _floor_sample(space, vision, origin + direction * mid, heights, mid)
						if edge.is_finite():
							point = edge
							exposed = mid
						else:
							hidden = mid
				lane.append(point)
				continue
			if not _staff_guard:
				break
			# A low desk interrupts the floor, but sight may resume on the far side.
			# Preserve the radial index so adjacent rays never bridge a hidden interval.
			lane.append(Vector3.INF)
		while not lane.is_empty() and not lane[-1].is_finite():
			lane.resize(lane.size() - 1)
		lanes.append(lane)
	fan_mesh.clear_surfaces()
	var vertices := PackedVector3Array()
	for ray in RAYS:
		var left := lanes[ray]
		var right := lanes[ray + 1]
		for step in range(1, mini(left.size(), right.size())):
			if not left[step - 1].is_finite():
				_triangle(vertices, left[step], right[step], right[step - 1])
			elif not right[step].is_finite():
				_triangle(vertices, left[step - 1], left[step], right[step - 1])
			else:
				_triangle(vertices, left[step - 1], left[step], right[step])
				_triangle(vertices, left[step - 1], right[step], right[step - 1])
		if left.size() > right.size() and right.size() >= 2:
			_triangle(vertices, left[right.size() - 1], left[right.size()], right[-1])
		elif right.size() > left.size() and left.size() >= 2:
			_triangle(vertices, right[left.size() - 1], right[left.size()], left[-1])
	if vertices.is_empty():
		return
	fan_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for vertex in vertices:
		fan_mesh.surface_add_vertex(vertex)
	fan_mesh.surface_end()
	fan_mesh.surface_set_material(0, fill_material)
	var edges := PackedVector3Array()
	for ray in RAYS:
		var left := lanes[ray]
		var right := lanes[ray + 1]
		if left.size() >= 2 and right.size() >= 2:
			var step := mini(left.size(), right.size()) - 1
			if not left[step].is_finite() or not right[step].is_finite():
				continue
			edges.append(left[step] + Vector3.UP * 0.008)
			edges.append(right[step] + Vector3.UP * 0.008)
	if not edges.is_empty():
		fan_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
		for point in edges:
			fan_mesh.surface_add_vertex(point)
		fan_mesh.surface_end()
		fan_mesh.surface_set_material(1, edge_material)


func _floor_sample(space: PhysicsDirectSpaceState3D, vision: GuardVision, base: Vector3,
		heights: PackedFloat32Array, distance: float) -> Vector3:
	var hit := _ray(space, base + Vector3.UP * 0.78, base - Vector3.UP * 0.95)
	if hit.is_empty() or hit.normal.y < 0.55:
		return Vector3.INF
	var ground: Vector3 = hit.position
	if not _staff_guard and distance <= 1.0:
		return ground + Vector3.UP * 0.04
	for height in heights:
		var sample := ground + Vector3.UP * height
		if vision.is_in_view(sample) and _ray(space, vision.global_position, sample).is_empty():
			return ground + Vector3.UP * 0.04
	return Vector3.INF


func _triangle(vertices: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	if a.is_finite() and b.is_finite() and c.is_finite():
		vertices.append(a)
		vertices.append(b)
		vertices.append(c)
