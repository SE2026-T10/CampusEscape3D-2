extends Interactable

func can_interact(by: Node) -> bool:
	return super(by) and get_parent().can_interact(by)

func get_prompt(_by: Node) -> String:
	var door := get_parent()
	if door.unlocked:
		return "Đóng cửa" if door.is_open else "Mở cửa"
	var contract := get_tree().get_first_node_in_group("museum_contract")
	return "Nhập số vé" if contract and contract.has_ticket else "Cần vé thông hành"

func _on_interact(by: Node) -> bool:
	return get_parent().open_reader(by)
