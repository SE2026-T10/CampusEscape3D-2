class_name GroceryCamera
extends SecurityCamera

## The shared SecurityCamera, but it only starts to see the player once the first item is taken
## (GroceryHeist.is_watching): before that the player is just another customer to it.


func can_see(player: Node3D) -> bool:
	if not GroceryHeist.is_watching(self):
		return false
	return super(player)
