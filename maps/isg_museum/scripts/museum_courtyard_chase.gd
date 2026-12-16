extends ChaseState

const RETRY_TIME := 0.75
var retry_left := 0.0
var last_position := Vector3.ZERO
var alternate := false
var detouring := false

static func corner(point: Vector3) -> Vector3:
	if point.y > 0.8 or point.x < 12.15 or point.x > 23.85 or point.z < 9.15 or point.z > 20.85:
		return Vector3.INF
	var base := Vector3(14 if point.x < 18 else 22, 0, 11 if point.z < 15 else 19)
	return base if absf(point.x - base.x) <= 2.0 and absf(point.z - base.z) <= 2.0 else Vector3.INF


static func approaches(base: Vector3) -> Array[Vector3]:
	var sx := 1.0 if base.x < 18 else -1.0
	var sz := 1.0 if base.z < 15 else -1.0
	return [base + Vector3(-sx * 1.25, 0, sz * 1.25), base + Vector3(sx * 1.25, 0, -sz * 1.25)]


func enter(actor, previous: int, point: Vector3) -> void:
	super(actor, previous, point)
	last_position = actor.global_position
	retry_left = 0.0
	alternate = false
	detouring = false


func update(actor, perception: GuardPerception, delta: float) -> void:
	var sighting := perception.sighting_position
	var base := corner(sighting)
	if not perception.can_see_player or not perception.has_sighting_position or not base.is_finite():
		if detouring:
			detouring = false
			if perception.can_see_player and perception.has_sighting_position:
				target = sighting
			actor.navigate_to(target, actor.chase_speed)
		super(actor, perception, delta)
		return
	time_since_seen = 0.0
	retry_left -= delta
	if retry_left > 0.0 and target.distance_to(sighting) <= REPATH_DISTANCE:
		return
	var stalled: bool = actor.global_position.distance_to(last_position) < 0.2
	if stalled and retry_left <= 0.0:
		alternate = not alternate
	target = sighting
	var goal := sighting
	var map: RID = actor.get_world_3d().navigation_map
	var options := approaches(base)
	var my_length := _length(map, actor.global_position, sighting)
	var lead: Guard = actor
	var lead_length := my_length
	for other: Guard in actor.get_tree().get_nodes_in_group("guards"):
		if other == actor or not other.machine or other.machine.current != GuardStateMachine.CHASE:
			continue
		if not other.vision or not other.vision.can_see_target or corner(other.vision.last_known_position) != base:
			continue
		var length := _length(map, other.global_position, sighting)
		if length < lead_length or (is_equal_approx(length, lead_length) and other.name < lead.name):
			lead = other
			lead_length = length
	if lead != actor:
		var first := _length(map, lead.global_position, options[0])
		var second := _length(map, lead.global_position, options[1])
		goal = options[1 if first <= second else 0]
		if actor.global_position.distance_to(goal) < 0.75:
			goal = sighting
	elif stalled and alternate and retry_left <= 0.0 and not actor.has_arrived():
		goal = options[0] if _length(map, actor.global_position, options[0]) < _length(map, actor.global_position, options[1]) else options[1]
	detouring = goal != sighting
	actor.navigate_to(goal, actor.chase_speed)
	last_position = actor.global_position
	retry_left = RETRY_TIME


static func _length(map: RID, from: Vector3, to: Vector3) -> float:
	var path := NavigationServer3D.map_get_path(map, from, to, true)
	if path.is_empty() or Vector2(path[-1].x - to.x, path[-1].z - to.z).length() > 0.55:
		return INF
	var result := 0.0
	for i in range(1, path.size()):
		result += path[i - 1].distance_to(path[i])
	return result
