class_name ShopperPresentation
extends GuardPresentation

## The shared guard presentation (walk, idle, footsteps) plus "browse" for customers: while a
## Shopper stands at a browsing stop it looks at the shelf, reaches out, brings the item up to look
## at it, puts it back, and glances along the shelf. The footsteps and the radio of the guard
## presentation are skipped while browsing (nothing moves).

const BROWSE := "browse"


func _ready() -> void:
	super()
	if _anim:
		_anim.get_animation_library(&"").add_animation(BROWSE, _browse())


func _process(delta: float) -> void:
	if _guard == null or _anim == null:
		return
	if _guard.get("browsing") == true:
		_play(BROWSE)
		_anim.speed_scale = 1.0
		return
	super(delta)


## 9 s loop, starting and ending in the same pose: lean in, reach out, look at the item, put it
## back, glance left and right along the shelf. The left arm keeps holding the basket or bag.
static func _browse() -> Animation:
	var a := _anim_of(9.0)
	var t := [0.0, 1.5, 3.0, 4.5, 6.0, 7.5, 9.0]
	_key(a, HIPS, [0.0, 4.5, 9.0], [Vector3(0, HIP_Y - 0.01, 0), Vector3(0, HIP_Y - 0.03, 0), Vector3(0, HIP_Y - 0.01, 0)])
	_key(a, TORSO, t, [Vector3(-0.04, 0, 0), Vector3(-0.14, 0.06, 0), Vector3(-0.1, 0, 0), Vector3(-0.1, -0.05, 0), Vector3(-0.14, 0.06, 0), Vector3(-0.05, 0, 0), Vector3(-0.04, 0, 0)])
	_key(a, HEAD, t, [Vector3(0.1, 0, 0), Vector3(0.28, 0.1, 0), Vector3(0.3, 0, 0), Vector3(0.3, -0.12, 0), Vector3(0.2, 0.2, 0), Vector3(0.15, -0.25, 0), Vector3(0.1, 0, 0)])
	_key(a, ARM_R, t, [Vector3(0, 0, 0.06), Vector3(1.35, 0, 0.06), Vector3(1.0, 0, -0.1), Vector3(0.8, 0, -0.18), Vector3(1.35, 0, 0.06), Vector3(0.1, 0, 0.06), Vector3(0, 0, 0.06)])
	_key(a, ARM_L, [0.0, 9.0], [Vector3(0.25, 0, -0.08), Vector3(0.25, 0, -0.08)])
	_key(a, LEG_L, [0.0, 4.5, 9.0], [Vector3(0.04, 0, 0), Vector3(-0.03, 0, 0), Vector3(0.04, 0, 0)])
	_key(a, LEG_R, [0.0, 4.5, 9.0], [Vector3(-0.04, 0, 0), Vector3(0.03, 0, 0), Vector3(-0.04, 0, 0)])
	return a
