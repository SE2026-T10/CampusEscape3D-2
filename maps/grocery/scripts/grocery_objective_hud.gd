class_name GroceryObjectiveHud
extends ObjectiveHud

## The shared objective HUD with this map's mission panel: one shopping list (GroceryListPanel)
## instead of the objective panel plus the status panel, which repeated each other. Prompts,
## messages, item slots and the journal are the shared ones.

var _shopping_list: GroceryListPanel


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
	_shopping_list.show_list({
		"step": objectives.completed_count(), "steps": objectives.get_ids().size(),
		# "Steal 3 items: a, b, c": the list below names them.
		"title": objectives.get_title(id).get_slice(":", 0), "hint": objectives.get_hint(id),
		"targets": heist.get_targets() if heist else [], "safe": heist.get_safe_steps() if heist else [],
		"watched": heist != null and heist.has_loot()})
