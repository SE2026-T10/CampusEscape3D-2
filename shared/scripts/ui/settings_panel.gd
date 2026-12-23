class_name SettingsPanel
extends Control

## The settings screen (expansion Phase 7), shared by the main menu and the
## pause menu: HUD scale, master volume, captions, Back. Every change applies
## at once and is saved (GameSettings). Keyboard: Up / Down between rows,
## Left / Right change the focused row, Enter / Space press, Esc or Back closes.

signal closed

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
	tabs.custom_minimum_size.y = 245
	box.add_child(tabs)
	var controls := _tab(tabs, "?i?u khi?n")
	var graphics := _tab(tabs, "H?nh ?nh")
	var audio := _tab(tabs, "?m thanh")
	_slider(controls, "?? nh?y chu?t", &"mouse_sensitivity_multiplier", 25, 200)
	scale_button = _options(controls, "K?ch th??c giao di?n", &"hud_scale",
		["90%", "100%", "110%", "125%"], GameSettings.HUD_SCALES)
	display_button = OptionButton.new()
	display_button.add_item("C?a s?")
	display_button.add_item("To?n m?n h?nh")
	_row(graphics, "Ch? ?? m?n h?nh", display_button)
	display_button.item_selected.connect(_change_display)
	_options(graphics, "Ch?t l??ng ?? h?a", &"graphics_quality",
		["Th?p", "Trung b?nh", "Cao"], ["low", "medium", "high"])
	if not OS.has_feature("web"):
		_options(graphics, "Gi?i h?n FPS", &"fps_limit",
			["Kh?ng gi?i h?n", "30", "60", "120"], [0, 30, 60, 120])
	volume_slider = _slider(audio, "?m l??ng t?ng", &"master_volume", 0, 100)
	_slider(audio, "Nh?c n?n", &"music_volume", 0, 100)
	_slider(audio, "Hi?u ?ng ?m thanh", &"effects_volume", 0, 100)
	captions_button = CheckButton.new()
	_row(audio, "Ph? ?? ?m thanh", captions_button)
	captions_button.toggled.connect(func(on: bool): _change(&"captions", on))
	status = _row_label("")
	box.add_child(status)
	var footer := HBoxContainer.new()
	box.add_child(footer)
	var reset := MenuStyle.button("Kh?i ph?c m?c ??nh")
	footer.add_child(reset)
	reset.pressed.connect(func(): reset_dialog.popup_centered())
	back_button = MenuStyle.button(tr("Back"))
	footer.add_child(back_button)
	back_button.pressed.connect(close)

	save_timer = Timer.new()
	save_timer.one_shot = true
	save_timer.wait_time = 0.3
	save_timer.timeout.connect(_flush)
	add_child(save_timer)
	reset_dialog = ConfirmationDialog.new()
	reset_dialog.title = "Kh?i ph?c c?i ??t?"
	reset_dialog.dialog_text = "T?t c? t?y ch?n s? tr? v? m?c ??nh."
	reset_dialog.ok_button_text = "Kh?i ph?c"
	reset_dialog.cancel_button_text = "H?y"
	add_child(reset_dialog)
	reset_dialog.confirmed.connect(_reset)
	display_dialog = ConfirmationDialog.new()
	display_dialog.title = "Gi? thay ??i m?n h?nh?"
	display_dialog.ok_button_text = "Gi? thay ??i"
	display_dialog.cancel_button_text = "Ho?n t?c"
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


func _tab(tabs: TabContainer, title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 12)
	scroll.add_child(rows)
	return rows


func _row(parent: VBoxContainer, title: String, widget: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := _row_label(title)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(widget)
	return row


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
	slider.custom_minimum_size = Vector2(180, 28)
	var row := _row(parent, title, slider)
	var value_label := _row_label("")
	value_label.custom_minimum_size.x = 52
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
	status.text = "?ang d?ng cho phi?n n?y. Kh?ng l?u ???c c?i ??t." if save_pending else ""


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
	display_dialog.dialog_text = "T? ??ng ho?n t?c sau %d gi?y." % seconds_left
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
	l.modulate = Color(1, 1, 1, 0.85)
	return l
