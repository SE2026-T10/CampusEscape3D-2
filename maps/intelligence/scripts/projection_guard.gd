extends Guard
## Map-local roles and visual evidence. The shared three-state AI is unchanged.
const Config := preload("res://maps/intelligence/resources/layout/k17_projection.gd")
@export var posted := false
var rig_evidence := false
var rig_evidence_position := Vector3.ZERO
var rig_seen_seconds := 0.0
var _inspect_cooldown := 0.0
var _alarm_responded := false
var _hardware_exposed := false
var check_left := 0.0
var natural_left := Config.NATURAL_INITIAL_DELAY
var _clear_left := 0.0
var _terminal_audio: AudioStreamPlayer3D
var _cached_navigation_path := PackedVector3Array()
var _cached_path_lengths := PackedFloat64Array()

enum BottleSearch { IDLE, FIRST, SWEEP, LISTEN, SECOND, INSPECT }
@export var b1_entry := false
var bottle_search := BottleSearch.IDLE
var bottle_target := Vector3.ZERO
var _search_time := 0.0
var _holding_alarm := false
const SWEEP_DISTANCE := 5.6
const SEARCH_SPEED := 2.4

func _holding_post() -> bool:
	var disguise := get_tree().get_first_node_in_group("k17_disguise")
	var alarm := SecurityAlarm.find(self)
	return (disguise != null and disguise.local_alarm) or (alarm != null and alarm.is_active())

func hear_noise(position: Vector3, loudness := 1.0) -> void:
	if not posted and not b1_entry:
		super(position, loudness)

func _bottle_heard(_estimate: Vector3, _loudness: float, event: NoiseEvent) -> void:
	if event.source_group != "distraction":
		return
	if _holding_post():
		print("[K17 bottle] ignored during alarm")
		return
	if absf(event.position.y - Config.POST.y) > 1.0:
		return
	var map := get_world_3d().navigation_map
	var target := NavigationServer3D.map_get_closest_point(map, event.position)
	if target.distance_to(event.position) > 1.5:
		return
	if bottle_search == BottleSearch.IDLE:
		_start_search(BottleSearch.FIRST, target)
		print("[K17 bottle] first heard at ", event.position)
	elif bottle_search in [BottleSearch.FIRST, BottleSearch.SWEEP, BottleSearch.LISTEN]:
		_start_search(BottleSearch.SECOND, target)
		print("[K17 bottle] second heard at ", event.position)

func _start_search(stage: BottleSearch, target: Vector3) -> void:
	bottle_search = stage
	bottle_target = target
	check_left = 0.0
	_search_time = 0.0
	navigate_to(target, SEARCH_SPEED)

func update_bottle_search(delta: float) -> bool:
	if bottle_search == BottleSearch.IDLE:
		return false
	_search_time += delta
	if bottle_search == BottleSearch.LISTEN or bottle_search == BottleSearch.INSPECT:
		if _search_time >= (9.0 if bottle_search == BottleSearch.LISTEN else 18.0):
			bottle_search = BottleSearch.IDLE
			return false
		return true
	var remaining := Vector2(bottle_target.x - global_position.x, bottle_target.z - global_position.z).length()
	if remaining > .62 and _search_time < 22.0:
		if not _navigating:
			navigate_to(bottle_target, SEARCH_SPEED)
		return true
	match bottle_search:
		BottleSearch.FIRST:
			var direction := signf(bottle_target.x - Config.POST.x)
			var next := Vector3(clampf(bottle_target.x + direction * SWEEP_DISTANCE, -27.0, 3.6), Config.POST.y, Config.HALL_Z)
			_start_search(BottleSearch.SWEEP, NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, next))
		BottleSearch.SWEEP, BottleSearch.SECOND:
			bottle_search = BottleSearch.LISTEN if bottle_search == BottleSearch.SWEEP else BottleSearch.INSPECT
			_search_time = 0.0
			stop_moving()
			if bottle_search == BottleSearch.LISTEN:
				face_yaw(-PI / 2.0)
				_terminal_audio.play()
				SoundCaptions.cue(self, "k17_b1_bottle", "Chốt đang kiểm tra tiếp", global_position, 18.0)
	return true

