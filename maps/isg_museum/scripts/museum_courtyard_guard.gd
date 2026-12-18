extends Guard

const CourtyardChase = preload("res://maps/isg_museum/scripts/museum_courtyard_chase.gd")
const CourtyardSearch = preload("res://maps/isg_museum/scripts/museum_courtyard_search.gd")


func _create_machine() -> void:
	machine = GuardStateMachine.new(self, PatrolState.new(), CourtyardSearch.new(), CourtyardChase.new())
	machine.transitioned.connect(func(from, to, reason): ai_state_changed.emit(from, to, reason))
