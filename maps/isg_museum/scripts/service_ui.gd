extends CanvasLayer

signal conversation_started(source: Node3D)
signal conversation_ended(source: Node3D)
const Dialogue := preload("res://maps/isg_museum/scenes/museum_dialogue_ui.tscn")
var dialogue
var _close_left := 0.0

var questions: Array[Dictionary] = []
var saved_map := false
var map_save_hint_pending := false
var question_index := 0
var wrong_count := 0
var cooldown_left := 0.0
var mode := ""
var actor: Node3D
var source: Node3D
var _old_mouse := Input.MOUSE_MODE_CAPTURED
var backdrop: ColorRect
var panel: PanelContainer
var column: VBoxContainer
var title: Label
var message: Label
var question: Label
var answers: GridContainer
var map_canvas: Control
var map_buttons: HBoxContainer
var close_button: Button


func _ready() -> void:
	layer = 16
	add_to_group("museum_service_ui")
	backdrop = ColorRect.new()
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0,0,0,0.5)
	panel = PanelContainer.new()
	add_child(panel)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.92,0.86,0.69)
	style.set_content_margin_all(24)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel",style)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	panel.add_child(column)
	title = _label(26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	message = _label(17)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(message)
	question = _label(22)
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(question)
	dialogue = Dialogue.instantiate()
	add_child(dialogue)
	dialogue.chosen.connect(answer)
	answers = dialogue.answers
	map_buttons = HBoxContainer.new()
	column.add_child(map_buttons)
	for i in 2:
		var button := Button.new()
		button.text = tr("Tầng %d")%(i+1)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(show_floor.bind(i))
		map_buttons.add_child(button)
	map_canvas = preload("res://maps/isg_museum/scripts/service_map_canvas.gd").new()
	map_canvas.custom_minimum_size = Vector2(720,410)
	map_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(map_canvas)
	close_button = Button.new()
	close_button.text = tr("Đóng")
	close_button.pressed.connect(close_panel)
	column.add_child(close_button)
	get_viewport().size_changed.connect(_fit)
	column.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	hide()


func _label(font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",Color(0.15,0.18,0.13))
	return label


func _contract() -> Node:
	return get_tree().get_first_node_in_group("museum_contract")


func _open(next_mode: String, target: Node3D, by: Node3D) -> bool:
	var flow := GameFlow.find(self)
	if visible or not by or flow == null or flow.state != GameStateMachine.State.PLAYING or flow.is_leaving():
		return false
	if by.get("modal_active") or by.get("keypad_active"):
		return false
	var reader := get_tree().get_first_node_in_group("staff_reader")
	if reader and reader.panel.visible:
		return false
	actor = by
	source = target
	mode = next_mode
	actor.set("modal_active", true)
	actor.velocity.x = 0
	actor.velocity.z = 0
	_old_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not flow.state_changed.is_connected(_on_flow_changed):
		flow.state_changed.connect(_on_flow_changed)
	panel.visible = mode in ["map", "ticket"]
	backdrop.visible = panel.visible
	show()
	if not panel.visible:
		dialogue.begin(target, target.get_node("Name"), "NHÂN VIÊN SOÁT VÉ")
		conversation_started.emit(target)
	return true


func open_quiz(target: Node3D, by: Node3D) -> bool:
	var contract := _contract()
	if not contract or not target or not _open("greeting", target, by):
		return false
	if not contract.accepted:
		mode = "notice"
		dialogue.say("Anh vui lòng mang vé tham dự sự kiện đến quầy. Đồng đội của anh đang đợi bên ngoài cửa chính.", false, "[E] Kết thúc")
	elif contract.has_ticket:
		mode = "notice"
		var notice := "Anh có thể lên tầng 2 bằng cả hai cầu thang." if contract.ticket_scanned else "Vé của anh đã được xác thực. Anh nhập 4 số trên vé vào bàn phím cạnh cửa cầu thang tầng 2 nhé."
		dialogue.say(notice, false, "[E] Kết thúc")
	elif cooldown_left > 0:
		_wait_notice()
	else:
		dialogue.say("Xin chào, tôi muốn nhận vé thông hành lên tầng 2.", true)
	return true


func advance_dialogue() -> void:
	match mode:
		"greeting":
			mode = "intro"
			dialogue.say("Vâng, anh vui lòng trả lời một vài câu hỏi để tôi xác nhận thông tin đăng ký nhé.")
		"intro":
			mode = "quiz"
			_build_questions()
			_show_question()
		"notice", "granted", "blocked":
			close_panel()


func _build_questions() -> void:
	questions.clear()
	question_index = 0
	var contract := _contract()
	var fields := ["event", "registrant", "ticket_number", "appointment"]
	var titles := [
		"Anh đăng ký tham dự sự kiện nào?",
		"Vé được đăng ký dưới tên ai?",
		"Anh có thể cho tôi biết số vé của mình không?",
		"Anh đăng ký tham dự vào lúc mấy giờ?",
	]
	for i in fields.size():
		var field: String = fields[i]
		var choices: Array[String] = []
		var correct: String
		if field == "ticket_number":
			correct = contract.ticket_number
			choices.append(correct)
			while choices.size() < 4:
				var number := str(randi_range(1000, 9999))
				if number not in choices:
					choices.append(number)
		else:
			correct = contract.contract_info[field]
			for info in preload("res://maps/isg_museum/scripts/museum_contract.gd").CONTRACTS:
				choices.append(info[field])
		choices.shuffle()
		questions.append({"question": tr(titles[i]), "answers": choices, "correct": choices.find(correct)})


func _show_question(feedback := "") -> void:
	var info: Dictionary = questions[question_index]
	dialogue.ask(info.question, info.answers, question_index + 1, wrong_count, feedback)


func _wait_notice() -> void:
	mode = "blocked"
	_close_left = 3.5
	dialogue.say("Có vẻ thông tin đăng ký của anh đang gặp vấn đề. Anh vui lòng quay lại sau ít phút.", false)
	_update_wait_hint()


func _update_wait_hint() -> void:
	dialogue.hint.text = tr("Thử lại sau %d giây     [E] Rời quầy") % ceili(cooldown_left)


func answer(index: int) -> void:
	if not visible or mode != "quiz" or cooldown_left > 0 or index < 0 or index >= 4:
		return
	var contract := _contract()
	if not contract or not contract.accepted or contract.has_ticket:
		return
	if index != questions[question_index].correct:
		wrong_count += 1
		if wrong_count >= 3:
			cooldown_left = 30.0
			_wait_notice()
		else:
			_show_question("Thông tin chưa khớp. Anh vui lòng kiểm tra lại.")
		return
	question_index += 1
	if question_index < questions.size():
		_show_question()
		return
	mode = "granted"
	contract.grant_ticket()
	dialogue.say("Vé của anh đã được xác thực. Anh nhập 4 số trên vé vào bàn phím cạnh cửa cầu thang tầng 2 nhé.", false, "Đã lưu vé  ·  [V] Xem lại khi rời quầy     [E] Kết thúc")


func open_ticket(by: Node3D) -> bool:
	var contract := _contract()
	if not contract or not contract.accepted or not _open("ticket", null, by):
		return false
	var info: Dictionary = contract.contract_info
	message.show()
	title.text = tr("VÉ THAM DỰ SỰ KIỆN")
	if contract.ticket_scanned:
		message.text = tr("ĐÃ XÁC THỰC · Đã mở khóa cửa thang A và B.")
	elif contract.has_ticket:
		message.text = tr("ĐÃ XÁC THỰC · Nhập 4 số trên vé vào bàn phím cạnh cửa thang tầng 2.")
	else:
		message.text = tr("Chưa xác thực · Đến quầy dịch vụ để nhận quyền lên tầng 2.")
	question.text = tr("Sự kiện    %s\nNgười đăng ký    %s\nSố vé    %s\nGiờ tham dự    %s") % [info.event, info.registrant, contract.ticket_number, info.appointment]
	question.show()
	map_buttons.hide()
	map_canvas.hide()
	_fit()
	return true


func open_map(target: Node3D, by: Node3D) -> bool:
	if not _open("map",target,by):
		return false
	title.text = tr("BẢN ĐỒ BẢO TÀNG")
	question.hide()
	map_buttons.show()
	map_canvas.show()
	if target != null and not saved_map:
		save_map()
		map_save_hint_pending = true
	show_floor(0)
	_fit()
	return true


func show_floor(index: int) -> void:
	map_canvas.floor_index = index
	message.text = tr("▣ Cửa vé     ↗ Lối thoát") if index == 1 else ""
	message.visible = index == 1
	for i in 2:
		(map_buttons.get_child(i) as Button).disabled = i == index


func save_map() -> void:
	saved_map = true


func close_panel() -> void:
	if not visible:
		return
	hide()
	if mode == "map" and map_save_hint_pending:
		map_save_hint_pending = false
		var level := get_tree().current_scene
		var hud := level.get_node_or_null("ObjectiveHud") if level else null
		if hud:
			hud.show_message(tr("Đã lưu bản đồ · Nhấn [M] để mở lại"), Color("#ffdc99"))
	if dialogue.visible:
		dialogue.finish()
		if is_instance_valid(source):
			conversation_ended.emit(source)
	if is_instance_valid(actor):
		actor.set("modal_active", false)
	var flow := GameFlow.find(self)
	if flow and flow.state == GameStateMachine.State.PLAYING and not flow.is_leaving():
		Input.mouse_mode = _old_mouse
	actor = null
	source = null
	mode = ""
	_close_left = 0
	question_index = 0
	questions.clear()


func _exit_tree() -> void:
	dialogue.finish()
	if visible and is_instance_valid(actor):
		actor.set("modal_active", false)


func _on_flow_changed(_from: int, to: int) -> void:
	if to != GameStateMachine.State.PLAYING:
		close_panel()


func _process(delta: float) -> void:
	if cooldown_left > 0:
		cooldown_left = maxf(0, cooldown_left - delta)
		if cooldown_left <= 0:
			wrong_count = 0
			if mode == "blocked":
				close_panel()
		elif mode == "blocked":
			_update_wait_hint()
	if not visible:
		return
	var flow := GameFlow.find(self)
	if flow == null or flow.state != GameStateMachine.State.PLAYING or flow.is_leaving() \
			or not is_instance_valid(actor) or (mode not in ["map", "ticket"] and not is_instance_valid(source)) \
			or (is_instance_valid(source) and actor.global_position.distance_to(source.global_position) > 3.2):
		close_panel()
		return
	if _close_left > 0:
		_close_left -= delta
		if _close_left <= 0:
			close_panel()


func _fit() -> void:
	if not is_inside_tree() or not visible or not panel.visible:
		return
	var view := get_viewport().get_visible_rect().size
	column.custom_minimum_size.x = minf(720 if mode == "map" else 650,view.x-72)
	map_canvas.custom_minimum_size.x = column.custom_minimum_size.x
	map_canvas.custom_minimum_size.y = minf(410,view.y-200)
	panel.size = panel.get_combined_minimum_size()
	panel.position = (view-panel.size)/2


func _input(event: InputEvent) -> void:
	var key := KEY_NONE
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.physical_keycode if event.physical_keycode else event.keycode
	if not visible:
		return
	if event.is_action_pressed("pause"):
		close_panel()
	elif dialogue.visible:
		if event.is_action_pressed("interact"):
			advance_dialogue()
		elif key >= KEY_1 and key <= KEY_4:
			answer(key - KEY_1)
	elif event.is_action_pressed("interact") or (mode == "map" and key == KEY_M) or (mode == "ticket" and key == KEY_V):
		close_panel()
	if event is InputEventKey or event is InputEventAction or event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
