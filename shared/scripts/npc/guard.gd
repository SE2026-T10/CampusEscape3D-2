class_name Guard
extends CharacterBody3D

## Reusable guard NPC.
##
## The guard is the "actor": it senses (Vision child, reported noises) and
## moves (NavigationAgent3D, avoidance, move_and_slide). All decisions are
## made by its GuardStateMachine, which has exactly three primary states:
## PATROL, INVESTIGATE and CHASE (see shared/scripts/npc/ai/).
##
## Each physics frame: build a GuardPerception snapshot → machine.tick() →
## move toward the current navigation goal.

## Machine state changes: from/to are GuardStateMachine.PATROL/INVESTIGATE/CHASE.
signal ai_state_changed(from: int, to: int, reason: String)
signal patrol_point_reached(index: int)
## Emitted when the guard starts (waiting = true) or stops waiting at a patrol point.
signal patrol_wait_changed(waiting: bool, index: int)
## Emitted when the guard made no progress for stuck_timeout seconds and skipped a point.
signal got_stuck(index: int)

## The route to walk. Several guards may share one route.
@export var patrol_route: PatrolRoute

@export_group("Movement")
## Walking speed while patrolling, in metres per second.
@export var patrol_speed := 2.0
## Speed while walking to investigate something.
@export var investigate_speed := 2.6
## Running speed while chasing (the player walks at 3.5 and sprints at 5.5).
@export var chase_speed := 4.2
## How quickly the guard turns to face where it is walking (higher is snappier).
@export var turn_speed := 8.0
## Seconds without getting closer (along the path) before the current movement counts as stuck.
@export var stuck_timeout := 5.0

@export_group("Behaviour")
## Wait at points whose PatrolPoint.wait_time is -1 (or plain Marker3D points).
@export_range(0.0, 60.0, 0.1) var default_wait_time := 2.0
## Seconds spent searching at an investigated location before returning to patrol.
@export var investigate_search_duration := 6.0
## Seconds without seeing the player before a chase becomes an investigation.
@export var chase_lose_sight_time := 4.0
## A suspicious sighting counts as evidence for this many seconds after the player was last seen.
@export var suspicion_memory := 2.0

@export_group("Expanded security")
## The Expanded Library's security rules (expansion Phase 5). Off by default,
## so the tutorial's guards behave exactly as before. When on:
##   - a player who slipped into a hiding spot unseen (and stays crouched) is
##     hidden from this guard, unless the guard comes within hiding_check_reach
##     of that spot; a player who was seen going in is not hidden at all;
##   - while searching (INVESTIGATE), the guard first checks the nearest
##     hiding spot within hiding_check_radius of the searched place;
##   - while the SecurityAlarm sounds, the detection meter fills faster and
##     searches last longer (alarm_detection_multiplier, alarm_search_multiplier).
## The guard keeps its three states; all of this only changes what it perceives
## and where it searches.
@export var expanded_security := false
## How close (horizontal metres) to a hiding spot a guard must be to find a player hidden in it.
@export var hiding_check_reach := 1.6
## How far from the searched place a guard looks for a hiding spot to check.
@export var hiding_check_radius := 7.0
@export var alarm_detection_multiplier := 1.6
@export var alarm_search_multiplier := 1.5

@export_group("Checkpoints")
## Expanded Library (expansion Phase 6): when a checkpoint is activated, this
## guard's position, facing, patrol progress and state are stored with it, and
## a respawn puts the guard back there on PATROL with a clear memory instead of
## at its start. A guard that would see the respawn point, or stand within
## respawn_clearance of it, goes back to its start instead. Off by default (the
## tutorial's guards go back to their starts).
@export var checkpoint_snapshot := false
@export var respawn_clearance := 10.0

## Kept for compatibility with Phase 4 scenes and tests: same as patrol_speed.
var walk_speed: float:
	get:
		return patrol_speed
	set(value):
		patrol_speed = value

## Seconds of being blocked before steering right, and how far to steer (radians, about 35°).
const KEEP_RIGHT_AFTER := 0.6
const KEEP_RIGHT_ANGLE := 0.6
## The remaining path must shrink by this much (metres) to count as progress.
const PROGRESS_STEP := 0.5
## A path corner closer than this horizontally counts as straight above or below the guard.
const UNDER_CORNER := 0.15

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
## The guard's brain. Created in _ready.
var machine: GuardStateMachine

var _start_transform: Transform3D
var _move_speed := 0.0
var _navigating := false
var _arrived := false
var _stuck_time := 0.0
var _blocked_time := 0.0
var _best_remaining := INF
var _face_yaw := NAN
var _pending_noise := {}
## Path corners the guard stood straight under (see _horizontal_to_next_corner).
var _passed_corners := PackedVector3Array()

