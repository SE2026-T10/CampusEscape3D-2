class_name GroceryObjectiveHud
extends ObjectiveHud

## The shared objective HUD with this map's mission panel: one shopping list (GroceryListPanel)
## instead of the objective panel plus the status panel, which repeated each other. Prompts,
## messages, item slots and the journal are the shared ones.

var _shopping_list: GroceryListPanel


func _ready() -> void:
	inventory_hint_format = "1–3 Chọn ô đồ  ·  F Ném chai hoặc sách  ·  J Nhật ký (%d)"
	super()
	# Messages wrap between the sound captions (left) and the list (right), at every HUD scale.
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.add_theme_font_size_override("font_size", 22)
	_message.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_message.offset_left = 305.0
	_message.offset_right = -305.0
	_message.offset_top = -200.0
	_message.offset_bottom = -115.0


func _draw_slots() -> void:
	# The pale floor otherwise shows through the empty slots and the F/J hint.
	_slots.draw_rect(Rect2(Vector2.ZERO, _slots.size).grow(5), Color(MenuStyle.PANEL, .9))
	super()


func show_message(text: String, colour := Color.WHITE) -> void:
	super(text, colour)
	# The staff card opens the manager's office, not the exit or the safe.
	if text == "%s: walk up to a staff door and press E." % ItemCatalog.item_name(ItemCatalog.STAFF_CARD):
		_message.text = "Thẻ nhân viên · Đến cửa phòng quản lý và nhấn E."


func _build_panel() -> void:
	_shopping_list = GroceryListPanel.new()
	_panel = _shopping_list
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.position = Vector2(-GroceryListPanel.WIDTH - 22.0, 20.0)
	add_child(_panel)


func _update_panel(objectives: ObjectiveManager) -> void:
	_status_panel.visible = false
	if objectives == null or objectives.current() == &"":
		return
	var id := objectives.current()
	if id != _last_objective:
		if _last_objective != &"":
			_flash = 0.8
		_last_objective = id
	var heist := GroceryHeist.find(self)
	var title := tr(objectives.get_title(id))
	var hint := tr(objectives.get_hint(id))
	if id == GroceryHeist.STEAL and heist:
		title = "Lấy %d món hàng" % heist.items.size()
		hint = "Tìm dấu ! màu vàng trên kệ."
		for target in heist.get_targets():
			if target.safe:
				hint += " %s nằm trong két. Tìm thẻ và mã theo dấu ! màu xanh." % tr(target.name)
	_shopping_list.show_list({
		"step": objectives.completed_count(), "steps": objectives.get_ids().size(),
		# "Steal 3 items: a, b, c": the list below names them.
		"title": title, "hint": hint,
		"targets": heist.get_targets() if heist else [], "safe": heist.get_safe_steps() if heist else [],
		"watched": heist != null and heist.has_loot(), "watch_text": tr(heist.get_watch_text()) if heist else ""})
