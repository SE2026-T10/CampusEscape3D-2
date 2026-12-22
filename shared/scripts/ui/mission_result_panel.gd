class_name MissionResultPanel
extends RefCounted

const SUCCESS := Color("#55C88A")
const FAILURE := Color("#E46767")


static func heading(text: String, success: bool) -> Label:
	var label := MissionResultPanel.text(text, 30)
	label.add_theme_color_override("font_color", SUCCESS if success else FAILURE)
	return label


static func details(box: VBoxContainer, details_label: Label) -> Button:
	var toggle := MenuStyle.button(TranslationServer.translate("Xem chi tiết"))
	toggle.toggle_mode = true
	toggle.toggled.connect(func(open: bool):
		details_label.visible = open
		toggle.text = TranslationServer.translate("Ẩn chi tiết" if open else "Xem chi tiết"))
	box.add_child(toggle)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 72
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	scroll.add_child(details_label)
	scroll.hide()
	toggle.toggled.connect(func(open: bool): scroll.visible = open)
	details_label.hide()
	return toggle


static func map_title(node: Node) -> String:
	var path := node.owner.scene_file_path if node.owner else ""
	for entry in LevelCatalog.LEVELS:
		if path == entry.scene or path == entry.get("test_scene", ""):
			return TranslationServer.translate(entry.title)
	return ""
static func text(value: String, font_size := 18) -> Label:
	var label := MenuStyle.label(value, font_size)
	label.add_theme_constant_override("outline_size", 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func header(box: VBoxContainer, map_name: String, success: bool) -> Label:
	var accent := SUCCESS if success else FAILURE
	var fit := func():
		var compact := box.get_viewport_rect().size.y < 560
		box.add_theme_constant_override("separation", 5 if compact else 12)
	box.ready.connect(func():
		box.get_viewport().size_changed.connect(fit)
		fit.call())
	var symbol := text("✓" if success else "✕", 36)
	symbol.add_theme_color_override("font_color", accent)
	box.add_child(symbol)
	var title := heading(TranslationServer.translate("ESCAPED" if success else "MISSION FAILED"), success)
	box.add_child(title)
	box.add_child(text(map_name))
	return title


static func actions(box: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	return row


static func action(row: Container, caption: String, callback: Callable) -> Button:
	var button := MenuStyle.button(caption)
	button.custom_minimum_size.x = 0
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	row.add_child(button)
	return button


static func stat(box: VBoxContainer, caption: String, value: String) -> Label:
	var row := HBoxContainer.new()
	box.add_child(row)
	var name_label := text(caption)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var value_label := text(value)
	value_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	return value_label