@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var debug_label: Label3D = $DebugLabel
## Line-of-sight perception and detection meter (may be absent on custom guards).
@onready var vision: GuardVision = get_node_or_null("Vision")
## Hearing; reports estimated noise positions through hear_noise() (may be absent).
@onready var hearing: GuardHearing = get_node_or_null("Hearing")
## "?" / "!" above the head for the player (not a debug visual; hidden by walls like the guard).
@onready var alert_icon: Label3D = get_node_or_null("AlertIcon")


## Patrol point the guard is walking to or waiting at.
var current_point: int:
	get:
		return (machine.get_state(GuardStateMachine.PATROL) as PatrolState).current_point if machine else 0


func _ready() -> void:
	add_to_group("guards")
	if checkpoint_snapshot:
		add_to_group("checkpoint_guards")
	add_to_group("navigation_debug_agents")  # NavigationDebug draws this guard's path.
	if OS.is_debug_build():
		debug_label.hide()
		debug_label.add_to_group("debug_visuals")
	else:
		debug_label.queue_free()
		debug_label = null
	agent.navigation_finished.connect(func(): _arrived = true)
	agent.velocity_computed.connect(_on_velocity_computed)
	agent.max_speed = chase_speed  # Avoidance must never push the guard faster than it runs.

	_start_transform = global_transform
	_create_machine()
	if patrol_route == null or patrol_route.get_point_count() == 0:
		push_warning("%s has no patrol route with points, so it will stand still while patrolling." % name)
	if await NavigationUtils.wait_for_navigation(self):
		machine.start()


func _physics_process(delta: float) -> void:
	if not _has_physics_space():
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	if machine.current != GuardStateMachine.NONE:
		machine.tick(build_perception(), delta)
	_pending_noise = {}

	var desired := _navigation_velocity(delta)
	if agent.avoidance_enabled:
		# The avoidance system adjusts the velocity and calls _on_velocity_computed.
		agent.max_speed = maxf(_move_speed, 0.1)
		agent.velocity = desired
	else:
		_move(desired, delta)
	_update_debug_label()
	_update_alert_icon()


func _create_machine() -> void:
	machine = GuardStateMachine.new(self)
	machine.transitioned.connect(func(from, to, reason): ai_state_changed.emit(from, to, reason))


# --- Checkpoint snapshot (see checkpoint_snapshot) ------------------------------------

## What a checkpoint stores for this guard (CheckpointManager, group "checkpoint_guards").
func get_checkpoint_snapshot() -> Dictionary:
	var patrol := machine.get_state(GuardStateMachine.PATROL) as PatrolState if machine else null
	return {"transform": global_transform, "point": patrol.current_point if patrol else 0,
		"state": machine.get_state_name() if machine else "NONE"}


## Puts the guard back where `snapshot` says, on PATROL toward its stored
## patrol point, with a clear memory. Called after reset_to_start() on a
## respawn. Returns false (and leaves the guard at its start) if the stored spot
## would put it near or in sight of the player at `respawn_point`.
func restore_checkpoint_snapshot(snapshot: Dictionary, respawn_point: Vector3) -> bool:
	if not checkpoint_snapshot or snapshot.is_empty():
		return false
	var xf: Transform3D = snapshot.transform
	if xf.origin.distance_to(respawn_point) < respawn_clearance or _would_see(xf, respawn_point + Vector3(0, 1.5, 0)):
		return false
	global_transform = xf
	velocity = Vector3.ZERO
	stop_moving()
	_pending_noise = {}
	if vision:
		vision.reset()
	if hearing:
		hearing.reset()
	_create_machine()
	var patrol := machine.get_state(GuardStateMachine.PATROL) as PatrolState
	if patrol:
		patrol.current_point = int(snapshot.get("point", 0))
	machine.start()
	return true


## Would this guard, standing at `xf`, see `head` (inside its view cone and
## range, nothing solid in between)?
func _would_see(xf: Transform3D, head: Vector3) -> bool:
	if vision == null:
		return false
	# The eye and its facing as they would be with the guard at xf (as GuardVision.is_in_view).
	var relative := global_transform.affine_inverse() * vision.global_transform
	var eye_xf := xf * relative
	var to := head - eye_xf.origin
	if to.length() > vision.detection_distance or to.length_squared() < 0.0001:
		return false
	if rad_to_deg((-eye_xf.basis.z).angle_to(to)) > vision.fov_degrees / 2.0:
		return false
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye_xf.origin, head, 1))
	return hit.is_empty()


