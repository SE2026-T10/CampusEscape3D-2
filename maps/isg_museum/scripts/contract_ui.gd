extends CanvasLayer

signal conversation_started(source: Node3D)
signal conversation_ended(source: Node3D)

const INK := Color("#39291d")
const MOSS := Color("#52643c")
const COPPER := Color("#86512d")
const Dialogue := preload("res://maps/isg_museum/scenes/museum_dialogue_ui.tscn")

class ArtifactIcon extends Control:
	var kind := "painting"
	func _draw() -> void:
		draw_style_box(_paper(),Rect2(Vector2.ZERO,size))
		draw_set_transform(Vector2(0,4), 0, Vector2.ONE * 0.53)
		var ink := Color(.38,.24,.12)
		var silver := Color(.62,.7,.76)
		match kind:
			"bust":
				draw_circle(Vector2(45,27),16,Color(.78,.78,.7))
				draw_rect(Rect2(34,40,22,16),Color(.7,.7,.63))
				draw_colored_polygon(PackedVector2Array([Vector2(35,48),Vector2(55,48),Vector2(70,68),Vector2(20,68)]),Color(.78,.78,.7))
				draw_rect(Rect2(18,68,54,7),ink)
			"watch":
				draw_arc(Vector2(45,15),7,0,TAU,20,ink,3)
				draw_circle(Vector2(45,47),26,Color(.75,.56,.2))
				draw_circle(Vector2(45,47),21,Color(.95,.91,.75))
				draw_line(Vector2(45,47),Vector2(45,31),ink,3)
				draw_line(Vector2(45,47),Vector2(57,54),ink,3)
			"scroll":
				draw_rect(Rect2(22,20,46,48),Color(.94,.88,.7))
				draw_arc(Vector2(24,44),23,PI/2,PI*1.5,20,ink,4)
				draw_line(Vector2(31,34),Vector2(60,34),ink,2)
				draw_line(Vector2(31,45),Vector2(60,45),ink,2)
			"bird":
				_draw_oval(Vector2(44,48),Vector2(18,12),Color(.6,.4,.15))
				draw_colored_polygon(PackedVector2Array([Vector2(43,45),Vector2(15,17),Vector2(30,52)]),ink)
				draw_colored_polygon(PackedVector2Array([Vector2(45,44),Vector2(70,15),Vector2(61,53)]),ink)
				draw_circle(Vector2(58,34),8,Color(.6,.4,.15))
				draw_line(Vector2(40,58),Vector2(36,71),ink,3)
				draw_line(Vector2(49,58),Vector2(53,71),ink,3)
			"medal":
				draw_colored_polygon(PackedVector2Array([Vector2(28,9),Vector2(39,9),Vector2(52,42),Vector2(41,42)]),Color(.15,.3,.65))
				draw_colored_polygon(PackedVector2Array([Vector2(51,9),Vector2(62,9),Vector2(48,42),Vector2(38,42)]),Color(.1,.25,.5))
				draw_circle(Vector2(45,54),22,silver)
				draw_arc(Vector2(45,54),17,0,TAU,32,ink,2)
				draw_string(ThemeDB.fallback_font,Vector2(38,61),"★",HORIZONTAL_ALIGNMENT_LEFT,-1,20,ink)
			_:
				draw_rect(Rect2(12,17,66,52),ink)
				draw_rect(Rect2(17,22,56,42),Color(.43,.62,.72))
				draw_circle(Vector2(59,33),7,Color(.95,.78,.3))
				draw_colored_polygon(PackedVector2Array([Vector2(17,62),Vector2(34,36),Vector2(49,56),Vector2(61,42),Vector2(73,62)]),Color(.24,.4,.23))
	func _draw_oval(at: Vector2,radius: Vector2,colour: Color) -> void:
		var points := PackedVector2Array()
		for i in 32:
			points.append(at+Vector2(cos(i*TAU/32),sin(i*TAU/32))*radius)
		draw_colored_polygon(points,colour)
	func _paper() -> StyleBoxFlat:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(.9,.85,.73)
		style.set_corner_radius_all(5)
		return style

