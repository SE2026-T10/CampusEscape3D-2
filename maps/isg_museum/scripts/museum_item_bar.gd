extends "res://shared/scripts/ui/inventory_hotbar.gd"

var player


func _ready() -> void:
	super()
	player.tools_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var items: Array[String] = []
	for tool in player.tool_slots:
		match tool:
			player.Tool.KEY:
				items.append("Chìa khóa B")
			player.Tool.ROPE:
				items.append("Dây thoát hiểm")
			_:
				items.append("—")
	show_items(items, player.selected_slot)
