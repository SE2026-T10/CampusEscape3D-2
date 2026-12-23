class_name GameMenus
extends CanvasLayer

## The in-level menus, shown according to GameFlow's state:
##   - PAUSED: pause panel with Resume / Restart level / Main menu, and the controls
##   - WIN: result panel with the time and catches, Play again / Main menu
##   - FAILED: a reason and Retry checkpoint / Restart / Main menu
## Runs while the tree is paused (PROCESS_MODE_ALWAYS). Keyboard works too:
## the first button has focus, and Enter or Space presses it.
## Panels fade in; the win title pops in. Buttons click and tick on hover
## (MenuStyle); pause, resume and victory sounds come from AudioDirector.

var controls_preview: Label
var _controls_card: PanelContainer
var _control_columns: HBoxContainer
static var _hint_shown := {}
var _hint_level: StringName
var _hint_remaining := 5.0
var _instruction_hint: Label
var controls_held := false
var _capture_hint: Label
var _hidden_hud: Array[CanvasLayer] = []
var pause_panel: Control
var pause_guide_button: Button
var confirm_button: Button
var cancel_button: Button
var _pause_child: Control
var _pause_return_focus: Button
var _pause_box: VBoxContainer
## The line under the title on the win screen (the Expanded Library sets its own).
@export var win_message := "Bạn đã hoàn thành nhiệm vụ và thoát an toàn."

var failure_panel: Control
var retry_checkpoint_button: Button
var _failure_reason: Label
var win_panel: Control
var resume_button: Button
var restart_button: Button
var pause_menu_button: Button
## Expansion Phase 7: Settings in the pause menu.
var settings_button: Button
var settings_panel: SettingsPanel
var play_again_button: Button
var win_menu_button: Button

## The win screen title (it pops in when the screen opens).
var win_title: Label

var _pause_time: Label
var _result_details: Label
var _details_button: Button
var _win_stats: Label
var _win_catches: Label
var _failure_time: Label
var _failure_catches: Label
var _failure_objectives: Label
var _failure_restart: Button
var _win_objectives: Label


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	pause_panel = _overlay(Color(0, 0, 0, 0.55))
	var box := MenuStyle.centred_panel(pause_panel)
	_pause_box = box
	box.add_child(MenuStyle.title(tr("PAUSED"), 36, MenuStyle.ACCENT))
	box.add_child(MenuStyle.label(MissionResultPanel.map_title(self), 18))
	_pause_time = MenuStyle.label("", 16)
	box.add_child(_pause_time)
	resume_button = _add_button(box, tr("Resume"), func(): _flow().resume())
	pause_guide_button = _add_button(box, tr("Hướng dẫn"), _open_pause_guide)
	settings_button = _add_button(box, tr("Settings"), open_settings)
	restart_button = _add_button(box, tr("Restart level"), func(): _confirm_leave(true))
	pause_menu_button = _add_button(box, tr("Main menu"), func(): _confirm_leave(false))
	box.add_child(MenuStyle.label(tr("Esc / P · Tiếp tục"), 14))

	win_panel = _overlay(Color(0.02, 0.04, 0.07, 0.65))
	var win_box := MenuStyle.centred_panel(win_panel)
	win_box.custom_minimum_size.x = 476
	win_title = MissionResultPanel.header(win_box, MissionResultPanel.map_title(self), true)
	win_box.add_child(MissionResultPanel.text(tr(win_message), 16))
	_win_stats = MissionResultPanel.stat(win_box, tr("Time played"), "")
	_win_catches = MissionResultPanel.stat(win_box, tr("Bị bắt"), "")
	_win_objectives = MissionResultPanel.stat(win_box, tr("Mục tiêu"), "")
	_result_details = MissionResultPanel.text("", 16)
	_details_button = MissionResultPanel.details(win_box, _result_details)
	var win_actions := MissionResultPanel.actions(win_box)
	play_again_button = MissionResultPanel.action(win_actions, tr("Restart level"), func(): _flow().restart())
	win_menu_button = MissionResultPanel.action(win_actions, tr("Main menu"), func(): _flow().go_to_main_menu())
	failure_panel = _overlay(Color(0.02, 0.04, 0.07, 0.65))
	var failure_box := MenuStyle.centred_panel(failure_panel)
	failure_box.custom_minimum_size.x = 476
	MissionResultPanel.header(failure_box, MissionResultPanel.map_title(self), false)
	_failure_reason = MissionResultPanel.text("", 18)
	failure_box.add_child(_failure_reason)
	_failure_time = MissionResultPanel.stat(failure_box, tr("Time played"), "")
	_failure_catches = MissionResultPanel.stat(failure_box, tr("Bị bắt"), "")
	_failure_objectives = MissionResultPanel.stat(failure_box, tr("Mục tiêu"), "")
	retry_checkpoint_button = _add_button(failure_box, tr("Thử lại từ điểm lưu"), func(): _flow().retry_checkpoint())
	var failure_actions := MissionResultPanel.actions(failure_box)
	_failure_restart = MissionResultPanel.action(failure_actions, tr("Restart level"), func(): _flow().restart())
	MissionResultPanel.action(failure_actions, tr("Main menu"), func(): _flow().go_to_main_menu())
	settings_panel = SettingsPanel.new()
	add_child(settings_panel)
	settings_panel.closed.connect(func():
		_pause_box.show()
		settings_button.grab_focus())
	_controls_card = PanelContainer.new()
	_controls_card.theme = preload("res://shared/resources/ui/campus_theme.tres")
	_controls_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_controls_card)
	var guide := VBoxContainer.new()
	_controls_card.add_child(guide)
	guide.add_child(MenuStyle.title(tr("Điều khiển"), 19, MenuStyle.ACCENT))
	_control_columns = HBoxContainer.new()
	_control_columns.add_theme_constant_override("separation", 18)
	guide.add_child(_control_columns)
	guide.add_child(MenuStyle.label(tr("Thả Tab để đóng"), 13))
	# Keep the plain-text representation available to existing QA tools.
	controls_preview = Label.new()
	controls_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_preview.self_modulate.a = 0.0
	add_child(controls_preview)
	controls_preview.hide()
	_controls_card.hide()
	if OS.has_feature("web"):
		_capture_hint = MenuStyle.label(tr("Nhấp để xoay góc nhìn"), 16)
		_capture_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_capture_hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_capture_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
		# Keep the hint clear of the alert bar and the signs above the entrance.
		_capture_hint.set_anchor(SIDE_BOTTOM, 0.28, true)
		_capture_hint.set_anchor(SIDE_TOP, 0.28, true)
		var hint_style := StyleBoxFlat.new()
		hint_style.bg_color = Color(0.06, 0.09, 0.12, 0.86)
		hint_style.set_corner_radius_all(6)
		hint_style.content_margin_left = 10
		hint_style.content_margin_right = 10
		hint_style.content_margin_top = 4
		hint_style.content_margin_bottom = 4
		_capture_hint.add_theme_stylebox_override("normal", hint_style)
		_capture_hint.hide()
		add_child(_capture_hint)

	_connect_flow.call_deferred()


