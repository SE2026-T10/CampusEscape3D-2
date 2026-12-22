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
var _hint_remaining := 4.0
var _instruction_hint: Label
var controls_held := false
var _capture_hint: Label
var _hidden_hud: Array[CanvasLayer] = []
var pause_panel: Control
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
var _win_objectives: Label


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	pause_panel = _overlay(Color(0, 0, 0, 0.55))
	var box := MenuStyle.centred_panel(pause_panel)
	box.add_child(MenuStyle.title(tr("PAUSED"), 36, MenuStyle.ACCENT))
	box.add_child(MenuStyle.label(MissionResultPanel.map_title(self), 18))
	_pause_time = MenuStyle.label("", 16)
	box.add_child(_pause_time)
	resume_button = _add_button(box, tr("Resume"), func(): _flow().resume())
	restart_button = _add_button(box, tr("Restart level"), func(): _flow().restart())
	settings_button = _add_button(box, tr("Settings"), open_settings)
	pause_menu_button = _add_button(box, tr("Main menu"), func(): _flow().go_to_main_menu())
	box.add_child(MenuStyle.label(tr("Esc / P · Tiếp tục"), 14))

	win_panel = _overlay(Color(0.02, 0.04, 0.07, 0.68))
	var win_box := MenuStyle.centred_panel(win_panel)
	# The title sits in a plain Control, not directly in the VBoxContainer:
	# containers reset their children's scale, which would cancel the pop.
	win_title = MissionResultPanel.heading(tr("ESCAPED"), true)
	var title_holder := Control.new()
	win_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_holder.add_child(win_title)
	win_box.add_child(title_holder)
	# The holder takes the title's size (known once the theme applies, in the tree).
	var fit := func(): title_holder.custom_minimum_size = win_title.get_combined_minimum_size()
	win_title.minimum_size_changed.connect(fit)
	fit.call()
	win_box.add_child(MenuStyle.label(MissionResultPanel.map_title(self), 17))
	win_box.add_child(MenuStyle.label(tr(win_message), 16))
	_win_stats = MenuStyle.label("", 20)
	win_box.add_child(_win_stats)
	_win_objectives = MenuStyle.label("", 16)
	_win_objectives.add_theme_color_override("font_color", Color(0.7, 0.9, 0.75))
	win_box.add_child(_win_objectives)
	_result_details = MenuStyle.label("", 15)
	_details_button = MissionResultPanel.details(win_box, _result_details)
	play_again_button = _add_button(win_box, tr("Restart level"), func(): _flow().restart())
	win_menu_button = _add_button(win_box, tr("Main menu"), func(): _flow().go_to_main_menu())
	failure_panel = _overlay(Color(0.02, 0.04, 0.07, 0.68))
	var failure_box := MenuStyle.centred_panel(failure_panel)
	failure_box.add_child(MissionResultPanel.heading(tr("MISSION FAILED"), false))
	failure_box.add_child(MenuStyle.label(MissionResultPanel.map_title(self), 17))
	_failure_reason = MenuStyle.label("", 20)
	failure_box.add_child(_failure_reason)
	retry_checkpoint_button = _add_button(failure_box, tr("Thử lại từ điểm lưu"), func(): _flow().retry_checkpoint())
	_add_button(failure_box, tr("Restart level"), func(): _flow().restart())
	_add_button(failure_box, tr("Main menu"), func(): _flow().go_to_main_menu())
	settings_panel = SettingsPanel.new()
	add_child(settings_panel)
	settings_panel.closed.connect(func(): settings_button.grab_focus())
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
		_capture_hint = MenuStyle.label(tr("Nhấp vào màn chơi để điều khiển góc nhìn"), 16)
		_capture_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_capture_hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_capture_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_capture_hint.position.y = 78
		_capture_hint.hide()
		add_child(_capture_hint)

	_connect_flow.call_deferred()


func _input(event: InputEvent) -> void:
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
		_capture_hint.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and flow != null \
				and (flow.state == GameStateMachine.State.PREPARATION or _can_preview_controls())
	if controls_held and not _can_show_controls():
		_hide_controls()


func _update_instruction_hint(delta: float) -> void:
	if not _instruction_hint:
		return
	if controls_held:
		_hint_shown[_hint_level] = true
		_hint_remaining = 0.0
	var show_hint := _hint_remaining > 0.0 and _can_show_controls() \
			and not Input.is_action_pressed("interact")
	_instruction_hint.visible = show_hint
	if show_hint:
		_hint_shown[_hint_level] = true
		_hint_remaining -= delta
		_instruction_hint.modulate.a = clampf(_hint_remaining / 0.65, 0.0, 1.0)


func _setup_instruction_hint() -> void:
	var path: String = get_parent().scene_file_path
	for entry in LevelCatalog.LEVELS:
		if entry.scene == path and entry.id != LevelCatalog.TUTORIAL:
			_hint_level = entry.id
			break
	if _hint_level.is_empty() or _hint_shown.has(_hint_level):
		return
	_instruction_hint = MenuStyle.label(tr("Giữ Tab để xem điều khiển"), 16)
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
	if state in [GameStateMachine.State.WIN, GameStateMachine.State.FAILED, GameStateMachine.State.PAUSED]:
		_hide_controls()
		for node in get_parent().get_children():
			if (node is StealthHud or node is ObjectiveHud) and node.visible:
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
		return base_controls_text() + tr("\nGiữ E Mở ngăn · K Hồ sơ · ←/→ Lật trang · M Bản đồ · V Vé · Q Đặt T2")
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
		retry_checkpoint_button.disabled = CheckpointManager.find(self) == null
		if not was_failed:
			if retry_checkpoint_button.disabled:
				(retry_checkpoint_button.get_parent().get_child(retry_checkpoint_button.get_index() + 1) as Button).grab_focus()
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
		var lines := get_win_text().split("\n", false, 1)
		_win_stats.text = lines[0] if not lines.is_empty() else ""
		_result_details.text = lines[1] if lines.size() > 1 else ""
		_details_button.visible = not _result_details.text.is_empty()
		_win_objectives.text = get_objectives_text()
		if not was_won:
			play_again_button.grab_focus()
			_fade_in(win_panel, 0.6)
			_pop_title()


## Scales the win title from 140% to 100% around its centre. Waits one frame
## first, so the panel that just appeared has been laid out and the title's
## size (and so its centre) is the real one.
func _pop_title() -> void:
	win_title.scale = Vector2.ONE * 1.4
	await get_tree().process_frame
	win_title.pivot_offset = win_title.size / 2.0
	create_tween().tween_property(win_title, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
	return "%d:%02d" % [s / 60, s % 60]


func open_settings() -> void:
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