func is_away_from_post() -> bool:
	return not _holding_post() and bottle_search != BottleSearch.IDLE and global_position.distance_to(Config.POST) > 2.0

func _ready() -> void:
	agent.path_changed.connect(_cache_navigation_lengths)
	if posted:
		add_to_group("k17_projection_post")
		hearing.noise_reported.connect(_bottle_heard)
	_terminal_audio=AudioStreamPlayer3D.new()
	_terminal_audio.stream=SoundBank.pick("reader_beep")
	_terminal_audio.volume_db=-18
	_terminal_audio.max_distance=30
	add_child(_terminal_audio)
	_terminal_audio.top_level=true
	_terminal_audio.global_position=Config.TERMINAL
	super()


func _cache_navigation_lengths() -> void:
	_cached_navigation_path = agent.get_current_navigation_path()
	_cached_path_lengths.resize(_cached_navigation_path.size())
	var tail := 0.0
	for i in range(_cached_navigation_path.size() - 1, -1, -1):
		_cached_path_lengths[i] = tail
		if i > 0:
			tail += _cached_navigation_path[i].distance_to(_cached_navigation_path[i - 1])


func _remaining_path_length() -> float:
	var index := agent.get_current_navigation_path_index()
	if index >= 0 and index < _cached_navigation_path.size():
		return global_position.distance_to(_cached_navigation_path[index]) + _cached_path_lengths[index]
	return super()

class PostedPatrol extends PatrolState:
	var scan_time := 0.0
	func update(actor,_perception: GuardPerception,delta: float) -> void:
		# The shared agent considers a target reached at 0.5 m. Accept that
		# arrival before scanning, otherwise returning guards can keep trying
		# the same already-finished path without ever facing the corridor.
		if actor.update_bottle_search(delta):
			return
		if actor.global_position.distance_to(Config.POST)>.6:
			if not actor._navigating: actor.navigate_to(Config.POST,actor.patrol_speed)
			return
		actor.stop_moving()
		scan_time += delta
		actor.face_yaw(0.0 if actor.check_left>0 else Config.POST_YAW+sin(scan_time*.55)*.10)
	func get_debug_text() -> String: return "giữ chốt / quan sát hành lang"

class EntryPatrol extends PatrolState:
	var elapsed := 0.0

	func update(actor, _perception: GuardPerception, delta: float) -> void:
		if actor.global_position.distance_to(Config.ENTRY_GUARD) > .6:
			if not actor._navigating:
				actor.navigate_to(Config.ENTRY_GUARD, actor.patrol_speed)
			return
		actor.stop_moving()
		elapsed = fposmod(elapsed + delta, 10.0)
		actor.face_yaw(PI if elapsed < 3.5 else -1.05)

	func get_debug_text() -> String:
		return "gác B1 / đổi hướng nhìn"

class EvidenceMachine extends GuardStateMachine:
	func choose_priority_transition(perception: GuardPerception) -> Dictionary:
		if _actor.posted and _actor._holding_post():
			return {}
		if _actor.b1_entry and current == PATROL and not perception.confirmed_sighting:
			return {}
		var rule := super(perception)
		if not rule.is_empty(): return rule
		if current == PATROL and _actor.rig_evidence:
			return {"to":INVESTIGATE,"reason":"thiết bị đáng ngờ","position":_actor.rig_evidence_position}
		return {}

func _create_machine() -> void:
	machine = EvidenceMachine.new(self,PostedPatrol.new() if posted else EntryPatrol.new() if b1_entry else PatrolState.new())
	machine.transitioned.connect(func(from,to,reason): ai_state_changed.emit(from,to,reason))