func _input(event: InputEvent) -> void:
	if settings_panel and settings_panel.visible and event.is_action_pressed("pause") and not event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(_pause_child) and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		_close_pause_child()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_released("show_controls") and controls_held:
		_hide_controls()
	elif event.is_action_pressed("show_controls") and not event.is_echo() and _can_show_controls():
		controls_held = true
		controls_preview.text = tr("ĐIỀU KHIỂN\n\n") + get_controls_text().replace(" · ", "\n") + tr("\n\nThả Tab để đóng")
		_build_controls_card()
		controls_preview.show()
		_controls_card.show()
		_position_controls_card.call_deferred()
		get_viewport().set_input_as_handled()


func _open_pause_guide() -> void:
	var box := _open_pause_child(pause_guide_button, tr("Hướng dẫn"))
	var bindings := get_controls_text()
	load("res://shared/scripts/ui/guide_panel.gd").add_tabs(box, bindings, bindings.contains("1–"), false)
	_add_button(box, tr("Back"), _close_pause_child).grab_focus()


func _open_pause_child(source: Button, title: String) -> VBoxContainer:
	_pause_return_focus = source
	_pause_box.hide()
	_pause_child = _overlay(Color(0, 0, 0, 0.55))
	_pause_child.show()
	var box := MenuStyle.centred_panel(_pause_child)
	box.add_child(MenuStyle.title(title, 30, MenuStyle.ACCENT))
	return box


func _close_pause_child() -> void:
	_pause_child.hide()
	_pause_child.queue_free()
	_pause_child = null
	_pause_box.show()
	_pause_return_focus.grab_focus()


