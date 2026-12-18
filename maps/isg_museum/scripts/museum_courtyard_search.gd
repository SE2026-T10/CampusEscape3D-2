extends InvestigateState

const CourtyardChase = preload("res://maps/isg_museum/scripts/museum_courtyard_chase.gd")
var stops: Array[Vector3] = []
var sweep_left := 0.0


func enter(actor, previous: int, position: Vector3) -> void:
	stops.clear()
	sweep_left = 0.0
	var base := CourtyardChase.corner(position)
	if previous == GuardStateMachine.CHASE and base.is_finite():
		stops = CourtyardChase.approaches(base)
		if actor.global_position.distance_to(stops[1]) < actor.global_position.distance_to(stops[0]):
			stops.reverse()
	super(actor, previous, position)


func update(actor, perception: GuardPerception, delta: float) -> void:
	if not searching:
		super(actor, perception, delta)
		return
	if sweep_left > 0.0:
		sweep_left -= delta
		if sweep_left > 0.0 and not stops.is_empty() and (actor.has_arrived() or actor.is_stuck()):
			actor.navigate_to(stops.pop_front(), actor.investigate_speed)
		if sweep_left <= 0.0:
			machine.request_transition(GuardStateMachine.PATROL, "courtyard search timed out")
		return
	super(actor, perception, delta)


func _start_search(actor) -> void:
	super(actor)
	if not stops.is_empty():
		sweep_left = search_left
		actor.navigate_to(stops.pop_front(), actor.investigate_speed)
