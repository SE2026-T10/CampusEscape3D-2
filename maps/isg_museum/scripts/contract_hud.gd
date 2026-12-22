extends ObjectiveHud

func _ready() -> void:
	mission_visible = false
	super()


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