func _confirm_leave(restart: bool) -> void:
	if is_instance_valid(_pause_child):
		return
	var box := _open_pause_child(restart_button if restart else pause_menu_button,
		tr("Chơi lại từ đầu?" if restart else "Về menu chính?"))
	box.add_child(MenuStyle.label(tr("Tiến trình hiện tại sẽ bị mất."), 16))
	var actions := MissionResultPanel.actions(box)
	cancel_button = MissionResultPanel.action(actions, tr("Cancel"), _close_pause_child)
	confirm_button = MissionResultPanel.action(actions, tr("Chơi lại" if restart else "Main menu"), func():
		if not is_instance_valid(_pause_child):
			return
		_close_pause_child()
		if restart:
			_flow().restart()
		else:
			_flow().go_to_main_menu())
	cancel_button.grab_focus()


func _build_controls_card() -> void:
	for column in _control_columns.get_children():
		_control_columns.remove_child(column)
		column.queue_free()
	var base := split_bindings(base_controls_text())
	var actions := split_bindings(get_controls_text())
	var groups := [base, actions.slice(base.size())]
	for index in groups.size():
		if groups[index].is_empty():
			continue
		var rows := VBoxContainer.new()
		_control_columns.add_child(rows)
		rows.add_child(MenuStyle.title(tr("Thao tác chung" if index == 0 else "Nhiệm vụ"), 14, MenuStyle.ACCENT))
		add_binding_rows(rows, groups[index])


static func split_bindings(bindings: String) -> PackedStringArray:
	return bindings.replace("\n", " · ").split(" · ", false)


static func add_binding_rows(rows: VBoxContainer, bindings: PackedStringArray, font_size := 14) -> void:
	var key_style := StyleBoxFlat.new()
	key_style.bg_color = Color("#263748")
	key_style.border_color = Color("#52687D")
	key_style.set_border_width_all(1)
	key_style.set_corner_radius_all(4)
	key_style.set_content_margin_all(3)
	for binding in bindings:
		var parts := binding.split(" ", false, 1)
		for prefix in ["Giữ E", "Giữ Tab"]:
			if binding.begins_with(prefix + " "):
				parts = PackedStringArray([prefix, binding.substr(prefix.length() + 1)])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		rows.add_child(row)
		var key := MenuStyle.title(parts[0], font_size, MenuStyle.ACCENT)
		key.add_theme_stylebox_override("normal", key_style)
		key.custom_minimum_size.x = 90 if font_size == 16 else 68
		row.add_child(key)
		if parts.size() > 1:
			row.add_child(MenuStyle.label(parts[1], font_size))


func _position_controls_card() -> void:
	if not _controls_card.visible:
		return
	_controls_card.reset_size()
	var top := 80.0
	var hud := get_parent().get_node_or_null("ObjectiveHud") as ObjectiveHud
	if hud:
		var status := hud.get_layout_controls().status as Control
		if status and status.is_visible_in_tree():
			top = maxf(top, status.get_global_rect().end.y + 12.0)
	var view := get_viewport().get_visible_rect().size
	_controls_card.position = Vector2(18, clampf(top, 8, maxf(8, view.y - _controls_card.size.y - 8)))
	controls_preview.position = _controls_card.position


func _process(delta: float) -> void:
	_update_instruction_hint(delta)
	if _capture_hint:
		var flow := _flow()
		_capture_hint.visible = not controls_held and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and flow != null \
				and (flow.state == GameStateMachine.State.PREPARATION or _can_preview_controls())
	if controls_held and not _can_show_controls():
		_hide_controls()


func _update_instruction_hint(delta: float) -> void:
	if not _instruction_hint:
		return
	if controls_held:
		_hint_shown[_hint_level] = true
		_hint_remaining = 0.0
	var director := StealthDirector.find(self)
	var show_hint: bool = _hint_remaining > 0.0 and _can_show_controls() \
			and not get_node("/root/SceneTransition").busy \
			and (director == null or director.status != StealthDirector.Status.CHASE) \
			and not Input.is_action_pressed("interact")
	_instruction_hint.visible = show_hint
	if show_hint:
		_hint_shown[_hint_level] = true
		_hint_remaining -= delta
		_instruction_hint.modulate.a = clampf(_hint_remaining / 0.5, 0.0, 1.0)


func _setup_instruction_hint() -> void:
	var path: String = get_parent().scene_file_path
	for entry in LevelCatalog.LEVELS:
		if entry.scene == path and entry.id != LevelCatalog.TUTORIAL:
			_hint_level = entry.id
			break
	if _hint_level.is_empty() or _hint_shown.has(_hint_level):
		return
	_instruction_hint = MenuStyle.label(tr("[Tab] Giữ để xem điều khiển\n[Esc] Tạm dừng"), 16)
	_instruction_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_instruction_hint)
	_instruction_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_instruction_hint.offset_top = -126.0
	_instruction_hint.offset_bottom = -98.0
	_instruction_hint.hide()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_hide_controls()