## Back to where the guard started, patrolling with no memory of the player.
## Used when the level resets after the player is caught.
func reset_to_start() -> void:
	global_transform = _start_transform
	velocity = Vector3.ZERO
	stop_moving()
	_pending_noise = {}
	if vision:
		vision.reset()
	if hearing:
		hearing.reset()
	_create_machine()
	machine.start()


# --- Perception -----------------------------------------------------------------

## Snapshot of what this guard legitimately perceives right now.
func build_perception() -> GuardPerception:
	var p := GuardPerception.new()
	if vision:
		p.can_see_player = vision.can_see_target
		p.has_sighting_position = vision.has_last_known_position
		p.sighting_position = vision.last_known_position
		p.confirmed_sighting = vision.can_see_target and vision.awareness == GuardVision.Awareness.ALERTED
		p.suspicious_sighting = vision.has_last_known_position \
			and vision.awareness >= GuardVision.Awareness.SUSPICIOUS \
			and vision.time_since_seen <= suspicion_memory
	if not _pending_noise.is_empty():
		p.noise_heard = true
		p.noise_position = _pending_noise.position
	return p


## Reports a heard noise at an (estimated) world position. GuardHearing calls
## this; it reaches the state machine as GuardPerception.noise_heard on the
## next physics frame. The loudest noise of the frame wins.
func hear_noise(position: Vector3, loudness := 1.0) -> void:
	if _pending_noise.is_empty() or loudness > _pending_noise.loudness:
		_pending_noise = {"position": position, "loudness": loudness}


# --- Expanded security (see expanded_security) -------------------------------------

## True while the level's SecurityAlarm is sounding and this guard follows the expanded rules.
func is_alarm_attentive() -> bool:
	if not expanded_security:
		return false
	var alarm := get_tree().get_first_node_in_group("security_alarm")
	return alarm != null and alarm.is_active()


## Seconds a search lasts: investigate_search_duration, longer while an alarm sounds.
func get_search_duration() -> float:
	return investigate_search_duration * (alarm_search_multiplier if is_alarm_attentive() else 1.0)


## The nearest hiding spot within hiding_check_radius of `around` that is not
## in `checked`, or null (always null without expanded_security).
func find_hiding_spot_to_check(around: Vector3, checked: Array) -> Node3D:
	if not expanded_security:
		return null
	var best: Node3D = null
	var best_distance := hiding_check_radius
	for spot in get_tree().get_nodes_in_group("hiding_spots"):
		if checked.has(spot) or not (spot is Node3D):
			continue
		var d := Vector2(spot.global_position.x - around.x, spot.global_position.z - around.z).length()
		if d <= best_distance and absf(spot.global_position.y - around.y) < 2.5:
			best = spot
			best_distance = d
	return best


# --- Actor interface used by the states ------------------------------------------

func navigate_to(point: Vector3, speed: float) -> void:
	agent.target_position = point
	_move_speed = speed
	_navigating = true
	_arrived = false
	_stuck_time = 0.0
	_blocked_time = 0.0
	_best_remaining = INF
	_face_yaw = NAN
	_passed_corners.clear()


func stop_moving() -> void:
	_passed_corners.clear()
	_navigating = false
	_move_speed = 0.0
	_stuck_time = 0.0


func has_arrived() -> bool:
	return _navigating and _arrived


func is_stuck() -> bool:
	return _navigating and not _arrived and _stuck_time >= stuck_timeout


## Turns the guard (while standing) to face a yaw angle in radians.
func face_yaw(yaw: float) -> void:
	_face_yaw = yaw


func get_yaw() -> float:
	return rotation.y


## Clears remembered evidence so it cannot trigger a new investigation.
func forget_suspicion() -> void:
	if vision:
		vision.forget_last_known_position()


func notify_patrol_point_reached(index: int) -> void:
	patrol_point_reached.emit(index)


func notify_patrol_wait(waiting: bool, index: int) -> void:
	patrol_wait_changed.emit(waiting, index)


func notify_stuck(index: int) -> void:
	push_warning("%s is stuck on the way to its target (patrol point %d); moving on." % [name, index])
	got_stuck.emit(index)


# --- Movement ----------------------------------------------------------------------

## Horizontal velocity toward the next corner of the navigation path.
func _navigation_velocity(delta: float) -> Vector3:
	if not _navigating or _arrived:
		return Vector3.ZERO
	if agent.is_navigation_finished():
		_arrived = true
		return Vector3.ZERO
	var to_next := _horizontal_to_next_corner()
	var desired := to_next.normalized() * _move_speed if to_next.length_squared() > 0.0001 else Vector3.ZERO
	# Stuck detection: the remaining path has not shrunk by PROGRESS_STEP for stuck_timeout seconds.
	var remaining := _remaining_path_length()
	if remaining < _best_remaining - PROGRESS_STEP:
		_best_remaining = remaining
		_stuck_time = 0.0
	else:
		_stuck_time += delta
	# Two guards meeting head-on can block each other symmetrically. After a
	# moment of moving far slower than intended, steer to the guard's own right
	# ("keep right"): guards facing each other then step apart in opposite directions.
	if Vector2(get_real_velocity().x, get_real_velocity().z).length() < _move_speed * 0.25:
		_blocked_time += delta
	else:
		_blocked_time = 0.0
	if _blocked_time > KEEP_RIGHT_AFTER:
		desired = desired.rotated(Vector3.UP, -KEEP_RIGHT_ANGLE)
	return desired