var panel: PanelContainer
var result_panel: PanelContainer
var content: VBoxContainer
var _buttons: HBoxContainer
var dialogue
var page := 0
var _actor: Node3D
var _step := 0
var _reply_left := 0.0
var _scroll: ScrollContainer
var restart_button: Button
var _backdrop: ColorRect
var _source: Node3D
var _old_mouse := Input.MOUSE_MODE_CAPTURED
var _is_result := false


func _ready() -> void:
	add_to_group("museum_contract_ui")
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_backdrop = ColorRect.new()
	add_child(_backdrop)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(.025,.03,.04,.7)
	panel = PanelContainer.new()
	add_child(panel)
	result_panel = panel
	var style := StyleBoxFlat.new()
	style.bg_color = Color(.95,.9,.77)
	style.set_content_margin_all(26)
	style.shadow_size = 15
	style.shadow_color = Color(0,0,0,.6)
	panel.add_theme_stylebox_override("panel",style)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation",12)
	panel.add_child(outer)
	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",10)
	scroll.add_child(content)
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation",12)
	outer.add_child(_buttons)
	dialogue = Dialogue.instantiate()
	add_child(dialogue)
	get_viewport().size_changed.connect(_fit)
	content.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	hide()
	_connect.call_deferred()
	var documents = preload("res://maps/isg_museum/scripts/museum_document_bar.gd").new()
	documents.name = &"MuseumDocumentBar"
	documents.sheets = self
	get_parent().add_child.call_deferred(documents)


func _connect() -> void:
	_contract().ended.connect(show_result)
	_contract().changed.connect(_refresh_page, CONNECT_DEFERRED)
	GameFlow.find(self).state_changed.connect(func(_from: int,to: int):
		if to != GameStateMachine.State.PLAYING and not _is_result:
			close_sheet())


func _contract():
	return get_tree().get_first_node_in_group("museum_contract")


func _clear() -> void:
	for child in content.get_children():
		child.free()
	for child in _buttons.get_children():
		_buttons.remove_child(child)
		child.queue_free()


func _label(text: String, font_size := 20) -> Label:
	var item := Label.new()
	item.text = text
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size",font_size)
	item.add_theme_color_override("font_color",Color(.2,.15,.1))
	content.add_child(item)
	return item


