extends Node3D

## The inherited test scene uses the same map and mission. Remove guards before
## any child enters the tree: no AI, bodies, hearing or navigation agents remain.
func _enter_tree() -> void:
	add_to_group("k17_no_guards")
	var manager := get_node("Gameplay/ObjectiveManager") as ObjectiveManager
	var entries := manager.objectives.duplicate(true)
	for index in range(entries.size() - 1, -1, -1):
		if entries[index].id == K17MissionController.UNIFORM:
			entries.remove_at(index)
		elif entries[index].id == K17MissionController.FILE:
			entries[index].requires = [K17MissionController.VAULT]
	manager.objectives = entries
	var guards := get_node("Guards")
	for guard in guards.get_children():
		guards.remove_child(guard)
		guard.free()
