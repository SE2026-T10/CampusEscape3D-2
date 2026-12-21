extends Node
## Use the solid wall and roof sections authored by K17's sector builder.

const Appearance := preload("res://maps/intelligence/scripts/military_appearance.gd")
const BOX_INSET := Vector3.ONE * 0.08
const SHADOW_POLL_SECONDS := .20
const DETAIL_DISTANCE := 24.0
const SHADOW_DISTANCE := 45.0
const SHADOW_MARGIN := 3.0
const YARD_MOON_DISTANCE := 45.0
const MOTOR_POOL := Rect2(-44,24,16,16)
const DISPATCH_POST := Rect2(-21,35,6,8)

var _viewport: Viewport
var _previous_setting: bool
var _shadow_poll := 0.0
var _was_outside := false
var _moon_limited := false
var _previous_moon_distance: float
var _previous_moon_mode: DirectionalLight3D.ShadowMode
@onready var _player := $"../Player" as FirstPersonPlayer
@onready var _guards: Node3D = $"../Guards"
@onready var _moon: DirectionalLight3D = $"../K17Environment/Moon"


func _enter_tree() -> void:
	_viewport = get_viewport()
	_previous_setting = _viewport.use_occlusion_culling
	if not OS.has_feature("web"):
		_viewport.use_occlusion_culling = true


func _ready() -> void:
	# Web templates have no occlusion culling backend, including for occluder creation.
	if OS.has_feature("web"):
		return
	for sector in $"../NavigationRegion3D/Sectors".get_children():
		if sector.name == &"perimeter":
			continue
		for body in sector.get_children():
			if not body is StaticBody3D or not _is_solid_section(body.name):
				continue
			var collider := body.get_node_or_null("Shape") as CollisionShape3D
			if collider == null or collider.disabled:
				continue
			var box := collider.shape as BoxShape3D
			if box == null or box.size[box.size.min_axis_index()] < 0.12 or box.size.length() < 3.0:
				continue

			# Leave space inside each face and keep the builder's door and window gaps.
			var occluder := BoxOccluder3D.new()
			occluder.size = box.size - BOX_INSET
			var instance := OccluderInstance3D.new()
			instance.occluder = occluder
			collider.add_child(instance)


func _exit_tree() -> void:
	if not OS.has_feature("web"):
		_viewport.use_occlusion_culling = _previous_setting
	_viewport = null


func _process(delta: float) -> void:
	_shadow_poll -= delta
	if _shadow_poll > 0.0:
		return
	_shadow_poll = SHADOW_POLL_SECONDS
	var camera := _viewport.get_camera_3d()
	var outside := camera != null and camera == _player.camera and _in_yard(_player.position)
	if outside:
		if not _moon_limited and _moon.directional_shadow_max_distance > YARD_MOON_DISTANCE:
			_previous_moon_distance = _moon.directional_shadow_max_distance
			_previous_moon_mode = _moon.directional_shadow_mode
			_moon.directional_shadow_max_distance = YARD_MOON_DISTANCE
			_moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			_moon_limited = true
	else:
		restore_yard_moon()
	if not outside and not _was_outside:
		return
	_was_outside = outside
	for guard: Node3D in _guards.get_children():
		var band := 0
		if outside:
			var distance := camera.global_position.distance_squared_to(guard.global_position)
			band = _shadow_band(distance, Appearance.shadow_band(guard))
		Appearance.set_shadow_band(guard, band)


func restore_yard_moon() -> void:
	if not _moon_limited:
		return
	_moon.directional_shadow_max_distance = _previous_moon_distance
	_moon.directional_shadow_mode = _previous_moon_mode
	_moon_limited = false


func _in_yard(position: Vector3) -> bool:
	var ground := Vector2(position.x, position.z)
	return position.y >= -.5 and position.z >= 19.0 and not MOTOR_POOL.has_point(ground) and not DISPATCH_POST.has_point(ground)


func _shadow_band(distance_squared: float, previous: int) -> int:
	var far := SHADOW_DISTANCE - SHADOW_MARGIN if previous == 2 else SHADOW_DISTANCE
	if distance_squared >= far * far:
		return 2
	var detail := DETAIL_DISTANCE - SHADOW_MARGIN if previous >= 1 else DETAIL_DISTANCE
	return 1 if distance_squared >= detail * detail else 0


func _is_solid_section(section_name: String) -> bool:
	return section_name in ["Wall", "Roof"] \
		or section_name.begins_with("Wall") and section_name.trim_prefix("Wall").is_valid_int() \
		or section_name.begins_with("Roof") and section_name.trim_prefix("Roof").is_valid_int()
