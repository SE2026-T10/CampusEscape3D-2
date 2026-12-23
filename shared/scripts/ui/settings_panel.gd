class_name SettingsPanel
extends Control

## The settings screen (expansion Phase 7), shared by the main menu and the
## pause menu: HUD scale, master volume, captions, Back. Every change applies
## at once and is saved (GameSettings). Keyboard: Up / Down between rows,
## Left / Right change the focused row, Enter / Space press, Esc or Back closes.

signal closed

const FIELD_WIDTH := 228
const ROW_GAP := 12
const PERCENT_WIDTH := 54

var scale_button: OptionButton
var volume_slider: HSlider
var volume_label: Label
var captions_button: CheckButton
var back_button: Button
var display_button: OptionButton
var reset_dialog: ConfirmationDialog
var display_dialog: ConfirmationDialog
var save_timer: Timer
var display_timer: Timer
var status: Label
var option_rows := {}
var slider_rows := {}
var save_pending := false
var previous_mode := DisplayServer.WINDOW_MODE_WINDOWED
var previous_size := Vector2i.ZERO
var previous_position := Vector2i.ZERO
var seconds_left := 0
static var windowed_size := Vector2i.ZERO
static var windowed_position := Vector2i.ZERO
var tabs: TabContainer
var tab_buttons: Array[Button] = []
var tab_description: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("settings_panels")
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var box := MenuStyle.centred_panel(self)
	box.add_child(MenuStyle.title(tr("SETTINGS"), 40, MenuStyle.ACCENT))
	GameSettings.load_settings()
	box.custom_minimum_size.x = 540
	tabs = TabContainer.new()
	tabs.tabs_visible = false
	tabs.custom_minimum_size.y = 200
	var content := StyleBoxFlat.new()
	content.bg_color = Color("#101a25")
	content.set_corner_radius_all(8)
	content.set_content_margin_all(16)
	content.content_margin_left = 22
	content.content_margin_right = 22
	tabs.add_theme_stylebox_override("panel", content)
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 8)
	box.add_child(tab_bar)
	box.add_child(tabs)
	var controls := _tab("Controls")
	var graphics := _tab("Display")
	var audio := _tab("Audio")
	var tab_group := ButtonGroup.new()
	for index in tabs.get_tab_count():
		var tab_button := MenuStyle.button(tr(tabs.get_tab_title(index)))
		tab_button.custom_minimum_size.x = 0
		tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_button.toggle_mode = true
		tab_button.button_group = tab_group
		tab_button.toggled.connect(func(selected: bool):
			if selected:
				tabs.current_tab = index)
		tab_bar.add_child(tab_button)
		tab_buttons.append(tab_button)
	tab_description = _row_label("")
	box.add_child(tab_description)
	tabs.tab_changed.connect(_update_tab)
	_update_tab(0)
	_slider(controls, tr("Mouse sensitivity"), &"mouse_sensitivity_multiplier", 25, 200)
	scale_button = _options(controls, tr("Interface size"), &"hud_scale",
		["90%", "100%", "110%", "125%"], GameSettings.HUD_SCALES)
	display_button = OptionButton.new()
	display_button.add_item(tr("Windowed"))
	display_button.add_item(tr("Fullscreen"))
	_row(graphics, tr("Display mode"), display_button)
	display_button.item_selected.connect(_change_display)
	_options(graphics, tr("Graphics quality"), &"graphics_quality",
		[tr("Low"), tr("Medium"), tr("High")], ["low", "medium", "high"])
	if not OS.has_feature("web"):
		_options(graphics, tr("Frame rate limit"), &"fps_limit",
			[tr("Unlimited"), "30", "60", "120"], [0, 30, 60, 120])
	volume_slider = _slider(audio, tr("Master volume"), &"master_volume", 0, 100)
	_slider(audio, tr("Music volume"), &"music_volume", 0, 100)
	_slider(audio, tr("Effects volume"), &"effects_volume", 0, 100)
	captions_button = CheckButton.new()
	_row(audio, tr("Sound captions"), captions_button)
	captions_button.toggled.connect(func(on: bool): _change(&"captions", on))
	status = _row_label("")
	status.hide()
	box.add_child(status)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	box.add_child(footer)
	var reset := MenuStyle.button(tr("Restore defaults"))
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(reset)
	reset.pressed.connect(func(): reset_dialog.popup_centered())
	back_button = MenuStyle.button(tr("Back"))
	back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(back_button)
	back_button.pressed.connect(close)

	save_timer = Timer.new()
	save_timer.one_shot = true
	save_timer.wait_time = 0.3
	save_timer.timeout.connect(_flush)
	add_child(save_timer)
	reset_dialog = ConfirmationDialog.new()
	reset_dialog.title = tr("Restore settings?")
	reset_dialog.dialog_text = tr("All settings will return to their defaults.")
	reset_dialog.ok_button_text = tr("Restore")
	reset_dialog.cancel_button_text = tr("Cancel")
	add_child(reset_dialog)
	reset_dialog.confirmed.connect(_reset)
	display_dialog = ConfirmationDialog.new()
	display_dialog.title = tr("Keep display changes?")
	display_dialog.ok_button_text = tr("Keep changes")
	display_dialog.cancel_button_text = tr("Revert")
	add_child(display_dialog)
	display_dialog.canceled.connect(_cancel_display)
	display_dialog.confirmed.connect(_confirm_display)
	display_timer = Timer.new()
	display_timer.wait_time = 1.0
	display_timer.timeout.connect(_countdown)
	add_child(display_timer)
	visible = false


