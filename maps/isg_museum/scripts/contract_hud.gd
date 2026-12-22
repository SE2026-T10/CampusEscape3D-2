extends ObjectiveHud

func _ready() -> void:
	mission_visible = false
	super()


func tool_notice(text: String) -> void:
	show_message(text, Color("#ffdc99"))
	_message_left = 1.5


func get_prompt_text() -> String:
	var player = get_tree().get_first_node_in_group("player")
	if not player or not player.has_method("has_tool"):
		return super()
	var target = player.get_node("Interactor").focused
	var key: bool = target == player.gallery_door
	if target == null or (not key and target != player.escape_window):
		return super()
	var tool: int = player.Tool.KEY if key else player.Tool.ROPE
	if not player.has_tool(tool):
		return "Cần chìa khóa phòng B" if key else "Cần dây thoát hiểm"
	if player.tool_used(tool):
		if not key and not target._blocked_reason().is_empty():
			return target._blocked_reason()
		return super()
	if player.is_carrying():
		return "[Q] Đặt tranh trước khi dùng đồ"
	if player.selected_tool != tool:
		return ("[%d] Chọn chìa khóa" if key else "[%d] Chọn dây") % (player.tool_slots.find(tool) + 1)
	return "[F] Mở khóa" if key else "[F] Buộc dây"


func _update_panel(_objectives: ObjectiveManager) -> void:
	# The dossier owns the checklist. Keep the shared prompts and notifications.
	pass


func _process(delta: float) -> void:
	super(delta)
	var player := get_tree().get_first_node_in_group("player")
	if player and player.modal_active:
		_prompt_box.hide()
		_message.hide()


func notify_assignment() -> void:
	show_message("Đã nhận nhiệm vụ · [V] Vé · [J] Kế hoạch · [K] Nhiệm vụ", Color("#ffdc99"))
	_message_left = 4.0


func _update_prompt(delta: float) -> void:
	super(delta)
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var target = player.get_node("Interactor").focused
	if target and target.has_method("get_open_progress") and not target.is_open:
		_hold_bar.visible = true
		_hold_bar.value = target.get_open_progress()*100