func _hide_controls() -> void:
	controls_held = false
	if is_instance_valid(controls_preview):
		controls_preview.hide()
	if is_instance_valid(_controls_card):
		_controls_card.hide()


func _can_show_controls() -> bool:
	# A browser may drop pointer lock without forwarding the focus notification.
	return _can_preview_controls() and (not OS.has_feature("web") or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)


func _can_preview_controls() -> bool:
	var flow := _flow()
	var player := get_tree().get_first_node_in_group("player") as FirstPersonPlayer
	if not flow or flow.state != GameStateMachine.State.PLAYING or flow.is_leaving() or not player:
		return false
	var mission := get_tree().get_first_node_in_group("k17_mission")
	var objective_hud := get_parent().get_node_or_null("ObjectiveHud") as ObjectiveHud
	if objective_hud and objective_hud.is_journal_open():
		return false
	if player.get("modal_active") == true or player.get("keypad_active") == true:
		return false
	return not mission or not mission.get("finale_pending")


func _connect_flow() -> void:
	_setup_instruction_hint()
	var flow := _flow()
	if flow:
		flow.state_changed.connect(func(_from, to):
			_sync_hud(to)
			refresh())
		_sync_hud(flow.state)
	refresh()


func _sync_hud(state: GameStateMachine.State) -> void:
	if state in [GameStateMachine.State.WIN, GameStateMachine.State.FAILED, GameStateMachine.State.PAUSED, GameStateMachine.State.CAUGHT]:
		_hide_controls()
		for node in get_parent().get_children():
			var recovering := state == GameStateMachine.State.CAUGHT
			if (node is ObjectiveHud or (node is StealthHud and not recovering)
					or (node is CanvasLayer and node.name == &"CarryHud")) and node.visible:
				_hidden_hud.append(node)
				node.hide()
	else:
		for hud in _hidden_hud:
			if is_instance_valid(hud):
				hud.show()
		_hidden_hud.clear()


const CONTROLS := "WASD Di chuyển · Chuột Xoay góc nhìn · Shift Chạy · C/Ctrl Cúi\nE Tương tác · Esc/P Tạm dừng · Giữ Tab Xem phím"
const ITEM_CONTROLS := "1–3 Chọn ô đồ · F Dùng hoặc ném · J Nhật ký"
## Levels whose mission is a paper note (ObjectiveHud.paper_note, the Expanded Library):
## K folds it away and opens it again (2026-11-02).
const MISSION_CONTROLS := " · K Nhiệm vụ"


static func base_controls_text() -> String:
	return TranslationServer.translate(CONTROLS)


## The pause menu's controls line; levels with an inventory add its keys, and a level with
## the paper mission note its K.
func get_controls_text() -> String:
	var player := get_tree().get_first_node_in_group("player")
	var inventory := player.get_node_or_null("Inventory") as PlayerInventory if player else null
	var hud := get_parent().get_node_or_null("ObjectiveHud") if get_parent() else null
	var note: bool = hud != null and bool(hud.get("paper_note"))
	if get_tree().get_first_node_in_group("museum_contract"):
		return base_controls_text() + tr("\nGiữ E Mở ngăn · 1–2 Chọn ô đồ · F Dùng vật phẩm · V Vé · J Kế hoạch · K Nhiệm vụ · M Bản đồ · Q Đặt T2")
	return base_controls_text() + ("\n" + tr(ITEM_CONTROLS) + (tr(MISSION_CONTROLS) if note else "") if inventory and inventory.enabled else "")