func open() -> void:
	GameSettings.load_settings()
	_refresh()
	visible = true
	tabs.current_tab = 0
	scale_button.grab_focus()


func close() -> void:
	if not visible:
		return
	_flush()
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _update_tab(index: int) -> void:
	var descriptions := [
		tr("Adjust camera speed and interface size."),
		tr("Choose how the game appears on your screen."),
		tr("Adjust volume and sound captions."),
	]
	for i in tab_buttons.size():
		tab_buttons[i].set_pressed_no_signal(i == index)
		tab_buttons[i].add_theme_color_override("font_pressed_color", MenuStyle.ACCENT)
	tab_description.text = descriptions[index]


func _tab(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override("separation", ROW_GAP)
	scroll.add_child(rows)
	return rows


func _row(parent: VBoxContainer, title: String, widget: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 32
	row.add_theme_constant_override("separation", ROW_GAP)
	parent.add_child(row)
	var label := _row_label(title)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	if widget is OptionButton:
		_style_option(widget)
	row.add_child(widget)
	return row


func _style_option(button: OptionButton) -> void:
	button.custom_minimum_size = Vector2(FIELD_WIDTH, 38)
	button.add_theme_constant_override("arrow_margin", 12)
	for state in ["normal", "hover", "pressed", "focus"]:
		var background := StyleBoxFlat.new()
		background.set_corner_radius_all(6)
		background.content_margin_left = 14
		background.content_margin_right = 14
		background.bg_color = Color("#263444") if state == "normal" else Color("#34465a")
		if state == "focus":
			background.draw_center = false
			background.border_color = MenuStyle.ACCENT
			background.set_border_width_all(2)
		button.add_theme_stylebox_override(state, background)


func _options(parent: VBoxContainer, title: String, key: StringName, labels: Array, values: Array) -> OptionButton:
	var button := OptionButton.new()
	for label: String in labels:
		button.add_item(label)
	_row(parent, title, button)
	button.item_selected.connect(func(index: int): _change(key, values[index]))
	option_rows[key] = [button, values]
	return button


func _slider(parent: VBoxContainer, title: String, key: StringName, minimum: int, maximum: int) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = 5
	var fill := StyleBoxFlat.new()
	fill.bg_color = MenuStyle.ACCENT
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	slider.custom_minimum_size = Vector2(FIELD_WIDTH - PERCENT_WIDTH - ROW_GAP, 28)
	var row := _row(parent, title, slider)
	var value_label := _row_label("")
	value_label.custom_minimum_size.x = PERCENT_WIDTH
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	if key == &"master_volume":
		volume_label = value_label
	slider_rows[key] = [slider, value_label]
	slider.value_changed.connect(func(value: float):
		value_label.text = "%d%%" % int(value)
		_change(key, value / 100.0))
	slider.drag_ended.connect(func(_changed: bool): _flush())
	return slider


func _refresh() -> void:
	for key in option_rows:
		var entry: Array = option_rows[key]
		entry[0].select(entry[1].find(_value(key)))
	for key in slider_rows:
		var entry: Array = slider_rows[key]
		var percent := roundi(float(_value(key)) * 100.0)
		entry[0].set_value_no_signal(percent)
		entry[1].text = "%d%%" % percent
	captions_button.set_pressed_no_signal(GameSettings.captions)
	_sync_display()


func _value(key: StringName) -> Variant:
	match key:
		&"hud_scale": return GameSettings.hud_scale
		&"graphics_quality": return GameSettings.graphics_quality
		&"fps_limit": return GameSettings.fps_limit
		&"master_volume": return GameSettings.master_volume
		&"music_volume": return GameSettings.music_volume
		&"effects_volume": return GameSettings.effects_volume
		_: return GameSettings.mouse_sensitivity_multiplier


func _change(key: StringName, value: Variant) -> void:
	match key:
		&"hud_scale": GameSettings.hud_scale = value
		&"graphics_quality": GameSettings.graphics_quality = value
		&"fps_limit": GameSettings.fps_limit = value
		&"master_volume": GameSettings.master_volume = value
		&"music_volume": GameSettings.music_volume = value
		&"effects_volume": GameSettings.effects_volume = value
		&"mouse_sensitivity_multiplier": GameSettings.mouse_sensitivity_multiplier = value
		&"captions": GameSettings.captions = value
	GameSettings.apply(get_tree())
	save_pending = true
	save_timer.start()


func _flush() -> void:
	if not save_pending:
		return
	save_timer.stop()
	save_pending = not GameSettings.save()
	status.text = tr("Settings could not be saved for the next session.") if save_pending else ""
	status.visible = save_pending


func _reset() -> void:
	var previous_fullscreen := GameSettings.fullscreen
	GameSettings.reset_to_defaults()
	GameSettings.fullscreen = previous_fullscreen
	GameSettings.apply(get_tree())
	_refresh()
	save_pending = true
	save_timer.start()
	_flush()
	if _is_fullscreen():
		_change_display(0)


func _is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


func _sync_display() -> void:
	display_button.select(1 if _is_fullscreen() else 0)


func _process(_delta: float) -> void:
	if visible and OS.has_feature("web"):
		_sync_display()


func _change_display(index: int) -> void:
	if DisplayServer.get_name() == "headless":
		_sync_display()
		return
	previous_mode = DisplayServer.window_get_mode()
	previous_size = DisplayServer.window_get_size()
	previous_position = DisplayServer.window_get_position()
	if previous_mode == DisplayServer.WINDOW_MODE_WINDOWED:
		windowed_size = previous_size
		windowed_position = previous_position
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if index == 1 else DisplayServer.WINDOW_MODE_WINDOWED)
	if OS.has_feature("web"):
		return
	if DisplayServer.window_get_mode() == previous_mode:
		_sync_display()
		return
	if index == 0 and windowed_size != Vector2i.ZERO:
		DisplayServer.window_set_size(windowed_size)
		DisplayServer.window_set_position(windowed_position)
	seconds_left = 16
	_countdown()
	display_dialog.popup_centered()
	display_timer.start()


func _countdown() -> void:
	seconds_left -= 1
	display_dialog.dialog_text = tr("Reverting in %d seconds.") % seconds_left
	if seconds_left <= 0:
		display_dialog.hide()
		_cancel_display()


func _cancel_display() -> void:
	display_timer.stop()
	DisplayServer.window_set_mode(previous_mode)
	if previous_mode == DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_size(previous_size)
		DisplayServer.window_set_position(previous_position)
	_sync_display()


func _confirm_display() -> void:
	display_timer.stop()
	GameSettings.fullscreen = _is_fullscreen()
	save_pending = true
	save_timer.start()
	_flush()


func _row_label(text: String) -> Label:
	var l := MenuStyle.label(text, 18)
	l.add_theme_constant_override("outline_size", 0)
	return l
