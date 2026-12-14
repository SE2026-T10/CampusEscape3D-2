class_name GroceryExitDoor
extends ExitDoor

## The shared walk-through ExitDoor with two differences:
##   - The door may be turned (the back door has yaw 90). The shared door sizes its refusal barrier
##     along the world axes but adds it as its own child, so on a turned door the barrier turned
##     too and the player could walk past it. Here it is put back on the world axes.
##   - The doorway always stands open, so the sign and the prompt tell whether the player may
##     leave (all items taken), not whether the door is open.

const READY := Color(0.44, 0.92, 0.56)
const REFUSED := Color(0.84, 0.34, 0.32)


func _build_barrier() -> void:
	super()
	if _barrier:
		_barrier.global_rotation = Vector3.ZERO


func _process(delta: float) -> void:
	_refuse_cooldown = maxf(_refuse_cooldown - delta, 0.0)
	_apply_panel()
	if _sign == null:
		return
	var may_leave := _key_done()
	var text := open_sign if may_leave else locked_sign
	if _sign.text != text:
		_sign.text = text
	var colour := READY if may_leave else REFUSED
	if _sign.modulate != colour:
		_sign.modulate = colour


func get_prompt(_by: Node) -> String:
	return "%s: walk out to escape" % route_name if _key_done() else "%s: take all the items first" % route_name
