class_name MissionResultPanel
extends RefCounted

const SUCCESS := Color("#55C88A")
const FAILURE := Color("#E46767")


static func heading(text: String, success: bool) -> Label:
	return MenuStyle.title(text, 30, SUCCESS if success else FAILURE)


static func details(box: VBoxContainer, details_label: Label) -> Button:
	var toggle := MenuStyle.button(TranslationServer.translate("Xem chi tiết"))
	toggle.toggle_mode = true
	toggle.toggled.connect(func(open: bool):
		details_label.visible = open
		toggle.text = TranslationServer.translate("Ẩn chi tiết" if open else "Xem chi tiết"))
	box.add_child(toggle)
	box.add_child(details_label)
	details_label.hide()
	return toggle


static func map_title(node: Node) -> String:
	var path := node.owner.scene_file_path if node.owner else ""
	for entry in LevelCatalog.LEVELS:
		if path == entry.scene or path == entry.get("test_scene", ""):
			return TranslationServer.translate(entry.title)
	return ""
