class_name GroceryFrontDoor
extends StaticBody3D

## The sliding glass doors of the main entrance: the way in, never a way out.
##   - Open until the player has entered the store (the ENTER objective), then they slide shut as
##     soon as the player is clear of them, and stay shut.
##   - Being caught puts the objectives back to the start and the player in the street, so the
##     doors open again. The state follows the objective: nothing to store at a checkpoint.
## The node stands on the floor in the middle of the opening; inside the store is -z.
## Not part of the navmesh: the player is always inside while the doors are shut.

## Shown by ObjectiveHud (group "puzzles").
signal feedback(text: String, good: bool)

const CLOSED_TEXT := "The front doors locked behind you. Leave by the back door or the stock-room door."
const REFUSED_TEXT := "The front doors are locked. Use the back door or the stock-room door."

@export var opening_width := 6.0
@export var leaf_height := 3.05
## The collision reaches up to the ceiling, above the leaves.
@export var block_height := 6.0
@export var slide_time := 0.6
## The doors shut once the player's centre is this far inside (metres), so they never close on them.
@export var clear_distance := 0.7
## Walking up to the shut doors within this distance says why they do not open.
@export var refuse_distance := 0.65

var closed := false
## 0 open ... 1 shut (visual only; the collision switches at once).
var _slide := 0.0
var _refused := false
var _leaves: Array[Node3D] = []


func _ready() -> void:
	add_to_group("puzzles")   # ObjectiveHud shows `feedback`
	add_to_group("grocery_front_door")
	collision_layer = 0
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(opening_width, block_height, 0.2)
	shape.shape = box
	shape.position.y = block_height / 2.0
	add_child(shape)
	for side in [-1.0, 1.0]:
		_leaves.append(_make_leaf(side))
	_place_leaves()


func _physics_process(delta: float) -> void:
	var manager := ObjectiveManager.find(self)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if manager and player:
		var at := to_local(player.global_position)
		if not manager.is_completed(GroceryHeist.ENTER):
			_set_closed(false)
		elif not closed and at.z < -clear_distance:
			_set_closed(true)
			feedback.emit(CLOSED_TEXT, false)
		_refuse(at)
	var target := 1.0 if closed else 0.0
	if _slide != target:
		_slide = move_toward(_slide, target, delta / maxf(slide_time, 0.01))
		_place_leaves()


func _set_closed(value: bool) -> void:
	if closed == value:
		return
	closed = value
	collision_layer = 1 if closed else 0
	_refused = false


## Says once per approach that the doors stay shut.
func _refuse(at: Vector3) -> void:
	var near := closed and absf(at.x) < opening_width / 2.0 and absf(at.z) < refuse_distance
	if near and not _refused:
		feedback.emit(REFUSED_TEXT, false)
	_refused = near


func _place_leaves() -> void:
	var half := opening_width / 2.0
	for i in _leaves.size():
		var side := -1.0 if i == 0 else 1.0
		_leaves[i].position.x = side * (half / 2.0 + half * (1.0 - _slide))


## One glass leaf in a steel frame, half the opening wide. `side` -1 is the left one.
func _make_leaf(side: float) -> Node3D:
	var leaf := Node3D.new()
	leaf.name = "LeafLeft" if side < 0.0 else "LeafRight"
	add_child(leaf)
	var width := opening_width / 2.0
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.3, 0.33, 0.38)
	steel.roughness = 0.5
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.85, 0.9, 0.3)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.1
	var mid := leaf_height / 2.0
	_piece(leaf, Vector3(0, mid, 0), Vector3(width - 0.1, leaf_height - 0.1, 0.03), glass)
	for edge in [-1.0, 1.0]:
		_piece(leaf, Vector3(edge * (width / 2.0 - 0.04), mid, 0), Vector3(0.08, leaf_height, 0.07), steel)
		_piece(leaf, Vector3(0, mid + edge * (mid - 0.05), 0), Vector3(width, 0.1, 0.07), steel)
	_piece(leaf, Vector3(0, 1.05, 0), Vector3(width, 0.06, 0.07), steel)
	return leaf


func _piece(leaf: Node3D, at: Vector3, size: Vector3, material: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material
	mi.position = at
	leaf.add_child(mi)