func _button(text: String,action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 42
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	_buttons.add_child(button)
	return button


func _can_open() -> bool:
	var player := get_tree().get_first_node_in_group("player")
	var flow := GameFlow.find(self)
	if visible or not player or not flow or flow.state != GameStateMachine.State.PLAYING or flow.is_leaving():
		return false
	if player.keypad_active or player.modal_active:
		return false
	var reader := get_tree().get_first_node_in_group("staff_reader")
	return not reader or not reader.panel.visible


func talk_to_teammate(npc: Node3D) -> bool:
	if not _can_open():
		return false
	_source = npc
	_step = 0
	_is_result = false
	panel.hide()
	_backdrop.hide()
	_open()
	dialogue.begin(npc, npc.get_node("Label"), "ĐỒNG ĐỘI")
	if _contract().accepted:
		dialogue.say("Nhớ xem lại kế hoạch bằng phím J. Cẩn thận đấy!", false, "[E] Kết thúc")
	else:
		dialogue.say("Cuối cùng mày cũng đến. Đây là vé tham dự sự kiện, danh sách những món đồ cần lấy và bản kế hoạch.")
	conversation_started.emit(npc)
	return true


func advance_dialogue() -> void:
	if not dialogue.visible:
		return
	if _contract().accepted:
		close_sheet()
		return
	_step += 1
	if _step == 1:
		dialogue.say("Nhớ kỹ thông tin trên vé. Bọn tiếp đón sẽ hỏi đấy.", false, "[E] Nhận nhiệm vụ     [Esc] Rời đi")
	else:
		dialogue.say("OK!", true, "[E] Kết thúc     [K] Xem nhiệm vụ")
		_contract().accept_contract()
		_reply_left = 1.2


func open_contract(index := 0) -> bool:
	if not _contract().accepted or not _can_open():
		return false
	_is_result = false
	_backdrop.show()
	panel.show()
	_open()
	show_page(index)
	return true


func _rule() -> void:
	var rule := ColorRect.new()
	rule.color = Color("#b99b6a")
	rule.custom_minimum_size.y = 1
	content.add_child(rule)


func _field(parent: Container, text: String, width: float, ink: Color, font_size := 17) -> Label:
	var item := Label.new()
	item.text = text
	item.custom_minimum_size.x = width
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", ink)
	parent.add_child(item)
	return item


func show_page(index: int) -> void:
	if not visible or _is_result or dialogue.visible:
		return
	page = clampi(index, 0, 1)
	_clear()
	_scroll.scroll_vertical = 0
	var title := HBoxContainer.new()
	content.add_child(title)
	var heading := _field(title, tr("NHIỆM VỤ") if page == 0 else tr("KẾ HOẠCH HÀNH ĐỘNG"), 0, INK, 24)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rule()
	if page == 0:
		_draw_dossier()
		_button(tr("Đóng [K]"), close_sheet)
	else:
		_draw_plan()
		_button(tr("Đóng [J]"), close_sheet)
	_fit()


func _draw_dossier() -> void:
	var contract = _contract()
	var found: Array = contract.collected_ids()
	var count := 0
	for id in contract.selected_ids:
		if id in found:
			count += 1
	_label(tr("DANH SÁCH HIỆN VẬT     %d / %d") % [count, contract.selected_ids.size()], 17)
	for id in contract.selected_ids:
		var item: Dictionary = contract.catalog[id]
		var done: bool = id in found
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		content.add_child(row)
		var mark := _field(row, "✓" if done else "□", 26, MOSS if done else COPPER, 24)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var icon := ArtifactIcon.new()
		icon.kind = item.icon
		icon.custom_minimum_size = Vector2(48, 48)
		row.add_child(icon)
		var ink := MOSS if done else INK
		var name_label := _field(row, tr(item.name), 0, ink, 18)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_field(row, tr(item.room), 0, ink)


func _draw_plan() -> void:
	var player := get_parent().get_node("Player")
	var key_slot: int = player.slot_number(player.Tool.KEY)
	var rope_slot: int = player.slot_number(player.Tool.ROPE)
	var retreat := tr("Có một cuộn dây trong kho phụ tầng 1. Cần có dây để rời bảo tàng.")
	if player.escape_window.rope_attached:
		retreat = tr("Dây đã buộc ở cửa sổ phòng tập kết tầng 2. Cắt đuôi bảo vệ rồi nhấn E để thoát.")
	elif rope_slot:
		retreat = tr("Tại cửa sổ phòng tập kết tầng 2, nhấn [%d] chọn dây, F buộc dây rồi E để thoát.") % rope_slot
	var key_hint := tr("Chìa khóa phòng B và manh mối về mật mã kho phụ nằm trong phòng nhân viên.")
	if player.gallery_door.unlocked:
		key_hint += " " + tr("Phòng B đã mở khóa.")
	elif key_slot:
		key_hint += " " + tr("Nhấn [%d] chọn chìa khóa rồi F để mở khóa phòng B.") % key_slot
	var entries := [
		["TIẾP CẬN", "Rẽ phải tới quầy dịch vụ để xác thực vé. Tại cửa cầu thang tầng 2, nhập 4 số trên vé [V] vào bàn phím cạnh cửa."],
		["CHUẨN BỊ RÚT LUI", retreat],
		["PHÒNG NHÂN VIÊN", key_hint],
		["LƯU Ý", "Hạn chế gây chú ý. Một số hiện vật có thể được bảo vệ bằng báo động."],
	]
	if "t2" in _contract().selected_ids:
		entries[3][1] = tr(entries[3][1]) + tr(" Tranh lớn T2 chỉ được tính sau khi đưa tới điểm tập kết.")
	for i in entries.size():
		_label("0%d    %s" % [i+1, tr(entries[i][0])], 16).add_theme_color_override("font_color", COPPER)
		_label(tr(entries[i][1]), 18)
	var service := get_tree().get_first_node_in_group("museum_service_ui")
	if service and service.saved_map:
		_label(tr("[M] Mở bản đồ"), 16).add_theme_color_override("font_color", COPPER)


func _refresh_page() -> void:
	if visible and not _is_result and not dialogue.visible:
		show_page(page)


func show_result(summary: Dictionary) -> void:
	close_sheet()
	_is_result = true
	# This terminal card replaces the shared caught countdown and gameplay prompts.
	for hud in ["StealthHud", "ObjectiveHud", "CarryHud"]:
		get_parent().get_node(hud).hide()
	panel.show()
	_backdrop.show()
	_clear()
	_scroll.scroll_vertical = 0
	var style := panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = MenuStyle.PANEL
	style.set_border_width_all(0)
	style.set_corner_radius_all(12)
	var success: bool = summary.success
	MissionResultPanel.header(content, MissionResultPanel.map_title(self), success)
	if not success:
		content.add_child(MissionResultPanel.text(tr(summary.reason)))
		if not summary.missing.is_empty():
			var missing := PackedStringArray()
			for id in summary.missing.slice(0, 3):
				missing.append("• " + tr(_contract().catalog[id].name))
			var missing_label := MissionResultPanel.text("\n".join(missing), 16)
			missing_label.name = "MissingItems"
			content.add_child(missing_label)
	var seconds := int(summary.time)
	MissionResultPanel.stat(content, tr("Time played"), "%02d:%02d" % [seconds / 60, seconds % 60])
	MissionResultPanel.stat(content, tr("Bị bắt"), tr("%d times") % summary.catches)
	if not summary.required.is_empty():
		MissionResultPanel.stat(content, tr("Hiện vật theo hợp đồng"),
			"%d/%d" % [summary.required.size() - summary.missing.size(), summary.required.size()])
		var lines := PackedStringArray()
		for id in summary.required:
			var mark := "✕" if id in summary.missing else "✓"
			lines.append("%s  %s" % [mark, tr(_contract().catalog[id].name)])
		MissionResultPanel.details(content, MissionResultPanel.text("\n".join(lines), 16))
	restart_button = MissionResultPanel.action(_buttons, tr("Restart level"), func(): GameFlow.find(self).restart())
	MissionResultPanel.action(_buttons, tr("Main menu"), func(): GameFlow.find(self).go_to_main_menu())
	_open()
	panel.modulate.a = 0.0
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.2)
	restart_button.grab_focus()


