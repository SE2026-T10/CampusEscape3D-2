class_name GroceryItemPickup
extends ItemPickup

## The shared ItemPickup; with full hands it says what helps here (this map has no storage shelf).


func _on_interact(by: Node) -> bool:
	var inventory := PlayerInventory.find(self)
	if not taken and inventory != null and inventory.enabled and inventory.is_full():
		inventory.notify("Hands full. Throw a bottle or a book (F) to free a slot.")
		return false
	return super(by)