## Shows the panel for the current game state and focuses its first button.
func refresh() -> void:
	var flow := _flow()
	var game_state := flow.state if flow else GameStateMachine.State.PLAYING
	if game_state != GameStateMachine.State.PLAYING:
		_hide_controls()
	var was_paused := pause_panel.visible
	var was_failed := failure_panel.visible
	var was_won := win_panel.visible
	pause_panel.visible = game_state == GameStateMachine.State.PAUSED
	win_panel.visible = game_state == GameStateMachine.State.WIN
	failure_panel.visible = game_state == GameStateMachine.State.FAILED
	if failure_panel.visible:
		_failure_reason.text = tr(flow.failure_reason)
		retry_checkpoint_button.visible = CheckpointManager.find(self) != null
		_failure_time.text = format_time(flow.play_time)
		_failure_catches.text = _catch_value()
		_set_objective_count(_failure_objectives)
		if not was_failed:
			if not retry_checkpoint_button.visible:
				_failure_restart.grab_focus()
			else:
				retry_checkpoint_button.grab_focus()
			_fade_in(failure_panel, 0.2)
	if settings_panel and not pause_panel.visible:
		settings_panel.visible = false
	if pause_panel.visible:
		_pause_time.text = tr("Time played %s") % format_time(flow.play_time)
		if not was_paused:
			resume_button.grab_focus()
			_fade_in(pause_panel, 0.15)
	if win_panel.visible:
		_win_stats.text = format_time(result_play_time())
		_win_catches.text = _catch_value()
		_set_objective_count(_win_objectives)
		var objective_lines := get_objectives_text().split("\n", false)
		var detail_lines := PackedStringArray()
		var objectives := ObjectiveManager.find(self)
		if objectives and objectives.is_graph():
			detail_lines.append_array(objective_lines)
		var provider := MapHudProvider.find_for(self)
		if provider:
			detail_lines.append_array(provider.get_result_lines())
		_result_details.text = "\n".join(detail_lines)
		_details_button.visible = not detail_lines.is_empty()
		if not was_won:
			_details_button.button_pressed = false
			play_again_button.grab_focus()
			_fade_in(win_panel, 0.2)


func result_play_time() -> float:
	return _flow().play_time


func _catch_value() -> String:
	var director := StealthDirector.find(self)
	return tr("%d times") % (director.catches if director else 0)


func _set_objective_count(label: Label) -> void:
	var objectives := ObjectiveManager.find(self)
	label.get_parent().visible = objectives != null
	if objectives:
		var ids := objectives.get_mandatory_ids() if objectives.is_graph() else objectives.get_ids()
		label.text = "%d/%d" % [ids.filter(func(id): return objectives.is_completed(id)).size(), ids.size()]


## "Objectives 5/5 complete" for the win screen.
func get_objectives_text() -> String:
	var objectives := ObjectiveManager.find(self)
	if objectives == null:
		return ""
	if objectives.is_graph():
		var mandatory := objectives.get_mandatory_ids()
		var optional := objectives.get_optional_ids()
		var text := tr("Mission objectives %d/%d complete · optional %d/%d") % [
			mandatory.filter(func(id): return objectives.is_completed(id)).size(), mandatory.size(),
			optional.filter(func(id): return objectives.is_completed(id)).size(), optional.size()]
		# Expansion Phase 7: the optional objectives done, by name.
		var done_optional := optional.filter(func(id): return objectives.is_completed(id))
		if not done_optional.is_empty():
			text += "\n" + tr("Optional: %s") % ", ".join(done_optional.map(func(id): return tr(objectives.get_title(id))))
		# Expansion Phase 6: the route the player escaped by.
		if objectives.escape_route_name != "":
			text += "\n" + tr("Escape route: %s") % tr(objectives.escape_route_name)
		return text
	var done := 0
	for id in objectives.get_ids():
		if objectives.get_state(id) == ObjectiveManager.State.COMPLETED:
			done += 1
	return tr("Objectives %d/%d complete") % [done, objectives.get_ids().size()]


func get_win_text() -> String:
	var flow := _flow()
	var director := StealthDirector.find(self)
	var catches := director.catches if director else 0
	var text := tr("Time played %s") % format_time(flow.play_time if flow else 0.0)
	text += " · " + (tr("Times caught: %d") % catches)
	var provider := MapHudProvider.find_for(self)
	if provider:
		for line in provider.get_result_lines():
			text += "\n" + line
	return text


static func format_time(seconds: float) -> String:
	var s := int(seconds)
	return "%02d:%02d" % [s / 60, s % 60]


func open_settings() -> void:
	_pause_box.hide()
	settings_panel.open()


func _fade_in(panel: Control, seconds: float) -> void:
	panel.modulate.a = 0.0
	create_tween().tween_property(panel, "modulate:a", 1.0, seconds)


func _flow() -> GameFlow:
	return GameFlow.find(self)


func _overlay(colour: Color) -> Control:
	var rect := ColorRect.new()
	rect.color = colour
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.visible = false
	add_child(rect)
	return rect


func _add_button(box: VBoxContainer, text: String, action: Callable) -> Button:
	var b := MenuStyle.button(text)
	b.pressed.connect(action)
	box.add_child(b)
	return b