func _physics_process(delta: float) -> void:
	if posted:
		var held := _holding_post()
		if held and not _holding_alarm:
			bottle_search = BottleSearch.IDLE
			stop_moving()
			if machine.current == GuardStateMachine.CHASE:
				machine.request_transition(GuardStateMachine.INVESTIGATE, "giữ chốt", Config.POST)
			if machine.current == GuardStateMachine.INVESTIGATE:
				machine.request_transition(GuardStateMachine.PATROL, "giữ chốt")
		_holding_alarm = held
		if machine.current!=GuardStateMachine.PATROL: check_left=0
		check_left=maxf(0,check_left-delta)
		if machine.current==GuardStateMachine.PATROL and check_left<=0 and bottle_search == BottleSearch.IDLE:
			natural_left-=delta
			if natural_left<=0: begin_terminal_check(Config.NATURAL_DURATION)
	_observe_rig(delta)
	var mission := MapHudProvider.find_for(self) as K17MissionController
	_clear_blocked_rig(delta,mission)
	super(delta)

func can_check_terminal() -> bool:
	return posted and machine!=null and machine.current==GuardStateMachine.PATROL and check_left<=0 and global_position.distance_to(Config.POST)<.7 and not (vision and vision.can_see_target) and not _hardware_exposed

func begin_terminal_check(duration: float) -> bool:
	if not can_check_terminal(): return false
	check_left=duration
	natural_left=Config.NATURAL_INTERVAL
	_terminal_audio.play()
	SoundCaptions.cue(self,"k17_b1_terminal","Bíp máy trực B1",Config.TERMINAL,_terminal_audio.max_distance)
	return true

func _clear_blocked_rig(delta: float,mission: K17MissionController) -> void:
	if not posted or mission==null or not mission.has_file: return
	var rig:=get_tree().get_first_node_in_group("k17_projection_rigs")
	if rig==null or not rig.deployed: return
	var close:=global_position.distance_to(rig.global_position)<1.9
	if close and not (vision and vision.can_see_target):
		_clear_left+=delta
		if _clear_left>=2.5:
			rig.clear_by_guard(self)
			_clear_left=0
	else: _clear_left=0

func _observe_rig(delta: float) -> void:
	rig_evidence = false
	_hardware_exposed = false
	_inspect_cooldown = maxf(0,_inspect_cooldown-delta)
	var rig := get_tree().get_first_node_in_group("k17_projection_rigs")
	if rig==null or vision==null or not rig.deployed:
		rig_seen_seconds = 0.0
		return
	var visible_rig: bool = rig.hardware_visible_to(self)
	var fooled: bool = rig.camouflages_observer(self)
	_hardware_exposed = visible_rig and not fooled
	if visible_rig and not fooled:
		rig_seen_seconds += delta
		if rig_seen_seconds>=.7 and _inspect_cooldown<=0.0:
			rig_evidence = true
			rig_evidence_position = rig.inspection_point_for(self)
			if machine.current==GuardStateMachine.PATROL:
				_inspect_cooldown = 8.0
	else:
		rig_seen_seconds = maxf(0,rig_seen_seconds-delta*.5)

func _update_alert_icon() -> void:
	super()
	if alert_icon and machine.current==GuardStateMachine.PATROL and _hardware_exposed and rig_seen_seconds>.2:
		alert_icon.text="?"
		alert_icon.modulate=Color(1,.85,.2,clampf(rig_seen_seconds/.7,.3,1))
		alert_icon.visible=true

func reset_to_start() -> void:
	_clear_projection_memory()
	bottle_search = BottleSearch.IDLE
	_holding_alarm = false
	super()

func restore_checkpoint_snapshot(snapshot: Dictionary,respawn_point: Vector3) -> bool:
	_clear_projection_memory()
	return super(snapshot,respawn_point)

func _clear_projection_memory() -> void:
	rig_evidence = false
	rig_seen_seconds = 0.0
	_inspect_cooldown = 0.0
	_alarm_responded = false
	_hardware_exposed = false
	check_left=0
	natural_left=Config.NATURAL_INITIAL_DELAY
	_clear_left=0