## Horizontal offset to the next corner of the navigation path. The agent
## counts a corner as reached within path_desired_distance in 3D, so a corner
## straight above or below the guard is never reached: on a ramp the navmesh
## surface can sit up to ~0.6 m above the slope, and a guard at the foot of a
## stair stood still right under such a corner (Expanded Library, found in its
## Phase 3). A corner the guard stands under is remembered as passed and the
## guard steers to the next one. On a flat floor the agent reaches a corner
## long before the guard could stand under it, so this changes nothing there.
func _horizontal_to_next_corner() -> Vector3:
	var next := agent.get_next_path_position() - global_position
	next.y = 0.0
	var path := agent.get_current_navigation_path()
	for i in range(agent.get_current_navigation_path_index(), path.size()):
		var corner := path[i]
		if _is_passed_corner(corner):
			continue
		var offset := corner - global_position
		offset.y = 0.0
		if offset.length() < UNDER_CORNER:
			_passed_corners.append(corner)
			continue
		return offset
	return next


func _is_passed_corner(corner: Vector3) -> bool:
	for p in _passed_corners:
		if p.distance_to(corner) < 0.05:
			return true
	return false


func _remaining_path_length() -> float:
	var path := agent.get_current_navigation_path()
	var index := agent.get_current_navigation_path_index()
	if path.is_empty() or index >= path.size():
		return global_position.distance_to(agent.target_position)
	var length := global_position.distance_to(path[index])
	for i in range(index, path.size() - 1):
		length += path[i].distance_to(path[i + 1])
	return length


func _on_velocity_computed(safe_velocity: Vector3) -> void:
	# Navigation avoidance can still send a velocity after the guard leaves the physics space.
	if not can_process() or not PhysicsServer3D.body_get_space(get_rid()).is_valid():
		return
	if not _has_physics_space():
		return
	_move(safe_velocity, get_physics_process_delta_time())


func _move(horizontal: Vector3, delta: float) -> void:
	if not _has_physics_space():
		return
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	var weight := clampf(turn_speed * delta, 0.0, 1.0)
	if Vector2(horizontal.x, horizontal.z).length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-horizontal.x, -horizontal.z), weight)
	elif not is_nan(_face_yaw):
		rotation.y = lerp_angle(rotation.y, _face_yaw, weight * 0.5)
	move_and_slide()


func _has_physics_space() -> bool:
	if not is_inside_tree():
		return false
	var body_rid := get_rid()
	return body_rid.is_valid() and PhysicsServer3D.body_get_space(body_rid).is_valid()


# --- Debug -----------------------------------------------------------------------

## Text shown above the guard in debug builds, e.g.
## "GuardMain\nPATROL (→ point 2)\nUNAWARE [----------] 0".
func get_debug_text() -> String:
	var text := "%s\n%s" % [name, machine.get_debug_text() if machine else "NONE"]
	if vision:
		text += "\n" + vision.get_debug_text()
	if hearing and hearing.has_report:
		text += "\n" + hearing.get_debug_text()
	return text


func _update_alert_icon() -> void:
	if alert_icon == null or machine == null:
		return
	var state := machine.current
	if state == GuardStateMachine.CHASE:
		alert_icon.text = "!"
		alert_icon.modulate = Color(1.0, 0.25, 0.2)
		alert_icon.visible = true
	elif state == GuardStateMachine.INVESTIGATE:
		alert_icon.text = "?"
		alert_icon.modulate = Color(1.0, 0.85, 0.2)
		alert_icon.visible = true
	elif vision and vision.detection > 1.0:
		alert_icon.text = "?"
		alert_icon.modulate = Color(1, 1, 1, clampf(vision.detection / 30.0, 0.3, 1.0))
		alert_icon.visible = true
	else:
		alert_icon.visible = false


func _update_debug_label() -> void:
	if debug_label and debug_label.visible:
		debug_label.text = get_debug_text()
		debug_label.modulate = [Color.WHITE, Color(1.0, 0.85, 0.2), Color(1.0, 0.3, 0.25)][maxi(machine.current, 0)]
