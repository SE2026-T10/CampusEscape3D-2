class_name GroceryExitDoor
extends ExitDoor

## The shared walk-through ExitDoor, for a door that may be turned (the back door has yaw 90).
## The shared door sizes its refusal barrier along the world axes but adds it as its own child, so
## on a turned door the barrier turned too: it lay along the way out instead of across it, and the
## player could walk past it without the items. Here it is put back on the world axes.


func _build_barrier() -> void:
	super()
	if _barrier:
		_barrier.global_rotation = Vector3.ZERO