func _open() -> void:
	_old_mouse = Input.mouse_mode
	_actor = get_tree().get_first_node_in_group("player")
	_actor.modal_active = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	_fit()


func close_sheet() -> void:
	if not visible:
		return
	hide()
	if dialogue.visible:
		dialogue.finish()
		if is_instance_valid(_source):
			conversation_ended.emit(_source)
	var player := get_tree().get_first_node_in_group("player")
	if player:
		player.modal_active = false
	var flow := GameFlow.find(self)
	if flow and flow.state == GameStateMachine.State.PLAYING and not flow.is_leaving():
		Input.mouse_mode = _old_mouse
		if _step == 2 and _contract().accepted:
			get_parent().get_node("ObjectiveHud").notify_assignment()
	_source = null
	_step = 0
	_reply_left = 0


func _exit_tree() -> void:
	if is_instance_valid(dialogue):
		dialogue.finish()
	if visible and is_instance_valid(_actor):
		_actor.modal_active = false


func _fit() -> void:
	if not is_inside_tree() or not visible or not panel.visible:
		return
	var view := get_viewport().get_visible_rect().size
	if _is_result:
		content.custom_minimum_size.x = 0
		panel.size = Vector2(minf(520, view.x - 48), minf(content.get_combined_minimum_size().y + 128, view.y - 40))
	else:
		content.custom_minimum_size.x = minf(720, view.x - 100) - 52
		var document_height := 400.0 if page == 0 else 500.0
		panel.size = Vector2(minf(760, view.x - 80), minf(document_height, view.y - 60))
	panel.position = (view - panel.size) / 2


func _process(delta: float) -> void:
	if not visible:
		return
	if _is_result:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if dialogue.visible:
		if not is_instance_valid(_source) or not is_instance_valid(_actor) or _source.global_position.distance_to(_actor.global_position) > 3.5:
			close_sheet()
		elif _reply_left > 0:
			_reply_left -= delta
			if _reply_left <= 0:
				close_sheet()


func _input(event: InputEvent) -> void:
	if not visible or _is_result:
		return
	if event.is_action_pressed("pause"):
		close_sheet()
	elif dialogue.visible:
		if event.is_action_pressed("interact"):
			advance_dialogue()
		elif event.is_action_pressed("toggle_mission") and _step == 2:
			close_sheet()
			open_contract()
	elif event.is_action_pressed("interact"):
		close_sheet()
	if event is InputEventKey or event is InputEventAction or event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
