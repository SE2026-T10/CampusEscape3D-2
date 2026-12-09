extends PlayerInteractor
## Release works while looking sideways; a hold-to-use cannot provide this.
func _unhandled_input(event: InputEvent) -> void:
	var rig = _player.get("projection_rig")
	if is_instance_valid(rig) and event.is_action_pressed("interact") and not event.is_echo():
		rig.release_grip()
		cancel_hold()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") and not event.is_echo() and _can_use():
		var disguise := get_tree().get_first_node_in_group("k17_disguise")
		if disguise and (_holding_body(disguise) or find_target() == null) and disguise.try_interact_body():
			cancel_hold()
			get_viewport().set_input_as_handled()
			return
	super(event)

func _holding_body(disguise: Node) -> bool:
	return is_instance_valid(disguise.carried)

func find_target() -> Interactable:
	if is_instance_valid(_player.get("projection_rig")): return null
	return super()

func get_prompt_text() -> String:
	if is_instance_valid(_player.get("projection_rig")):
		return "[E] Thả tay · WASD đẩy màn"
	var disguise := get_tree().get_first_node_in_group("k17_disguise")
	if disguise and (_holding_body(disguise) or focused == null):
		var body_prompt: String = disguise.interaction_prompt()
		if not body_prompt.is_empty():
			return body_prompt
	return super()
