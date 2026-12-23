extends "res://maps/isg_museum/scripts/museum_door.gd"

func _ready() -> void:
	super()
	add_to_group("museum_ticket_doors")
	unlocked = false


var alarm_count := 0
var keypad: CanvasLayer

func _blocked_reason(_by: Node) -> String:
	if unlocked:
		return ""
	var contract := get_tree().get_first_node_in_group("museum_contract")
	if contract and contract.has_ticket:
		return "Nhập 4 số trên vé [V] vào bàn phím cạnh cửa"
	return "Xác thực vé tại quầy dịch vụ"

func open_reader(by: Node) -> bool:
	if unlocked:
		return _on_interact(by)
	var contract := get_tree().get_first_node_in_group("museum_contract")
	if not can_interact(by) or not contract or not contract.has_ticket:
		rejected.emit("Cần vé thông hành")
		return false
	if not keypad:
		keypad = preload("res://maps/isg_museum/scripts/storage_keypad.gd").new()
		add_child(keypad)
	keypad.open_for(self, by)
	return keypad.visible

func submit_code(value: String, by: Node) -> bool:
	var contract := get_tree().get_first_node_in_group("museum_contract")
	if unlocked or not is_instance_valid(by) or not can_interact(by) or not contract or not contract.has_ticket or value != contract.ticket_number:
		return false
	if by.global_position.distance_to(global_position) > 3.0 or not contract.scan_ticket():
		return false
	for door in get_tree().get_nodes_in_group("museum_ticket_doors"):
		door.unlocked = true
		var indicator := door.get_node_or_null("WallReader/Indicator") as MeshInstance3D
		if indicator:
			indicator.material_override.albedo_color = Color("#6db878")
			indicator.material_override.emission = Color("#6db878")
	return _on_interact(by)
