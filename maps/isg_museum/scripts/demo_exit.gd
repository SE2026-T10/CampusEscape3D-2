extends Interactable

## ObjectiveHud automatically displays feedback from this signal.
signal rejected(reason: String)
var rope_attached := false


func attach_rope(by: Node) -> bool:
	if rope_attached or not can_interact(by) or not ObjectiveManager.find(self).is_completed(&"take_rope"):
		return false
	rope_attached = true
	return true


func get_prompt(_by: Node) -> String:
	var reason := _blocked_reason()
	if not reason.is_empty():
		return reason
	var contract = get_tree().get_first_node_in_group("museum_contract")
	if not contract.accepted:
		return "Thoát khi chưa nhận nhiệm vụ"
	var missing: int = contract.report().missing.size()
	return "Thoát khi thiếu %d món" % missing if missing else prompt


func _on_interact(_by: Node) -> bool:
	var reason := _blocked_reason()
	if reason != "":
		rejected.emit(reason)
		return false
	var objectives := ObjectiveManager.find(self)
	objectives.record_escape_route(&"museum_rope", "Dây thoát bảo tàng")
	var contract := get_tree().get_first_node_in_group("museum_contract")
	var failure: String = contract.exit_failure()
	if not failure.is_empty():
		return GameFlow.find(self).fail(failure)
	return objectives.complete(&"escape")


func _blocked_reason() -> String:
	var flow := GameFlow.find(self)
	if flow == null or flow.state != GameStateMachine.State.PLAYING:
		return "Lối thoát chưa sẵn sàng"
	var objectives := ObjectiveManager.find(self)
	if objectives == null or objectives.get_state(&"escape") != ObjectiveManager.State.ACTIVE:
		return "Lối thoát chưa sẵn sàng"
	if not objectives.is_completed(&"take_rope"):
		return "Cần dây"
	if not rope_attached:
		return "Buộc dây bằng F"
	var director := StealthDirector.find(self)
	if director != null and director.status in [StealthDirector.Status.SPOTTED,
			StealthDirector.Status.CHASE, StealthDirector.Status.CAUGHT]:
		return "Cắt đuôi bảo vệ"
	# Check the guards too: the director's aggregate can lag by one frame.
	for guard in get_tree().get_nodes_in_group("guards"):
		if guard.vision != null and guard.vision.can_see_target:
			return "Tránh tầm nhìn"
		if guard.machine != null and guard.machine.current == GuardStateMachine.CHASE:
			return "Cắt đuôi bảo vệ"
	return ""
