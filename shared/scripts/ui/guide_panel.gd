class_name GuidePanel
extends RefCounted


static func add_tabs(box: VBoxContainer, bindings: String, inventory: bool, general: bool) -> void:
	var tabs := TabContainer.new()
	tabs.custom_minimum_size.x = 430
	box.add_child(tabs)
	var controls := _page(tabs, "Điều khiển")
	var common := GameMenus.split_bindings(GameMenus.base_controls_text())
	var actions := GameMenus.split_bindings(bindings)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	controls.add_child(columns)
	var rows := VBoxContainer.new()
	columns.add_child(rows)
	GameMenus.add_binding_rows(rows, common)
	if general:
		GameMenus.add_binding_rows(rows, PackedStringArray([TranslationServer.translate("Giữ E Thao tác cần thời gian")]))
	elif actions.size() > common.size():
		var mission := VBoxContainer.new()
		columns.add_child(mission)
		GameMenus.add_binding_rows(mission, actions.slice(common.size()))
	var stealth := _page(tabs, "Lẩn trốn")
	for row in [
		["Bình thường", "Tránh đi vào vùng quan sát.", Color("#58ce77")],
		["Nghi ngờ", "Rời khỏi tầm nhìn và giảm tiếng động.", Color("#ffd166")],
		["Truy đuổi", "Cắt tầm nhìn và tìm chỗ nấp.", Color("#ff5146")],
	]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		stealth.add_child(line)
		var fan := Polygon2D.new()
		fan.color = row[2]
		fan.polygon = PackedVector2Array([Vector2(4, 10), Vector2(22, 1), Vector2(25, 10), Vector2(22, 19)])
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(28, 20)
		icon.add_child(fan)
		line.add_child(icon)
		line.add_child(MenuStyle.title(TranslationServer.translate(row[0]), 14, row[2]))
		line.add_child(MenuStyle.label(TranslationServer.translate(row[1]), 14))
	for caption in ["Thanh phát hiện · Mức độ bảo vệ chú ý đến bạn.", "Thể lực · Giảm khi chạy và hồi khi nghỉ.", "Tiếng động · Âm thanh lớn có thể thu hút bảo vệ.", "Tư thế · Cho biết bạn đang đứng hay cúi."]:
		stealth.add_child(MenuStyle.label(TranslationServer.translate(caption), 14))
	if inventory:
		var items := _page(tabs, "Vật phẩm")
		var is_isg := bindings.contains("1–2")
		var captions: Array[String] = []
		captions.assign([TranslationServer.translate("Chìa khóa"), TranslationServer.translate("Dây thoát hiểm")] if is_isg else [TranslationServer.translate("Chai rỗng"), "—", "—"])
		var hotbar = preload("res://shared/scripts/ui/inventory_hotbar.gd").new()
		hotbar.inline_preview = true
		hotbar.custom_minimum_size = Vector2(0, 44)
		items.add_child(hotbar)
		hotbar.show_items(captions, 0)
		GameMenus.add_binding_rows(items, PackedStringArray([TranslationServer.translate("E Nhặt vật phẩm"), TranslationServer.translate("1–2 Chọn ô đồ" if is_isg else "1–3 Chọn ô đồ"), TranslationServer.translate("F Dùng vật phẩm" if is_isg else "F Dùng hoặc ném")]))
		var hint := MenuStyle.label(TranslationServer.translate("Vật phẩm và số ô tùy theo nhiệm vụ."), 14)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		items.add_child(hint)


static func _page(tabs: TabContainer, title: String) -> VBoxContainer:
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	tabs.add_child(margin)
	tabs.set_tab_title(margin.get_index(), TranslationServer.translate(title))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	margin.add_child(rows)
	return rows
