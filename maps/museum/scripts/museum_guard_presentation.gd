extends GuardPresentation

var skeleton: Skeleton3D
var visual: Node3D
var _walk_speed: float = 1.46379947662354
var _run_speed: float = 4.59834069013596

func _ready() -> void:
	_guard = get_parent() as Guard
	if _guard == null:
		return
	visual = _guard.get_node("Model")
	skeleton = visual.get_node("VisualPivot/GuardRig/Skeleton3D")
	_anim = visual.get_node("AnimationPlayer")
	_rng.seed = hash(_guard.name)
	_radio_wait = _rng.randf_range(6.0, 18.0)
	_steps = _make_player("Footsteps", Vector3(0, 0.05, 0), 5.0)
	_gear = _make_player("Gear", Vector3(0, 1.0, 0), 3.0)
	var manifest_text: String = FileAccess.get_file_as_string("res://maps/museum/resources/museum_guard_animation_manifest.json")
	var manifest_variant: Variant = JSON.parse_string(manifest_text)
	if manifest_variant is Dictionary:
		var manifest: Dictionary = manifest_variant as Dictionary
		var clips_variant: Variant = manifest.get("clips", [])
		if clips_variant is Array:
			var clips: Array = clips_variant as Array
			for clip_variant: Variant in clips:
				if clip_variant is not Dictionary:
					continue
				var clip: Dictionary = clip_variant as Dictionary
				if clip.get("name", "") == "walk":
					_walk_speed = float(clip.get("reference_speed", _walk_speed))
				elif clip.get("name", "") == "run":
					_run_speed = float(clip.get("reference_speed", _run_speed))
	_play_unchanged(&"idle")


func choose_visual_state(ai_state: int, speed: float) -> StringName:
	if speed < STAND_SPEED:
		return &"look_around" if ai_state in [GuardStateMachine.INVESTIGATE, GuardStateMachine.CHASE] else &"idle"
	return &"run" if ai_state == GuardStateMachine.CHASE or speed > 3.4 else &"walk"


func _process(_delta: float) -> void:
	if _guard == null or _guard.machine == null:
		return
	var state: int = _guard.machine.current
	var speed: float = Vector2(_guard.velocity.x, _guard.velocity.z).length()
	_play_unchanged(choose_visual_state(state, speed))
	if current_animation == &"walk":
		_anim.speed_scale = clampf(speed / _walk_speed, 0.6, 1.6)
	elif current_animation == &"run":
		_anim.speed_scale = clampf(speed / _run_speed, 0.7, 1.3)
	else:
		_anim.speed_scale = 1.0
	if state != _last_state:
		_on_state_changed(_last_state, state)
		_last_state = state
	_update_footsteps(speed, state)


func _play_unchanged(animation: StringName) -> void:
	if current_animation == animation:
		return
	current_animation = animation
	_anim.play(StringName(animation), 0.18)
