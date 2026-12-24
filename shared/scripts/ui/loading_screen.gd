extends CanvasLayer

signal confirm
signal retry
signal menu

var surface := ColorRect.new()
var cover := TextureRect.new()
var brand: Label
var heading: Label
var subtitle: Label
var tip: Label
var status: Label
var progress := ProgressBar.new()
var actions := HBoxContainer.new()
var start_button: Button
var retry_button: Button
var menu_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(surface)
	surface.color = Color("#0d1420")
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.mouse_filter = Control.MOUSE_FILTER_STOP
	surface.add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.modulate.a = 0.65
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("#0d142033"), Color("#0d1420")])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(0, 1)
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	brand = MenuStyle.label("CAMPUS ESCAPE 3D", 18)
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(brand)
	brand.anchor_left = 0.06
	brand.anchor_right = 0.94
	brand.anchor_top = 0.07
	brand.anchor_bottom = 0.07
	var stack := VBoxContainer.new()
	surface.add_child(stack)
	stack.anchor_left = 0.06
	stack.anchor_right = 0.94
	stack.anchor_top = 0.93
	stack.anchor_bottom = 0.93
	stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stack.add_theme_constant_override("separation", 8)
	heading = MenuStyle.title("", 40, MenuStyle.ACCENT)
	subtitle = MenuStyle.label("", 24)
	tip = MenuStyle.label("", 18)
	status = MenuStyle.label("", 16)
	for label in [heading, subtitle, tip, status]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(label)
	progress.custom_minimum_size.y = 6
	progress.show_percentage = false
	progress.indeterminate = true
	var fill := StyleBoxFlat.new()
	fill.bg_color = MenuStyle.ACCENT
	fill.set_corner_radius_all(3)
	progress.add_theme_stylebox_override("fill", fill)
	stack.add_child(progress)
	stack.add_child(actions)
	start_button = _button(tr("Click to begin"), confirm)
	retry_button = _button(tr("Retry loading"), retry)
	menu_button = _button(tr("Main menu"), menu)
	actions.hide()


func _button(caption: String, action: Signal) -> Button:
	var button := MenuStyle.button(caption)
	button.custom_minimum_size.x = 0
	actions.add_child(button)
	button.pressed.connect(func(): action.emit())
	return button


func configure(title: String, mission: String, hint: String, preview: Texture2D) -> void:
	brand.visible = not title.is_empty()
	cover.texture = preview
	heading.text = title
	subtitle.text = mission
	tip.text = hint
	for label in [heading, subtitle, tip]:
		label.visible = not label.text.is_empty()
	actions.hide()
	progress.hide()
	status.hide()


func show_progress(message: String, amount := -1.0) -> void:
	status.text = message if amount < 0.0 else "%s   %d%%" % [message, int(amount)]
	status.show()
	progress.indeterminate = amount < 0.0
	if amount >= 0.0:
		progress.value = amount
	progress.show()


func show_action(ready_to_play: bool) -> void:
	progress.hide()
	status.text = tr("Mission ready") if ready_to_play else tr("Could not load the scene.")
	status.show()
	actions.show()
	start_button.visible = ready_to_play
	retry_button.visible = not ready_to_play
	menu_button.visible = not ready_to_play
	if ready_to_play:
		start_button.grab_focus()
	else:
		retry_button.grab_focus()


func show_capture_error() -> void:
	status.text = tr("Could not lock the mouse. Allow pointer lock and try again.")
	start_button.text = tr("Retry pointer lock")
	start_button.disabled = false
	menu_button.show()
	start_button.grab_focus()
